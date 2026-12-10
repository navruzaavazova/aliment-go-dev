import 'dart:async';

import 'package:alimony_core/alimony_core.dart';
import 'package:case_data/case_data.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:plan/domain/entities/plan_outcome.dart';
import 'package:plan/domain/entities/plan_screen_data.dart';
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
/// - Прежняя версия ([PlanVersionTarget], D72) — версия плана и дело
///   параллельно: S8 в архиве, только чтение. Версии нет —
///   `PlanNotFoundFailure`, тоже без повтора.
/// - Банк вопросов — названия спецблоков (D74): меток, перехода, списка
///   «Что ещё можно сделать» и чек-листов шагов. Не загрузился — план без
///   них, а не ошибка: блоки — дополнение к плану.
/// - Сроки от дат из ответов спецблоков (`from: last_reply` — D83;
///   `arrest_imposed`, `appraisal_done`, `ruling_received` — D89) — из сырых
///   фактов дела (`CaseDeadlineAnchors`): `Facts` ядра ветку `blocks` не держит.
/// - `no_action` без шагов — [PlanNoAction] «Действий не требуется» (D74),
///   и у хода, и у прежней версии. `no_action` с шагами нарушает контракт —
///   рисуется обычным планом, чтобы шаги не потерялись.
class LoadPlanUseCase extends UseCase<PlanOutcome, PlanTarget> {
  LoadPlanUseCase({
    required this._turnRepository,
    required this._planRepository,
    required this._caseRepository,
    required this._catalogRepository,
    required this._bankRepository,
    required this._resolver,
    required this._clock,
  });

  final TurnRepository _turnRepository;
  final PlanRepository _planRepository;
  final CaseRepository _caseRepository;
  final CatalogRepository _catalogRepository;
  final QuestionBankRepository _bankRepository;
  final DeadlineResolver _resolver;

  /// «Сегодня» — прошедшие сроки не показываются как будущие (⏳ Q42).
  final AppClock _clock;

  Turn? _turn;
  Plan? _version;
  Case? _case;

  /// Забыть загруженные ход и дело: следующий вызов перечитает их —
  /// возврат с S9 с изменениями (D61).
  void forget() {
    _turn = null;
    _version = null;
    _case = null;
  }

  @override
  Future<PlanOutcome> makeRequest(PlanTarget params) => switch (params) {
    final PlanTurnTarget target => _ofTurn(target),
    final PlanVersionTarget target => _ofVersion(target),
  };

  Future<PlanOutcome> _ofTurn(PlanTurnTarget target) async {
    final (turn, caseEntity) = await _load(target);
    final result = turn.result;

    switch (result) {
      case ReadyTurnResult(:final plan):
        final catalog = await _catalogOf(plan);
        final bank = await _bankOrNull();

        return _outcomeOf(
          plan,
          PlanGrouping.build(
            plan: plan,
            caseTitle: caseEntity.displayTitle,
            facts: caseEntity.facts,
            catalog: catalog,
            resolver: _resolver,
            today: _clock.today(),
            submissionsEntry: SubmissionsEntry.of(caseEntity),
            archivedAt: _archivedAt(caseEntity),
            // Отписка по подаче (D63) или правка фактов после плана.
            staleSince: plan.stale || caseEntity.planStatus == PlanStatus.stale
                ? caseEntity.updatedAt
                : null,
            bank: bank,
            anchors: CaseDeadlineAnchors.of(caseEntity.rawFacts),
            rawFacts: caseEntity.rawFacts,
          ),
        );
      case StopTurnResult(:final reason):
        return PlanStopped(
          reason: reason,
          caseTitle: caseEntity.displayTitle,
          completedAt: turn.completedAt,
          archivedAt: _archivedAt(caseEntity),
          enforcementStatus: caseEntity.facts.enforcement?.status,
        );
      case NeedInfoTurnResult() || UnsupportedTurnResult() || null:
        return const PlanNotAvailable();
    }
  }

  /// Прежняя версия: «Мои подачи» и завершённость дела не показываются —
  /// баннер у архива свой (SPEC AG-0033 §3).
  Future<PlanOutcome> _ofVersion(PlanVersionTarget target) async {
    final (plan, caseEntity) = await _loadVersion(target);
    final catalog = await _catalogOf(plan);
    final bank = await _bankOrNull();

    return _outcomeOf(
      plan,
      PlanGrouping.build(
        plan: plan,
        caseTitle: caseEntity.displayTitle,
        facts: caseEntity.facts,
        catalog: catalog,
        resolver: _resolver,
        today: _clock.today(),
        archive: PlanVersionArchive(
          version: plan.version,
          currentTurnId: target.currentTurnId,
        ),
        bank: bank,
        // Прежняя версия — без дат (D72), отсчёт не нужен.
      ),
    );
  }

  static PlanOutcome _outcomeOf(Plan plan, PlanScreenData data) =>
      plan.algorithm == PlanAlgorithm.noAction && plan.steps.isEmpty
      ? PlanNoAction(data)
      : PlanReady(data);

  /// Банк для спецблоков; не загрузился — `null`, план без блоков.
  Future<QuestionBank?> _bankOrNull() async {
    try {
      return await _bankRepository.get();
    } on AppFailure {
      return null;
    }
  }

  Future<Catalog> _catalogOf(Plan plan) => _catalogRepository.get(
    ensureIds: {
      for (final document in plan.documents) document.templateId,
      for (final step in plan.steps) ...step.documents,
      for (final step in plan.steps)
        for (final alternative in step.alternatives) ...alternative.documents,
    },
  );

  /// Завершено без даты (сервер её не прислал) — дата последней правки:
  /// только чтение важнее точной даты в баннере.
  static DateTime? _archivedAt(Case caseEntity) => caseEntity.isArchived
      ? caseEntity.archivedAt ?? caseEntity.updatedAt
      : null;

  Future<(Turn, Case)> _load(PlanTurnTarget target) async {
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

  Future<(Plan, Case)> _loadVersion(PlanVersionTarget target) async {
    AsyncError? planError;
    AsyncError? caseError;

    Future<void> loadPlan() async {
      try {
        _version = await _planRepository.getPlanVersion(
          caseId: target.caseId,
          version: target.version,
        );
      } on Object catch (error, stackTrace) {
        planError = AsyncError(error, stackTrace);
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
      if (_version == null) loadPlan(),
      if (_case == null) loadCase(),
    ]);

    final errors = [?planError, ?caseError];
    if (errors.isNotEmpty) {
      final first = errors.firstWhere(
        (failure) =>
            failure.error is PlanNotFoundFailure ||
            failure.error is CaseNotFoundFailure,
        orElse: () => errors.first,
      );
      Error.throwWithStackTrace(first.error, first.stackTrace);
    }

    final plan = _version;
    final caseEntity = _case;
    if (plan == null || caseEntity == null) {
      throw StateError('Версия и дело загружены без ошибок, но их нет');
    }

    return (plan, caseEntity);
  }
}
