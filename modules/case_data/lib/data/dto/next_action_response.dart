import 'package:alimony_core/json/date_only_json.dart';
import 'package:case_data/domain/entities/next_action_kind.dart';
import 'package:json_annotation/json_annotation.dart';

part 'next_action_response.g.dart';

/// `CaseSummary.next_action` — схема `NextAction` контракта (D68).
///
/// Enum — доменный, как у `CaseResponse`: значения те же.
@JsonSerializable(createToJson: false, fieldRename: FieldRename.snake)
class NextActionResponse {
  const NextActionResponse({
    required this.kind,
    this.turnId,
    this.submissionId,
    this.templateId,
    this.inPlan,
    this.dueAt,
    this.documents,
  });

  factory NextActionResponse.fromJson(Map<String, dynamic> json) =>
      _$NextActionResponseFromJson(json);

  @JsonKey(unknownEnumValue: NextActionKind.unknown)
  final NextActionKind kind;

  final String? turnId;
  final String? submissionId;
  final String? templateId;
  final bool? inPlan;

  @DateOnlyNullableJson()
  final DateTime? dueAt;

  final int? documents;
}
