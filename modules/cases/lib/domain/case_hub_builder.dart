import 'package:alimony_core/alimony_core.dart';
import 'package:case_data/case_data.dart';
import 'package:cases/domain/case_state_resolver.dart';
import 'package:cases/domain/entities/case_hub_data.dart';
import 'package:reference/reference.dart';

/// Дело, план и каталог → [CaseHubData] (D68).
///
/// - Состояние: последний ход `stop` — `stop` с его ходом. Ход — из
///   `last_turn`: `next_action` отдаёт один старший повод, и жалоба прячет
///   за собой `stop` (ревью AG-0029); без `last_turn` — по `next_action`.
///   Плана нет — `draft`; план `stale` или дело с
///   `plan_status: stale` — `stale`; иначе `plan`.
/// - Документы — по `Plan.shownDocuments`, известным каталогу: без шаблона
///   («шаблон готовится») не считаются; с `missing_fields` — «нужны
///   данные», остальные — «готовы». Ходатайство на прошедший срок
///   (`overdue_documents`, D83) — как на S8: считается, только когда срок
///   шага посчитан и прошёл.
/// - Ближайший срок — как на S8: даты шагов через [DeadlineResolver], не
///   раньше сегодня, минимальная (⏳ Q42). Даты из ответов спецблоков —
///   из сырых фактов дела (`CaseDeadlineAnchors`, D83, D89).
abstract final class CaseHubBuilder {
  static CaseHubData build({
    required Case caseEntity,
    required Plan? plan,
    required Catalog catalog,
    required LocalIntakeDraft? draft,
    required DeadlineResolver resolver,
    required DateTime today,
  }) {
    final stopTurnId = _stopTurnId(caseEntity);
    final isStale =
        plan != null &&
        (plan.stale || caseEntity.planStatus == PlanStatus.stale);
    final kind = stopTurnId != null
        ? CaseHubKind.stop
        : plan == null
        ? CaseHubKind.draft
        : isStale
        ? CaseHubKind.stale
        : CaseHubKind.plan;

    final dates = _StepDates(
      facts: caseEntity.facts,
      anchors: CaseDeadlineAnchors.of(caseEntity.rawFacts),
      resolver: resolver,
      today: today,
    );

    final hasUnfinishedDraft =
        draft != null && !draft.finished && draft.caseId == caseEntity.id;

    return CaseHubData(
      caseId: caseEntity.id,
      title: caseEntity.displayTitle,
      kind: kind,
      facts: caseEntity.facts,
      updatedAt: caseEntity.updatedAt,
      catalog: catalog,
      state: CaseStateResolver.ofCase(caseEntity, draft: draft, today: today),
      plan: plan == null
          ? null
          : _digest(
              plan,
              catalog,
              today,
              resolved: dates.of,
              isOverdueShown: dates.isOverdueShown,
            ),
      documents: plan == null
          ? null
          : _counts(plan, catalog, isOverdueShown: dates.isOverdueShown),
      stopTurnId: stopTurnId,
      activeTurnId: caseEntity.activeTurnId,
      canFillIntake: hasUnfinishedDraft,
      summary: caseEntity.summary,
    );
  }

  static String? _stopTurnId(Case caseEntity) {
    final lastTurn = caseEntity.lastTurn;
    if (lastTurn != null) {
      return lastTurn.status == TurnStatus.stop ? lastTurn.turnId : null;
    }

    final action = caseEntity.nextAction;

    return action?.kind == NextActionKind.stop ? action?.turnId : null;
  }

  static PlanDigest _digest(
    Plan plan,
    Catalog catalog,
    DateTime today, {
    required DateTime? Function(PlanStep step) resolved,
    required bool Function(PlanStep step) isOverdueShown,
  }) {
    final dates = <DateTime>[
      for (final step in plan.steps)
        if (resolved(step) case final date?)
          if (!date.isBefore(today)) date,
    ]..sort();

    return PlanDigest(
      turnId: plan.turnId,
      summary: plan.summary,
      stepCount: plan.steps.length,
      documentCount: plan
          .shownDocuments(isOverdueShown: isOverdueShown)
          .where((document) => catalog[document.templateId] != null)
          .length,
      nearestDeadline: dates.firstOrNull,
      version: plan.version,
      createdAt: plan.createdAt,
    );
  }

  static DocumentCounts _counts(
    Plan plan,
    Catalog catalog, {
    required bool Function(PlanStep step) isOverdueShown,
  }) {
    var ready = 0;
    var missing = 0;

    for (final document in plan.shownDocuments(
      isOverdueShown: isOverdueShown,
    )) {
      final item = catalog[document.templateId];
      if (item == null || !item.hasTemplate) continue;

      if (plan.missingFields[item.id]?.isNotEmpty ?? false) {
        missing++;
      } else {
        ready++;
      }
    }

    return DocumentCounts(ready: ready, missing: missing);
  }
}

/// Даты сроков шагов плана по делу — как на S8: [DeadlineResolver] с датами
/// из ответов спецблоков (D83, D89).
class _StepDates {
  const _StepDates({
    required this.facts,
    required this.anchors,
    required this.resolver,
    required this.today,
  });

  final Facts facts;
  final DeadlineAnchors anchors;
  final DeadlineResolver resolver;
  final DateTime today;

  /// Дата срока шага; срока нет или он не посчитан — `null`.
  DateTime? of(PlanStep step) => switch (step.deadline) {
    final deadline? => resolver.resolve(deadline, facts, anchors: anchors),
    null => null,
  };

  /// Ходатайство на прошедший срок в счёт: срок посчитан и прошёл (D83).
  bool isOverdueShown(PlanStep step) =>
      step.overdueDocuments.isNotEmpty && (of(step)?.isBefore(today) ?? false);
}
