import 'package:json_annotation/json_annotation.dart';

part 'case_event_page_response.g.dart';

/// Ответ `GET /cases/{case_id}/events` — схема `CaseEventPage` контракта.
///
/// [items] — сырые элементы, не обязательно объекты: события разбирает
/// репозиторий по одному, и не-объект, событие не по схеме или незнакомого
/// вида пропускается, а не роняет страницу (D15, ревью AG-0033).
@JsonSerializable(createToJson: false, fieldRename: FieldRename.snake)
class CaseEventPageResponse {
  const CaseEventPageResponse({required this.items, this.nextCursor});

  factory CaseEventPageResponse.fromJson(Map<String, dynamic> json) =>
      _$CaseEventPageResponseFromJson(json);

  final List<Object?> items;
  final String? nextCursor;
}
