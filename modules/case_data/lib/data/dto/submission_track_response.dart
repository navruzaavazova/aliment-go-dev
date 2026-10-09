import 'package:alimony_core/json/date_only_json.dart';
import 'package:case_data/domain/entities/submission_track.dart';
import 'package:json_annotation/json_annotation.dart';

part 'submission_track_response.g.dart';

/// Элемент `Case.submission_tracks` — схема `SubmissionTrack` контракта.
///
/// Enum'ы — доменные, как у `CaseResponse`: значения те же.
@JsonSerializable(createToJson: false, fieldRename: FieldRename.snake)
class SubmissionTrackResponse {
  const SubmissionTrackResponse({
    required this.submissionId,
    required this.state,
    required this.deadlineKind,
    required this.exitInPlan,
    this.deadlineFrom,
    this.deadlineTotal,
    this.elapsed,
    this.dueAt,
    this.exitTemplateId,
  });

  factory SubmissionTrackResponse.fromJson(Map<String, dynamic> json) =>
      _$SubmissionTrackResponseFromJson(json);

  final String submissionId;

  @JsonKey(unknownEnumValue: SubmissionTrackState.unknown)
  final SubmissionTrackState state;

  @JsonKey(unknownEnumValue: TrackDeadlineKind.unknown)
  final TrackDeadlineKind deadlineKind;

  @JsonKey(unknownEnumValue: TrackDeadlineFrom.unknown)
  final TrackDeadlineFrom? deadlineFrom;

  final int? deadlineTotal;
  final int? elapsed;

  @DateOnlyNullableJson()
  final DateTime? dueAt;

  final String? exitTemplateId;

  @JsonKey(defaultValue: false)
  final bool exitInPlan;
}
