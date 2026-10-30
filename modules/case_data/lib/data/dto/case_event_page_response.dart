import 'package:json_annotation/json_annotation.dart';

part 'case_event_page_response.g.dart';

/// Ответ `GET /cases/{case_id}/events` — схема `CaseEventPage` контракта.
///
/// [items] — сырые объекты: события разбирает маппер по одному, и событие
/// не по схеме или незнакомого вида пропускается, а не роняет страницу (D15).
@JsonSerializable(createToJson: false, fieldRename: FieldRename.snake)
class CaseEventPageResponse {
  const CaseEventPageResponse({required this.items, this.nextCursor});

  factory CaseEventPageResponse.fromJson(Map<String, dynamic> json) =>
      _$CaseEventPageResponseFromJson(json);

  final List<Map<String, dynamic>> items;
  final String? nextCursor;
}
