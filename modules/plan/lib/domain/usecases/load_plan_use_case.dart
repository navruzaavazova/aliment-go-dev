import 'dart:async';

import 'package:alimony_core/alimony_core.dart';
import 'package:case_data/case_data.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:plan/domain/entities/plan_outcome.dart';
import 'package:plan/domain/entities/plan_target.dart';
import 'package:plan/domain/entities/submissions_entry.dart';
import 'package:plan/domain/plan_grouping.dart';
import 'package:reference/reference.dart';

/// Итог хода для S8: ход и дело — параллельно, затем каталог по документам
/// плана (AG-0015).
///
/// - Ход не `ready` и не `stop` — [PlanNotAvailable], экран ведёт к делу.
/// - Экран рисуется, когда пришло всё; частичного показа нет.
/// - Ход и дело, которые уже пришли, запоминаются: «Повторить» добирает
///   только недостающее. Use case живёт в скоупе экрана, дело — в памяти
///   (в нём ПДн, на устройстве не кэшируется).
/// - `404` хода или дела — `TurnNotFoundFailure` / `CaseNotFoundFailure`,
///   они важнее сетевой ошибки соседнего запроса: повторять нечего.
class LoadPlanUseCase extends UseCase<PlanOutcome, PlanTarget> {
  LoadPlanUseCase({
    required this._turnRepository,
    required this._caseRepository,
    required this._catalogRepository,
    required this._resolver,
    required this._clock,
  });

  final TurnRepository _turnRepository;
  final CaseRepository _caseRepository;
  final CatalogRepository _catalogRepository;
  final DeadlineResolver _resolver;

  /// «Сегодня» — прошедшие сроки не показываются как будущие (⏳ Q42).
  final AppClock _clock;

  Turn? _turn;
  Case? _case;

  /// Забыть загруженные ход и дело: следующий вызов перечитает их —
  /// возврат с S9 с изменениями (D61).
  void forget() {
    _turn = null;
    _case = null;
  }

  @override
  Future<PlanOutcome> makeRequest(PlanTarget params) async {
    final (turn, caseEntity) = await _load(params);
    final result = turn.result;

    switch (result) {
      case ReadyTurnResult(:final plan):
        final ids = {
          for (final document in plan.documents) document.templateId,
          for (final step in plan.steps) ...step.documents,
        };
        final catalog = await _catalogRepository.get(ensureIds: ids);

        return PlanReady(
          PlanGrouping.build(
            plan: plan,
            caseTitle: caseEntity.displayTitle,
            facts: caseEntity.facts,
            catalog: catalog,
            resolver: _resolver,
            today: _clock.today(),
            submissionsEntry: SubmissionsEntry.of(caseEntity),
            archivedAt: _archivedAt(caseEntity),
          ),
        );
      case StopTurnResult(:final reason):
        return PlanStopped(
          reason: reason,
          caseTitle: caseEntity.displayTitle,
          completedAt: turn.completedAt,
          situationText: caseEntity.facts.situation?.text,
          archivedAt: _archivedAt(caseEntity),
        );
      case NeedInfoTurnResult() || UnsupportedTurnResult() || null:
        return const PlanNotAvailable();
    }
  }

  /// Завершено без даты (сервер её не прислал) — дата последней правки:
  /// только чтение важнее точной даты в баннере.
  static DateTime? _archivedAt(Case caseEntity) => caseEntity.isArchived
      ? caseEntity.archivedAt ?? caseEntity.updatedAt
      : null;

  Future<(Turn, Case)> _load(PlanTarget target) async {
    AsyncError? turnError;
    AsyncError? caseError;

    Future<void> loadTurn() async {
      try {
        final snapshot = await _turnRepository.getTurn(
          caseId: target.caseId,
          turnId: target.turnId,
        );
        _turn = snapshot.turn;
      } on Object catch (error, stackTrace) {
        turnError = AsyncError(error, stackTrace);
      }
    }

    Future<void> loadCase() async {
      try {
        _case = await _caseRepository.getCase(caseId: target.caseId);
      } on Object catch (error, stackTrace) {
        caseError = AsyncError(error, stackTrace);
      }
    }

    await Future.wait<void>([
      if (_turn == null) loadTurn(),
      if (_case == null) loadCase(),
    ]);

    final errors = [?turnError, ?caseError];
    if (errors.isNotEmpty) {
      final first = errors.firstWhere(
        (failure) =>
            failure.error is TurnNotFoundFailure ||
            failure.error is CaseNotFoundFailure,
        orElse: () => errors.first,
      );
      Error.throwWithStackTrace(first.error, first.stackTrace);
    }

    final turn = _turn;
    final caseEntity = _case;
    if (turn == null || caseEntity == null) {
      throw StateError('Ход и дело загружены без ошибок, но их нет');
    }

    return (turn, caseEntity);
  }
}
