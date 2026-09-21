import 'dart:async';

import 'package:case_data/case_data.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:intake/data/mapper/facts_patch_mapper.dart';
import 'package:intake/domain/entities/intake_draft.dart';
import 'package:intake/domain/entities/sync_outcome.dart';
import 'package:intake/domain/repository_interfaces/intake_draft_repository.dart';
import 'package:intake/domain/services/intake_sync_service.dart';
import 'package:network/network.dart';

/// Отправка черновика: `POST /cases`, пока дела нет, дальше `PATCH` фактов.
/// Уходит полный снимок черновика — очередь патчей не нужна (D45).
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

  static const _caseNotFound = 404;
  static const _validationError = 422;

  @override
  Stream<SyncOutcome> get outcomes => _outcomes.stream;

  @override
  Future<SyncOutcome> sync(IntakeDraft draft) async {
    final outcome = await _send(draft);

    if (!_outcomes.isClosed) _outcomes.add(outcome);

    return outcome;
  }

  @override
  void dispose() => unawaited(_outcomes.close());

  Future<SyncOutcome> _send(IntakeDraft draft) async {
    final snapshot = _mapper.snapshot(draft);
    final caseId = draft.caseId;

    try {
      final result = caseId == null
          ? await _caseRepository.createCase(snapshot)
          : await _caseRepository.patchFacts(caseId: caseId, patch: snapshot);

      await _markSynced(draft, result.id);

      return SyncSynced(result.id);
    } on ServerFailure<ServerError> catch (failure, stackTrace) {
      return _onServerFailure(failure, stackTrace);
    } on AppFailure catch (failure, stackTrace) {
      // Нет сети, таймаут, 5xx — обычное состояние анкеты: человек
      // продолжает заполнять, следующий шаг повторит отправку.
      _logger
        ..info('Факты не ушли, повторим на следующем шаге: $failure')
        ..debug(stackTrace.toString());

      return const SyncDeferred();
    }
  }

  Future<SyncOutcome> _onServerFailure(
    ServerFailure<ServerError> failure,
    StackTrace stackTrace,
  ) async {
    if (failure.statusCode == _caseNotFound) {
      // Дело удалено с другого устройства — продолжать нечего.
      _logger.info('Дело удалено, черновик анкеты стираем');
      await _clearDraft();

      return const SyncCaseGone();
    }

    if (failure.statusCode == _validationError) {
      // Это наш баг, а не ошибка человека: анкету не блокируем, разбираемся
      // по дебаг-ленте. Флаг «не синхронизировано» остаётся — повтор ничего
      // не испортит, а после правки поля патч уедет целиком.
      _logger.error(
        failure,
        stackTrace,
        message: 'Сервер не принял факты анкеты: ${failure.model.message}',
      );

      return const SyncDeferred();
    }

    _logger.error(failure, stackTrace, message: 'Факты анкеты не ушли');

    return const SyncDeferred();
  }

  /// `case_id` и снятый флаг — в черновик. Не записалось — не беда:
  /// факты на сервере, а флаг поднимет следующий шаг.
  Future<void> _markSynced(IntakeDraft draft, String caseId) async {
    try {
      await _draftRepository.save(
        draft.copyWith(caseId: caseId, hasPendingChanges: false),
      );
    } on Object catch (error, stackTrace) {
      _logger.error(
        error,
        stackTrace,
        message: 'Черновик анкеты не обновлён после отправки',
      );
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
