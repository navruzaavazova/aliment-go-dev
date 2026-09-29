import 'package:json_annotation/json_annotation.dart';

part 'document_response.g.dart';

/// Статус собранного документа — `Document.status`.
enum DocumentStatusDto {
  @JsonValue('ready')
  ready,
  @JsonValue('missing_fields')
  missingFields,
  unknown,
}

/// Ответ `renderDocument` — схема `Document`. Поля, которые клиенту не нужны
/// (`id`, `plan_id`, `generated_at`), не разбираются.
@JsonSerializable(createToJson: false, fieldRename: FieldRename.snake)
class DocumentResponse {
  const DocumentResponse({
    required this.templateId,
    required this.status,
    required this.missingFields,
    this.file,
  });

  factory DocumentResponse.fromJson(Map<String, dynamic> json) =>
      _$DocumentResponseFromJson(json);

  final String templateId;

  @JsonKey(unknownEnumValue: DocumentStatusDto.unknown)
  final DocumentStatusDto status;

  final List<String> missingFields;

  /// При `ready` — ссылка на .docx, при `missing_fields` — `null`.
  final FileLinkDto? file;
}

/// Подписанная ссылка — схема `FileLink`.
@JsonSerializable(createToJson: false, fieldRename: FieldRename.snake)
class FileLinkDto {
  const FileLinkDto({
    required this.url,
    required this.expiresAt,
    required this.fileName,
  });

  factory FileLinkDto.fromJson(Map<String, dynamic> json) =>
      _$FileLinkDtoFromJson(json);

  final String url;
  final DateTime expiresAt;
  final String fileName;
}
