// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'document_response.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

DocumentResponse _$DocumentResponseFromJson(Map<String, dynamic> json) =>
    DocumentResponse(
      id: json['id'] as String,
      templateId: json['template_id'] as String,
      status: $enumDecode(
        _$DocumentStatusDtoEnumMap,
        json['status'],
        unknownValue: DocumentStatusDto.unknown,
      ),
      missingFields: (json['missing_fields'] as List<dynamic>)
          .map((e) => MissingFieldDto.fromJson(e as Map<String, dynamic>))
          .toList(),
      file: json['file'] == null
          ? null
          : FileLinkDto.fromJson(json['file'] as Map<String, dynamic>),
    );

const _$DocumentStatusDtoEnumMap = {
  DocumentStatusDto.ready: 'ready',
  DocumentStatusDto.missingFields: 'missing_fields',
  DocumentStatusDto.unknown: 'unknown',
};

MissingFieldDto _$MissingFieldDtoFromJson(Map<String, dynamic> json) =>
    MissingFieldDto(
      field: json['field'] as String,
      label: json['label'] as String,
      isRequired: json['required'] as bool,
      kind: $enumDecode(
        _$MissingFieldKindDtoEnumMap,
        json['kind'],
        unknownValue: MissingFieldKindDto.unknown,
      ),
      isTransient: json['transient'] as bool,
      hint: json['hint'] as String?,
      group: json['group'] as String?,
      affectsParagraph: json['affects_paragraph'] as String?,
      maxLength: (json['max_length'] as num?)?.toInt(),
      notice: $enumDecodeNullable(
        _$MissingFieldNoticeDtoEnumMap,
        json['notice'],
        unknownValue: MissingFieldNoticeDto.unknown,
      ),
    );

const _$MissingFieldKindDtoEnumMap = {
  MissingFieldKindDto.text: 'text',
  MissingFieldKindDto.multiline: 'multiline',
  MissingFieldKindDto.date: 'date',
  MissingFieldKindDto.number: 'number',
  MissingFieldKindDto.unknown: 'unknown',
};

const _$MissingFieldNoticeDtoEnumMap = {
  MissingFieldNoticeDto.ufsspInstruction: 'ufssp_instruction',
  MissingFieldNoticeDto.documentOnly: 'document_only',
  MissingFieldNoticeDto.unknown: 'unknown',
};

FileLinkDto _$FileLinkDtoFromJson(Map<String, dynamic> json) => FileLinkDto(
  url: json['url'] as String,
  expiresAt: DateTime.parse(json['expires_at'] as String),
  fileName: json['file_name'] as String,
);
