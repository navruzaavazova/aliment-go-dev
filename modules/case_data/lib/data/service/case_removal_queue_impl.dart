import 'dart:async';

import 'package:case_data/domain/entities/case_removal.dart';
import 'package:case_data/domain/repository_interfaces/case_repository.dart';
import 'package:case_data/domain/services/case_removal_queue.dart';
import 'package:case_data/domain/services/local_intake_draft_service.dart';
import 'package:common_base/services.dart';
import 'package:core_contracts/core_contracts.dart';

/// [CaseRemovalQueue] на процесс — синглтон корневого скоупа.
///
/// Локальные данные дела стираются только после удачного `deleteCase`:
/// сбой возвращает карточку, а с ней должны остаться и черновики.
/// [_localData] — список корня приложения (черновики, отметки).
class CaseRemovalQueueImpl implements CaseRemovalQueue {
  CaseRemovalQueueImpl({
    required this._repository,
    required this._drafts,
    required this._localData,
    required this._logger,
  });

  /// Репозиторий — фабрикой: в DI он `factory`, а очередь живёт весь процесс.
  final CaseRepository Function() _repository;
  final LocalIntakeDraftService _drafts;
  final List<CaseLocalData> _localData;
  final Logger _logger;

  /// Ждут отправки.
  final Set<CaseRemoval> _waiting = {};

  /// Отправлены, ответа ещё нет: отменить уже нельзя, но и показывать рано.
  final Set<CaseRemoval> _sending = {};

  final StreamController<CaseRemoval> _failures =
      StreamController<CaseRemoval>.broadcast();
  final StreamController<CaseRemoval> _scheduled =
      StreamController<CaseRemoval>.broadcast();

  @override
  Set<String> get pendingCaseIds => {
    for (final removal in {..._waiting, ..._sending})
      if (removal is CaseDeletion) removal.caseId,
  };

  @override
  bool get isDraftPending =>
      _waiting.contains(const DraftDeletion()) ||
      _sending.contains(const DraftDeletion());

  @override
  Stream<CaseRemoval> get failures => _failures.stream;

  @override
  Stream<CaseRemoval> get scheduled => _scheduled.stream;

  @override
  void schedule(CaseRemoval removal) {
    _waiting.add(removal);
    if (!_scheduled.isClosed) _scheduled.add(removal);
  }

  @override
  bool undo(CaseRemoval removal) {
    final isUndone = _waiting.remove(removal);
    // Отменить уже нечего: удаление ушло. Карточка останется скрытой,
    // пока список не придёт без неё.
    if (!isUndone) _logger.warning('«Отменить» опоздало: удаление уже ушло');

    return isUndone;
  }

  @override
  Future<void> flush({CaseRemoval? only}) async {
    final batch = only == null
        ? _waiting.toList()
        : [if (_waiting.contains(only)) only];
    _waiting.removeAll(batch);
    _sending.addAll(batch);

    await Future.wait(batch.map(_send));
  }

  Future<void> _send(CaseRemoval removal) async {
    try {
      switch (removal) {
        case CaseDeletion(:final caseId):
          await _delete(caseId);
        // Пока ждали, анкета создала дело — удаляется оно.
        case DraftDeletion():
          final caseId = await _drafts.discard();
          if (caseId != null) await _delete(caseId);
      }
    } on Object catch (error, stackTrace) {
      _logger.error(error, stackTrace, message: 'Удаление не ушло');
      if (!_failures.isClosed) _failures.add(removal);
    } finally {
      _sending.remove(removal);
    }
  }

  Future<void> _delete(String caseId) async {
    await _repository().deleteCase(caseId: caseId);
    await _forget(caseId);
  }

  Future<void> _forget(String caseId) async {
    for (final data in _localData) {
      try {
        await data.forget(caseId);
      } on Object catch (error, stackTrace) {
        _logger.error(
          error,
          stackTrace,
          message:
              'Локальные данные ${data.runtimeType} удалённого дела '
              'не стёрты',
        );
      }
    }
  }

  Future<void> dispose() async {
    await _failures.close();
    await _scheduled.close();
  }
}
