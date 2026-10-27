import 'package:alimony_core/json/date_only_json.dart';
import 'package:case_data/domain/entities/exit_reason.dart';
import 'package:case_data/domain/entities/next_action_kind.dart';
import 'package:case_data/domain/entities/submission_track.dart';
import 'package:json_annotation/json_annotation.dart';

part 'next_action_response.g.dart';

/// `CaseSummary.next_action` — схема `NextAction` контракта (D68, D69).
///
/// Enum — доменный, как у `CaseResponse`: значения те же.
@JsonSerializable(fieldRename: FieldRename.snake)
class NextActionResponse {
  const NextActionResponse({
    required this.kind,
    this.turnId,
    this.submissionId,
    this.exitReason,
    this.responseAt,
    this.templateId,
    this.inPlan,
    this.dueAt,
    this.deadlineKind,
    this.deadlineTotal,
    this.elapsed,
    this.documents,
  });

  factory NextActionResponse.fromJson(Map<String, dynamic> json) =>
      _$NextActionResponseFromJson(json);

  @JsonKey(unknownEnumValue: NextActionKind.unknown)
  final NextActionKind kind;

  final String? turnId;
  final String? submissionId;

  @JsonKey(unknownEnumValue: ExitReason.unknown)
  final ExitReason? exitReason;

  @DateOnlyNullableJson()
  final DateTime? responseAt;

  final String? templateId;
  final bool? inPlan;

  @DateOnlyNullableJson()
  final DateTime? dueAt;

  @JsonKey(unknownEnumValue: TrackDeadlineKind.unknown)
  final TrackDeadlineKind? deadlineKind;

  final int? deadlineTotal;
  final int? elapsed;

  final int? documents;

  Map<String, dynamic> toJson() => _$NextActionResponseToJson(this);
}
