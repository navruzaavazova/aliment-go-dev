import 'dart:async';

import 'package:case_data/case_data.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:intake/data/mapper/facts_patch_mapper.dart';
import 'package:intake/domain/entities/intake_draft.dart';
import 'package:intake/domain/entities/intake_step.dart';
import 'package:intake/domain/entities/intake_sync_state.dart';
import 'package:intake/domain/entities/sync_outcome.dart';
import 'package:intake/domain/failures/intake_failure.dart';
import 'package:intake/domain/repository_interfaces/intake_draft_repository.dart';
import 'package:intake/domain/services/intake_sync_service.dart';
import 'package:network/network.dart';
import 'package:tokens/tokens.dart';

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
///
/// Без сессии запросов нет (гость, D51): `401` увёл бы в
/// `SessionExpiredHandler`, а тот стирает черновики. Анкета уйдёт после
/// входа — её отправит слушатель входа. Черновик помечается начатым гостем,
/// и созданное по нему дело — перенесённым (`CaseVisitService`, D69).
///
/// Экземпляр один на приложение (корневой скоуп): он же [PendingCaseService]
/// для ситуации и переноса после входа и [LocalIntakeDraftService] для списка
/// дел (D68) — одна отправка и одно стирание черновика за раз на всех.
class IntakeSyncServiceImpl
    implements IntakeSyncService, PendingCaseService, LocalIntakeDraftService {
  IntakeSyncServiceImpl({
    required this._caseRepository,
    required this._draftRepository,
    required this._tokensService,
    required this._visitService,
    required this._logger,
    this._mapper = const FactsPatchMapper(),
  });

  final CaseRepository _caseRepository;
  final IntakeDraftRepository _draftRepository;
  final TokensService _tokensService;
  final CaseVisitService _visitService;
  final Logger _logger;
  final FactsPatchMapper _mapper;

  final _outcomes = StreamController<SyncOutcome>.broadcast();
  final _created = StreamController<CaseRef>.broadcast();

  Future<SyncOutcome>? _flight;
  bool _hasMore = false;

  /// Дело, о котором уже сообщили в [created], — второй раз о нём молчим.
  String? _announcedCaseId;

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
  Stream<CaseRef> get created => _created.stream;

  @override
  Future<PendingCaseResult> ensureCreated() async => switch (await sync()) {
    SyncSynced(:final caseId, :final caseTitle) => PendingCaseCreated(
      CaseRef(id: caseId, title: caseTitle),
    ),
    SyncDeferred(caseId: final caseId?, caseTitle: final caseTitle?) =>
      PendingCaseCreated(CaseRef(id: caseId, title: caseTitle)),
    SyncDeferred(reason: SyncDeferReason.noDraft) ||
    SyncCaseGone() => const PendingCaseAbsent(),
    SyncDeferred(:final reason) => PendingCaseFailed(switch (reason) {
      SyncDeferReason.noConnection => PendingCaseFailure.noConnection,
      SyncDeferReason.noSession => PendingCaseFailure.noSession,
      SyncDeferReason.storage => PendingCaseFailure.storage,
      SyncDeferReason.server ||
      SyncDeferReason.noDraft => PendingCaseFailure.server,
    }),
  };

  @override
  Future<CaseRef?> current() async {
    try {
      final state = (await _draftRepository.readForSync())?.$2;
      final caseId = state?.caseId;
      final caseTitle = state?.caseTitle;

      return caseId == null || caseTitle == null
          ? null
          : CaseRef(id: caseId, title: caseTitle);
    } on Object catch (error, stackTrace) {
      _logger.error(error, stackTrace, message: 'Дело анкеты не прочиталось');

      return null;
    }
  }

  @override
  Future<LocalIntakeDraft?> status() async {
    try {
      final stored = await _draftRepository.readForSync();
      if (stored == null) return null;

      final (draft, state) = stored;

      return LocalIntakeDraft(
        finished: _isFinished(draft.completedSteps),
        step: draft.resumeStep.number,
        caseId: state.caseId,
      );
    } on Object catch (error, stackTrace) {
      _logger.error(error, stackTrace, message: 'Черновик анкеты не прочитан');

      return null;
    }
  }

  /// Черновик один на устройство и после отправки не стирается (D68):
  /// законченную анкету досылаем и стираем, иначе «Новое дело» открыло бы
  /// анкету первого дела.
  ///
  /// Сначала дожидаемся идущей отправки: стереть черновик посреди `POST`
  /// значит потерять `case_id`, который она запишет. Стирание — сразу после
  /// отправки, без нового полёта между ними: анкета в этот момент закрыта,
  /// записывать в черновик некому.
  @override
  Future<StartNewCaseResult> startNew() async {
    final flight = _flight;
    if (flight != null) await flight;

    final (IntakeDraft, IntakeSyncState)? stored;
    try {
      stored = await _draftRepository.readForSync(strict: true);
    } on IntakeDraftNotReadFailure {
      // Черновик, может быть, цел — новую анкету поверх него не начинаем.
      return const StartNewFailed(StartNewFailure.storage);
    }
    if (stored == null) return const StartNewFresh();

    final (draft, state) = stored;
    if (!_isFinished(draft.completedSteps)) return const StartNewContinue();

    if (state.hasPendingChanges || state.caseId == null) {
      final failure = switch (await sync()) {
        SyncSynced() || SyncCaseGone() => null,
        SyncDeferred(:final reason) => reason,
      };

      switch (failure) {
        case null || SyncDeferReason.noDraft:
          break;
        // Гость: дело без входа не создать, а стирать анкету нельзя —
        // другого дела у него нет. Сначала вход (D68).
        case SyncDeferReason.noSession:
          return const StartNewLoginRequired();
        case SyncDeferReason.noConnection:
          return const StartNewFailed(StartNewFailure.noConnection);
        case SyncDeferReason.server:
          return const StartNewFailed(StartNewFailure.server);
        case SyncDeferReason.storage:
          return const StartNewFailed(StartNewFailure.storage);
      }
    }

    try {
      await _draftRepository.clear();
    } on Object catch (error, stackTrace) {
      _logger.error(error, stackTrace, message: 'Черновик анкеты не стёрт');

      return const StartNewFailed(StartNewFailure.storage);
    }

    return const StartNewFresh();
  }

  /// Идущую отправку сначала дожидаемся: стирать черновик посреди `POST`
  /// нельзя — она допишет его обратно. Создала дело — черновик не трогаем:
  /// без `case_id` дело осталось бы на сервере сиротой.
  @override
  Future<String?> discard() async {
    final flight = _flight;
    if (flight != null) await flight;

    final caseId = (await status())?.caseId;
    if (caseId != null) return caseId;

    await _clearDraft();

    return null;
  }

  @override
  Future<void> forget(String caseId) async {
    final flight = _flight;
    if (flight != null) await flight;

    final LocalIntakeDraft? draft;
    try {
      draft = await status();
    } on Object {
      return;
    }
    if (draft?.caseId == caseId) await _clearDraft();
  }

  @override
  void dispose() {
    unawaited(_outcomes.close());
    unawaited(_created.close());
  }

  /// Пройдены все шаги анкеты.
  static bool _isFinished(Set<IntakeStep> completed) =>
      completed.containsAll(IntakeStep.values);

  /// Отправляет, пока за время запроса появлялось новое. Не ушло —
  /// останавливается: следующий шаг или вход в анкету повторит.
  Future<SyncOutcome> _run() async {
    SyncOutcome outcome;

    try {
      do {
        _hasMore = false;
        outcome = await _sendOnce();
        if (!_outcomes.isClosed) _outcomes.add(outcome);
        _announce(outcome);
      } while (_hasMore && outcome is SyncSynced);
    } finally {
      // Без await между проверкой цикла и этой строкой: вызов, пришедший
      // после выхода из цикла, начнёт новый полёт, а не прицепится к старому.
      _flight = null;
    }

    return outcome;
  }

  /// Дело появилось или сменилось — в [created]; удалено — забываем.
  void _announce(SyncOutcome outcome) {
    final ref = switch (outcome) {
      SyncSynced(:final caseId, :final caseTitle) ||
      SyncDeferred(
        caseId: final caseId?,
        caseTitle: final caseTitle?,
      ) => CaseRef(id: caseId, title: caseTitle),
      _ => null,
    };

    if (outcome is SyncCaseGone) _announcedCaseId = null;
    if (ref == null || ref.id == _announcedCaseId || _created.isClosed) return;

    _announcedCaseId = ref.id;
    _created.add(ref);
  }

  Future<SyncOutcome> _sendOnce() async {
    final stored = await _draftRepository.readForSync();

    if (stored == null) {
      return const SyncDeferred(reason: SyncDeferReason.noDraft);
    }

    final (draft, state) = stored;
    final caseId = state.caseId;

    final nothingToSend = _nothingToSend(state);
    if (nothingToSend != null) return nothingToSend;

    // `POST` с этим ключом уже уходил — сервер мог создать дело, и тело
    // повтора он не применит.
    final isCreateRetry = caseId == null && state.createSent;

    // Гость — до любой записи и запроса: признак «POST уходит» без запроса
    // сделал бы первый настоящий POST повтором.
    if (!await _tokensService.hasLiveSession()) {
      if (caseId == null && !state.startedAsGuest) {
        await _markStartedAsGuest(state);
      }

      return _deferred(state, SyncDeferReason.noSession);
    }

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

      // Дело по анкете гостя — «перенесено» до первого открытия (D69).
      // Повтор POST после потерянного ответа пометит то же дело ещё раз —
      // пометка — множество, дубля не будет.
      if (caseId == null && state.startedAsGuest) {
        await _visitService.markTransferred(result.id);
      }

      // Повтор отдал дело со старыми фактами — снимок досылается сразу,
      // не дожидаясь следующего шага. Не записался `case_id` — не крутимся:
      // следующая отправка повторит `POST` с тем же ключом.
      if (isCreateRetry && isMarked) _hasMore = true;

      return SyncSynced(result.id, caseTitle: result.title);
    } on ServerFailure<ServerError> catch (failure, stackTrace) {
      return _onServerFailure(failure, stackTrace, state);
    } on FieldValidationFailure catch (failure, stackTrace) {
      // `422 validation_error` репозиторий отдаёт с путями полей (D61);
      // для анкеты это всё тот же наш баг — как 422 в [_onServerFailure].
      _logger.error(
        failure,
        stackTrace,
        message: 'Сервер не принял факты анкеты: ${failure.fields}',
      );

      return _deferred(state, SyncDeferReason.server);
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

  /// Отправлять нечего — исход без запроса. Исключение — дело есть, а имени
  /// нет (конверт до AG-0011): снимок досылается ещё раз ради `title`
  /// из ответа — без него ситуации нечего показать в шапке (D50).
  SyncOutcome? _nothingToSend(IntakeSyncState state) {
    if (state.hasPendingChanges) return null;

    final caseId = state.caseId;
    final caseTitle = state.caseTitle;

    if (caseId == null) {
      return const SyncDeferred(reason: SyncDeferReason.noDraft);
    }

    return caseTitle == null ? null : SyncSynced(caseId, caseTitle: caseTitle);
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

  /// Пометка — удобство: не записалась — дело просто не получит
  /// «ПОСЛЕДНЕЕ ИЗМЕНЁННОЕ», отправка идёт дальше.
  Future<void> _markStartedAsGuest(IntakeSyncState state) async {
    try {
      await _draftRepository.markStartedAsGuest(
        idempotencyKey: state.idempotencyKey,
      );
    } on Object catch (error, stackTrace) {
      _logger.error(
        error,
        stackTrace,
        message: 'Не записано, что анкету начали гостем',
      );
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
