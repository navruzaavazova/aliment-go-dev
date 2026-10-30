import 'package:alimony_core/alimony_core.dart';
import 'package:plan/domain/entities/plan_screen_data.dart';
import 'package:plan/domain/entities/submissions_entry.dart';
import 'package:reference/reference.dart';

/// План хода → [PlanScreenData]: чистые функции логики показа S8 (AG-0015).
///
/// - Группа — по `phase`: `now` и незнакомая — «сейчас», `later` — «потом»,
///   `if` с условием — «если»; `if` без условия (валидатор такого не
///   пропускает) — «сейчас», чтобы шаг не потерялся.
/// - Статус строки: нет шаблона — `noTemplate`; подан не раньше дня плана
///   (`PlanSubmissions.latestSince`, D62) — `submitted`; `missing_fields`
///   не пуст — `missing`; иначе `ready`. `submitted` важнее `missing`:
///   отметить можно только собранный документ, а `missing_fields` плана
///   мог устареть. `template_id`, которого нет в каталоге, скрыт.
/// - Дата срока — [DeadlineResolver]. Дата раньше сегодняшней — как
///   непосчитанная: бейджа нет, срок относительный (⏳ Q42). Бейдж «ОТВЕТ ДО» —
///   только у `wait` с датой; «ближайший срок» — минимальная из оставшихся.
/// - Прежняя версия (S8 в архиве, D72) — сроки только относительные: дат,
///   бейджа и ближайшего срока нет. Подачи и ответы на день той версии
///   неизвестны, а по нынешнему делу срок был бы не тот (ревью AG-0033).
abstract final class PlanGrouping {
  static PlanScreenData build({
    required Plan plan,
    required String caseTitle,
    required Facts facts,
    required Catalog catalog,
    required DeadlineResolver resolver,
    required DateTime today,
    SubmissionsEntry? submissionsEntry,
    DateTime? archivedAt,
    PlanVersionArchive? archive,
  }) {
    final items = [
      for (final step in plan.steps)
        _item(
          step,
          plan: plan,
          facts: facts,
          catalog: catalog,
          resolver: resolver,
          today: today,
          isArchive: archive != null,
        ),
    ];
    final dates = [for (final item in items) ?item.dueDate]..sort();
    final documentCount = plan.documents
        .where((document) => catalog[document.templateId] != null)
        .length;

    return PlanScreenData(
      algorithm: plan.algorithm,
      caseTitle: caseTitle,
      createdAt: plan.createdAt,
      summary: plan.summary,
      stepCount: plan.steps.length,
      documentCount: documentCount,
      nearestDeadline: dates.firstOrNull,
      warnings: [for (final warning in plan.warnings) warning.text],
      assumptions: plan.assumptions,
      groups: _groups(plan.steps, items),
      // По каталогу, а не по сырому списку: документы, которых в каталоге
      // нет, не показываются — план из одних таких — S8-wait, а не «0 документов».
      hasDocuments: documentCount > 0,
      submissionsEntry: submissionsEntry,
      archivedAt: archivedAt,
      archive: archive,
    );
  }

  static List<PlanStepGroup> _groups(
    List<PlanStep> steps,
    List<PlanStepItem> items,
  ) {
    final byKind = <PlanGroupKind, List<PlanStepItem>>{};
    for (final (index, step) in steps.indexed) {
      (byKind[_kind(step)] ??= []).add(items[index]);
    }

    return [
      for (final kind in PlanGroupKind.values)
        if (byKind[kind] case final groupSteps?)
          PlanStepGroup(kind: kind, steps: List.unmodifiable(groupSteps)),
    ];
  }

  static PlanGroupKind _kind(PlanStep step) => switch (step.phase) {
    PlanPhase.later => PlanGroupKind.later,
    PlanPhase.conditional when step.condition != null =>
      PlanGroupKind.conditional,
    PlanPhase.now ||
    PlanPhase.conditional ||
    PlanPhase.unknown => PlanGroupKind.now,
  };

  static PlanStepItem _item(
    PlanStep step, {
    required Plan plan,
    required Facts facts,
    required Catalog catalog,
    required DeadlineResolver resolver,
    required DateTime today,
    required bool isArchive,
  }) {
    final deadline = step.deadline;
    final resolved = deadline == null || isArchive
        ? null
        : resolver.resolve(deadline, facts);
    final dueDate = resolved == null || resolved.isBefore(today)
        ? null
        : resolved;

    return PlanStepItem(
      number: step.n,
      title: step.title,
      body: step.body,
      documents: [
        for (final id in step.documents)
          if (catalog[id] case final item?)
            _document(item, plan, facts, isArchive: isArchive),
      ],
      condition: _kind(step) == PlanGroupKind.conditional
          ? step.condition?.text
          : null,
      deadline: deadline,
      dueDate: dueDate,
      showsWaitBadge: step.kind == StepKind.wait && dueDate != null,
    );
  }

  static PlanDocumentItem _document(
    CatalogItem item,
    Plan plan,
    Facts facts, {
    required bool isArchive,
  }) => PlanDocumentItem(
    templateId: item.id,
    title: item.title,
    status: _status(item, plan, facts, isArchive: isArchive),
  );

  static PlanDocumentStatus _status(
    CatalogItem item,
    Plan plan,
    Facts facts, {
    required bool isArchive,
  }) {
    // Прежняя версия — без статусов: они про текущее дело (D72).
    if (isArchive) return PlanDocumentStatus.archived;
    if (!item.hasTemplate) return PlanDocumentStatus.noTemplate;
    if (_isSubmitted(item.id, plan, facts)) return PlanDocumentStatus.submitted;

    return (plan.missingFields[item.id]?.isNotEmpty ?? false)
        ? PlanDocumentStatus.missing
        : PlanDocumentStatus.ready;
  }

  static bool _isSubmitted(String templateId, Plan plan, Facts facts) =>
      PlanSubmissions.latestSince(
        facts.submissions,
        templateId,
        plan.createdAt,
      ) !=
      null;
}
