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
/// (`plan_id`, `generated_at`), не разбираются.
@JsonSerializable(createToJson: false, fieldRename: FieldRename.snake)
class DocumentResponse {
  const DocumentResponse({
    required this.id,
    required this.templateId,
    required this.status,
    required this.missingFields,
    this.file,
  });

  factory DocumentResponse.fromJson(Map<String, dynamic> json) =>
      _$DocumentResponseFromJson(json);

  /// Для новой ссылки на файл — `getDocumentFile` (D61).
  final String id;

  final String templateId;

  @JsonKey(unknownEnumValue: DocumentStatusDto.unknown)
  final DocumentStatusDto status;

  final List<MissingFieldDto> missingFields;

  /// При `ready` — ссылка на .docx, при `missing_fields` — `null`.
  final FileLinkDto? file;
}

/// Вид ввода — `MissingField.kind`.
enum MissingFieldKindDto {
  @JsonValue('text')
  text,
  @JsonValue('multiline')
  multiline,
  @JsonValue('date')
  date,
  @JsonValue('number')
  number,
  unknown,
}

/// Плашка над группой — `MissingField.notice` (D65).
enum MissingFieldNoticeDto {
  @JsonValue('ufssp_instruction')
  ufsspInstruction,
  @JsonValue('document_only')
  documentOnly,
  unknown,
}

/// Поле дозаполнения S9 — схема `MissingField` (D61).
@JsonSerializable(createToJson: false, fieldRename: FieldRename.snake)
class MissingFieldDto {
  const MissingFieldDto({
    required this.field,
    required this.label,
    required this.isRequired,
    required this.kind,
    required this.isTransient,
    this.hint,
    this.group,
    this.affectsParagraph,
    this.maxLength,
    this.notice,
  });

  factory MissingFieldDto.fromJson(Map<String, dynamic> json) =>
      _$MissingFieldDtoFromJson(json);

  final String field;
  final String label;
  final String? hint;

  @JsonKey(name: 'required')
  final bool isRequired;

  @JsonKey(unknownEnumValue: MissingFieldKindDto.unknown)
  final MissingFieldKindDto kind;

  final String? group;
  final String? affectsParagraph;

  @JsonKey(name: 'transient')
  final bool isTransient;

  final int? maxLength;

  @JsonKey(unknownEnumValue: MissingFieldNoticeDto.unknown)
  final MissingFieldNoticeDto? notice;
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
