import 'package:alimony_core/alimony_core.dart';
import 'package:case_data/case_data.dart';
import 'package:reference/reference.dart';
import 'package:submissions/domain/entities/exit_step.dart';
import 'package:submissions/domain/entities/my_submissions_data.dart';
import 'package:submissions/domain/entities/submission_item.dart';

/// Сборка «Мои подачи» из дела, каталога и плана — чисто, без сети.
///
/// Вкладки — по `state` трека (`SubmissionTracksSummary.tabOf`), порядок —
/// SPEC AG-0023 §2:
/// - «Активные»: срок вышел → по ближайшему сроку (ответа или жалобы) →
///   «В пути» в конце;
/// - «С ответом»: по дате ответа, новые сверху;
/// - «Все»: по дате подачи, новые сверху.
/// Равные — по дате подачи, новые сверху.
abstract final class MySubmissionsBuilder {
  static MySubmissionsData build({
    required Case caseEntity,
    required Catalog catalog,
    Plan? plan,
  }) {
    final items = [
      for (final submission in caseEntity.facts.submissions)
        _item(submission, caseEntity, catalog, plan),
    ];

    List<SubmissionItem> inTab(SubmissionTab tab) => [
      for (final item in items)
        if (SubmissionTracksSummary.tabOf(item.state) == tab) item,
    ];

    return MySubmissionsData(
      caseEntity: caseEntity,
      active: inTab(SubmissionTab.active)..sort(_activeOrder),
      answered: inTab(SubmissionTab.answered)..sort(_answeredOrder),
      all: [...items]..sort(_bySubmittedDesc),
    );
  }

  static SubmissionItem _item(
    Submission submission,
    Case caseEntity,
    Catalog catalog,
    Plan? plan,
  ) {
    final track = caseEntity.trackOf(submission.id);
    final exitId = track?.exitTemplateId;

    return SubmissionItem(
      submission: submission,
      track: track,
      document: catalog[submission.templateId],
      exitDocument: exitId == null ? null : catalog[exitId],
      exitStep: exitId != null && (track?.exitInPlan ?? false)
          ? _exitStep(plan, exitId)
          : null,
    );
  }

  /// Первый шаг плана с документом [templateId]; документ плана без шага —
  /// шаг без номера. Плана нет или документа в нём нет — `null`.
  static ExitStep? _exitStep(Plan? plan, String templateId) {
    if (plan == null) return null;

    for (final step in plan.steps) {
      if (step.documents.contains(templateId)) {
        return ExitStep(
          planCreatedAt: plan.createdAt,
          number: step.n,
          title: step.title,
          deadline: step.deadline,
        );
      }
    }

    final isPlanDocument = plan.documents.any(
      (document) => document.templateId == templateId,
    );

    return isPlanDocument ? ExitStep(planCreatedAt: plan.createdAt) : null;
  }

  static int _activeOrder(SubmissionItem a, SubmissionItem b) {
    final byRank = _activeRank(a).compareTo(_activeRank(b));
    if (byRank != 0) return byRank;

    final aDue = a.track?.dueAt;
    final bDue = b.track?.dueAt;
    if (aDue != null && bDue != null && aDue != bDue) {
      return aDue.compareTo(bDue);
    }
    if (aDue != null && bDue == null) return -1;
    if (aDue == null && bDue != null) return 1;

    return _bySubmittedDesc(a, b);
  }

  /// Срок вышел — 0, идёт срок — 1, «В пути» — 2.
  static int _activeRank(SubmissionItem item) => switch (item.state) {
    SubmissionTrackState.overdue => 0,
    SubmissionTrackState.inTransit => 2,
    _ => 1,
  };

  static int _answeredOrder(SubmissionItem a, SubmissionItem b) {
    final aAt = a.submission.responseAt;
    final bAt = b.submission.responseAt;
    if (aAt != null && bAt != null && aAt != bAt) return bAt.compareTo(aAt);
    if (aAt != null && bAt == null) return -1;
    if (aAt == null && bAt != null) return 1;

    return _bySubmittedDesc(a, b);
  }

  static int _bySubmittedDesc(SubmissionItem a, SubmissionItem b) =>
      b.submission.submittedAt.compareTo(a.submission.submittedAt);
}
