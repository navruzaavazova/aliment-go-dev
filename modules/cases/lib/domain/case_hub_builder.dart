import 'package:alimony_core/alimony_core.dart';
import 'package:case_data/case_data.dart';
import 'package:cases/domain/case_pill.dart';
import 'package:cases/domain/entities/case_hub_data.dart';
import 'package:reference/reference.dart';

/// Дело, план и каталог → [CaseHubData] (D68).
///
/// - Состояние: последний ход `stop` (по `next_action`) — `stop`, если
///   известен его ход; плана нет — `draft`; план `stale` или дело с
///   `plan_status: stale` — `stale`; иначе `plan`.
/// - Документы — по `Plan.documents`, известным каталогу: без шаблона
///   («шаблон готовится») не считаются; с `missing_fields` — «нужны
///   данные», остальные — «готовы».
/// - Ближайший срок — как на S8: даты шагов через [DeadlineResolver], не
///   раньше сегодня, минимальная (⏳ Q42).
abstract final class CaseHubBuilder {
  static CaseHubData build({
    required Case caseEntity,
    required Plan? plan,
    required Catalog catalog,
    required LocalIntakeDraft? draft,
    required DeadlineResolver resolver,
    required DateTime today,
  }) {
    final stopTurnId = caseEntity.nextAction?.kind == NextActionKind.stop
        ? caseEntity.nextAction?.turnId
        : null;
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

    final hasUnfinishedDraft =
        draft != null && !draft.finished && draft.caseId == caseEntity.id;

    return CaseHubData(
      caseId: caseEntity.id,
      title: caseEntity.title,
      kind: kind,
      facts: caseEntity.facts,
      updatedAt: caseEntity.updatedAt,
      catalog: catalog,
      pill: CasePill.ofCase(caseEntity, hasUnfinishedDraft: hasUnfinishedDraft),
      plan: plan == null
          ? null
          : _digest(plan, caseEntity.facts, catalog, resolver, today),
      documents: plan == null ? null : _counts(plan, catalog),
      stopTurnId: stopTurnId,
      activeTurnId: caseEntity.activeTurnId,
      canFillIntake: hasUnfinishedDraft,
    );
  }

  static PlanDigest _digest(
    Plan plan,
    Facts facts,
    Catalog catalog,
    DeadlineResolver resolver,
    DateTime today,
  ) {
    final dates = <DateTime>[
      for (final step in plan.steps)
        if (step.deadline case final deadline?)
          if (resolver.resolve(deadline, facts) case final date?)
            if (!date.isBefore(today)) date,
    ]..sort();

    return PlanDigest(
      turnId: plan.turnId,
      summary: plan.summary,
      stepCount: plan.steps.length,
      documentCount: plan.documents
          .where((document) => catalog[document.templateId] != null)
          .length,
      nearestDeadline: dates.firstOrNull,
      version: plan.version,
      createdAt: plan.createdAt,
    );
  }

  static DocumentCounts _counts(Plan plan, Catalog catalog) {
    var ready = 0;
    var missing = 0;

    for (final document in plan.documents) {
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
