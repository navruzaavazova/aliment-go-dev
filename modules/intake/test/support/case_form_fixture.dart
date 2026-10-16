import 'package:alimony_core/alimony_core.dart';
import 'package:case_data/case_data.dart';
import 'package:intake/presentation/submission_form/submission_form_args.dart';

import 'catalog_fixture.dart';

/// Форма подачи из «Мои подачи» (AG-0023). «Сегодня» в тестах —
/// 20.09.2026. Подача почтой 01.09, вручена 03.09; срок ответа — 16
/// рабочих дней, до 25.09 (трек бэкенда).
abstract final class CaseFormFixture {
  static const caseId = 'case-1';
  static const submissionId = 'sub-1';

  static final submission = Submission(
    id: submissionId,
    templateId: CatalogFixture.calc.id,
    submittedAt: DateTime(2026, 9),
    deliveredAt: DateTime(2026, 9, 3),
    channel: SubmissionChannel.post,
    trackingNumber: '80084512345678',
  );

  static final waitingTrack = SubmissionTrack(
    submissionId: submissionId,
    state: SubmissionTrackState.waiting,
    deadlineKind: TrackDeadlineKind.workingDays,
    deadlineFrom: TrackDeadlineFrom.delivery,
    deadlineTotal: 16,
    elapsed: 12,
    dueAt: DateTime(2026, 9, 25),
    exitInPlan: false,
  );

  /// Отказ 10.09 — жалоба 10 рабочих дней, до 24.09; жалоба в плане.
  static final refused = Submission(
    id: submissionId,
    templateId: CatalogFixture.calc.id,
    submittedAt: DateTime(2026, 9),
    deliveredAt: DateTime(2026, 9, 3),
    channel: SubmissionChannel.post,
    trackingNumber: '80084512345678',
    response: SubmissionResponse.refusal,
    responseAt: DateTime(2026, 9, 10),
  );

  static final appealTrack = SubmissionTrack(
    submissionId: submissionId,
    state: SubmissionTrackState.appeal,
    deadlineKind: TrackDeadlineKind.workingDays,
    deadlineFrom: TrackDeadlineFrom.refusal,
    deadlineTotal: 10,
    elapsed: 7,
    dueAt: DateTime(2026, 9, 24),
    exitTemplateId: 'complaint_osp_head',
    exitInPlan: true,
  );

  static SubmissionFormArgs edit({
    Submission? submission,
    SubmissionTrack? track,
    SubmissionFormFocus focus = SubmissionFormFocus.none,
  }) => SubmissionFormArgs.editInCase(
    caseId: caseId,
    submission: submission ?? CaseFormFixture.submission,
    item: CatalogFixture.calc,
    track: track ?? waitingTrack,
    focus: focus,
  );

  static SubmissionFormArgs create() =>
      SubmissionFormArgs.fromCase(item: CatalogFixture.calc, caseId: caseId);

  static final caseEntity = Case(
    id: caseId,
    title: 'Дело о взыскании алиментов',
    status: CaseStatus.active,
    planStatus: PlanStatus.actual,
    createdAt: DateTime.utc(2026, 9),
    updatedAt: DateTime.utc(2026, 9, 20),
    facts: Facts(submissions: [submission]),
    submissionTracks: [waitingTrack],
  );
}
