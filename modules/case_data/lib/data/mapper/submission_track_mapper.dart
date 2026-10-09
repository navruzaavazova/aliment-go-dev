import 'package:case_data/data/dto/submission_track_response.dart';
import 'package:case_data/domain/entities/submission_track.dart';

/// `SubmissionTrackResponse` → [SubmissionTrack].
extension SubmissionTrackMapper on SubmissionTrackResponse {
  SubmissionTrack toEntity() => SubmissionTrack(
    submissionId: submissionId,
    state: state,
    deadlineKind: deadlineKind,
    deadlineFrom: deadlineFrom,
    deadlineTotal: deadlineTotal,
    elapsed: elapsed,
    dueAt: dueAt,
    exitTemplateId: exitTemplateId,
    exitInPlan: exitInPlan,
  );
}
