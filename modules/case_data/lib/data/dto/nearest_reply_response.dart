import 'package:alimony_core/json/date_only_json.dart';
import 'package:case_data/domain/entities/submission_track.dart';
import 'package:json_annotation/json_annotation.dart';

part 'nearest_reply_response.g.dart';

/// `CaseDigest.nearest_reply` — схема `NearestReply` контракта (D69).
@JsonSerializable(fieldRename: FieldRename.snake)
class NearestReplyResponse {
  const NearestReplyResponse({
    required this.submissionId,
    required this.dueAt,
    required this.deadlineKind,
    required this.deadlineTotal,
    required this.elapsed,
  });

  factory NearestReplyResponse.fromJson(Map<String, dynamic> json) =>
      _$NearestReplyResponseFromJson(json);

  final String submissionId;

  @DateOnlyJson()
  final DateTime dueAt;

  @JsonKey(unknownEnumValue: TrackDeadlineKind.unknown)
  final TrackDeadlineKind deadlineKind;

  final int deadlineTotal;
  final int elapsed;

  Map<String, dynamic> toJson() => _$NearestReplyResponseToJson(this);
}
