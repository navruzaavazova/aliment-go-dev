import 'dart:async';

import 'package:case_data/case_data.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:intake/data/mapper/facts_patch_mapper.dart';
import 'package:intake/domain/entities/case_ref.dart';
import 'package:intake/domain/entities/intake_sync_state.dart';
import 'package:intake/domain/entities/sync_outcome.dart';
import 'package:intake/domain/repository_interfaces/intake_draft_repository.dart';
import 'package:intake/domain/services/intake_sync_service.dart';
import 'package:network/network.dart';

/// Отправка черновика: `POST /cases`, пока дела нет, дальше `PATCH` фактов.
///
/// Одна отправка за раз (D45). Пока летит запрос, новые вызовы [sync] только
/// ставят [_hasMore] и получают тот же `Future`; по возвращении цикл
/// перечитывает хранилище и отправляет свежий снимок. Так два шага подряд
/// без ответа сервера дают один `POST` и следом `PATCH`, а не два дела.
///
/// Повтор `POST` с тем же ключом сервер не применяет — отдаёт дело с фактами
/// первого запроса. Поэтому удачный повтор флаг «не отправлено» не снимает,
/// и цикл сразу досылает снимок `PATCH`.
class IntakeSyncServiceImpl implements IntakeSyncService {
  IntakeSyncServiceImpl({
    required this._caseRepository,
    required this._draftRepository,
    required this._logger,
    this._mapper = const FactsPatchMapper(),
  });

  final CaseRepository _caseRepository;
  final IntakeDraftRepository _draftRepository;
  final Logger _logger;
  final FactsPatchMapper _mapper;

  final _outcomes = StreamController<SyncOutcome>.broadcast();

  Future<SyncOutcome>? _flight;
  bool _hasMore = false;

  static const _caseNotFound = 404;
  static const _caseNotFoundCode = 'case_not_found';
  static const _validationError = 422;

  @override
  Stream<SyncOutcome> get outcomes => _outcomes.stream;

  @override
  Future<SyncOutcome> sync() {
    _hasMore = true;

    return _flight ??= _run();
  }

  @override
  void dispose() => unawaited(_outcomes.close());

  /// Отправляет, пока за время запроса появлялось новое. Не ушло —
  /// останавливается: следующий шаг или вход в анкету повторит.
  Future<SyncOutcome> _run() async {
    SyncOutcome outcome;

    try {
      do {
        _hasMore = false;
        outcome = await _sendOnce();
        if (!_outcomes.isClosed) _outcomes.add(outcome);
      } while (_hasMore && outcome is SyncSynced);
    } finally {
      // Без await между проверкой цикла и этой строкой: вызов, пришедший
      // после выхода из цикла, начнёт новый полёт, а не прицепится к старому.
      _flight = null;
    }

    return outcome;
  }

  Future<SyncOutcome> _sendOnce() async {
    final stored = await _draftRepository.readForSync();

    if (stored == null) {
      return const SyncDeferred(reason: SyncDeferReason.storage);
    }

    final (draft, state) = stored;
    final caseId = state.caseId;

    final caseTitle = state.caseTitle;

    // Отправлять нечего. Исключение — дело есть, а имени нет (конверт
    // до AG-0011): снимок досылается ещё раз ради `title` из ответа —
    // без него ситуации нечего показать в шапке (D50).
    if (!state.hasPendingChanges) {
      if (caseId == null) {
        return const SyncDeferred(reason: SyncDeferReason.storage);
      }
      if (caseTitle != null) return SyncSynced(caseId, caseTitle: caseTitle);
    }

    // `POST` с этим ключом уже уходил — сервер мог создать дело, и тело
    // повтора он не применит.
    final isCreateRetry = caseId == null && state.createSent;

    if (caseId == null && !isCreateRetry && !await _markCreateSent(state)) {
      return const SyncDeferred(reason: SyncDeferReason.storage);
    }

    final snapshot = _mapper.snapshot(draft);

    try {
      final result = caseId == null
          ? await _caseRepository.createCase(
              snapshot,
              idempotencyKey: state.idempotencyKey,
            )
          : await _caseRepository.patchFacts(caseId: caseId, patch: snapshot);

      final isMarked = await _markSent(state, result, applied: !isCreateRetry);

      // Повтор отдал дело со старыми фактами — снимок досылается сразу,
      // не дожидаясь следующего шага. Не записался `case_id` — не крутимся:
      // следующая отправка повторит `POST` с тем же ключом.
      if (isCreateRetry && isMarked) _hasMore = true;

      return SyncSynced(result.id, caseTitle: result.title);
    } on ServerFailure<ServerError> catch (failure, stackTrace) {
      return _onServerFailure(failure, stackTrace, state);
    } on AppFailure catch (failure, stackTrace) {
      // Нет сети, таймаут, 5xx — обычное состояние анкеты: человек
      // продолжает заполнять, следующий шаг повторит отправку.
      _logger
        ..info('Факты не ушли, повторим на следующем шаге: $failure')
        ..debug(stackTrace.toString());

      return _deferred(
        state,
        failure is NoConnectionFailure
            ? SyncDeferReason.noConnection
            : SyncDeferReason.server,
      );
    }
  }

  Future<SyncOutcome> _onServerFailure(
    ServerFailure<ServerError> failure,
    StackTrace stackTrace,
    IntakeSyncState state,
  ) async {
    final status = failure.statusCode;

    // Только 404 с кодом значит «дела нет». 404 без кода — неверный адрес,
    // невыкаченный роут, прокси: стирать из-за этого анкету нельзя.
    if (status == _caseNotFound && failure.model.code == _caseNotFoundCode) {
      _logger.info('Дело удалено, черновик анкеты стираем');
      await _clearDraft();

      return const SyncCaseGone();
    }

    // 422 — наш баг, а не ошибка человека: анкету не блокируем, разбираемся
    // по дебаг-ленте. Флаг «не отправлено» остаётся — повтор ничего
    // не испортит, а после правки поля снимок уедет целиком.
    final message = status == _validationError
        ? 'Сервер не принял факты анкеты: ${failure.model.message}'
        : 'Факты анкеты не ушли';
    _logger.error(failure, stackTrace, message: message);

    return _deferred(state, SyncDeferReason.server);
  }

  /// Не ушло — с делом, если оно уже есть: выход с S4.5 ждёт создания
  /// дела, а не доставки последнего снимка (D50).
  SyncDeferred _deferred(IntakeSyncState state, SyncDeferReason reason) =>
      SyncDeferred(
        reason: reason,
        caseId: state.caseId,
        caseTitle: state.caseTitle,
      );

  /// Запомнить до запроса, что `POST` уходит. Не записалось — не шлём:
  /// потерянный ответ такого `POST` потом не отличить от первого, и снимок
  /// объявили бы отправленным по фактам, которых сервер не применил.
  Future<bool> _markCreateSent(IntakeSyncState state) async {
    try {
      await _draftRepository.markCreateSent(
        idempotencyKey: state.idempotencyKey,
      );

      return true;
    } on Object catch (error, stackTrace) {
      _logger.error(
        error,
        stackTrace,
        message: 'Не записано, что дело создаётся, — отправку откладываем',
      );

      return false;
    }
  }

  /// Сервер ответил делом. Не записалось — не беда: факты на сервере,
  /// а `case_id` подхватит следующая отправка по тому же ключу идемпотентности.
  Future<bool> _markSent(
    IntakeSyncState state,
    Case result, {
    required bool applied,
  }) async {
    try {
      await _draftRepository.markSent(
        idempotencyKey: state.idempotencyKey,
        revision: state.revision,
        sentCase: CaseRef(id: result.id, title: result.title),
        applied: applied,
      );

      return true;
    } on Object catch (error, stackTrace) {
      _logger.error(
        error,
        stackTrace,
        message: 'Черновик анкеты не обновлён после отправки',
      );

      return false;
    }
  }

  Future<void> _clearDraft() async {
    try {
      await _draftRepository.clear();
    } on Object catch (error, stackTrace) {
      _logger.error(
        error,
        stackTrace,
        message: 'Черновик удалённого дела не стёрт',
      );
    }
  }
}
