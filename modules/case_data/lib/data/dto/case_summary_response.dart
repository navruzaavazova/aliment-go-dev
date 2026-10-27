import 'package:case_data/data/dto/case_digest_response.dart';
import 'package:case_data/data/dto/next_action_response.dart';
import 'package:case_data/domain/entities/case_status.dart';
import 'package:case_data/domain/entities/plan_status.dart';
import 'package:json_annotation/json_annotation.dart';

part 'case_summary_response.g.dart';

/// Элемент `GET /api/v1/cases` — схема `CaseSummary` контракта, без `facts`.
///
/// Обёртку `CaseList` своего DTO не получила: из неё берётся только
/// `items` — это делает `ListParser(forKey: 'items')`. `toJson` — для кэша
/// списка на устройстве (D70): ответ возвращается в ту же форму.
@JsonSerializable(fieldRename: FieldRename.snake, explicitToJson: true)
class CaseSummaryResponse {
  const CaseSummaryResponse({
    required this.id,
    required this.title,
    required this.status,
    required this.planStatus,
    required this.createdAt,
    required this.updatedAt,
    this.customTitle,
    this.archivedAt,
    this.activeTurnId,
    this.nextAction,
    this.digest,
  });

  factory CaseSummaryResponse.fromJson(Map<String, dynamic> json) =>
      _$CaseSummaryResponseFromJson(json);

  final String id;
  final String title;

  /// Своё название (AG-0031); ПДн — свободный текст.
  final String? customTitle;

  /// Когда дело завершили; `null` — не завершено (AG-0031).
  final DateTime? archivedAt;

  @JsonKey(unknownEnumValue: CaseStatus.unknown)
  final CaseStatus status;

  @JsonKey(unknownEnumValue: PlanStatus.unknown)
  final PlanStatus planStatus;

  final String? activeTurnId;

  /// Поле обязательное, но `null` — «делать нечего»; у сервера без поля —
  /// тоже `null`, а не падение.
  final NextActionResponse? nextAction;

  /// Обязательное (D69); у сервера без поля — пустая сводка.
  final CaseDigestResponse? digest;

  final DateTime createdAt;
  final DateTime updatedAt;

  Map<String, dynamic> toJson() => _$CaseSummaryResponseToJson(this);
}
