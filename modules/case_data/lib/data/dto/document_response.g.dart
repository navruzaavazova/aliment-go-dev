// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'document_response.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

DocumentResponse _$DocumentResponseFromJson(Map<String, dynamic> json) =>
    DocumentResponse(
      templateId: json['template_id'] as String,
      status: $enumDecode(
        _$DocumentStatusDtoEnumMap,
        json['status'],
        unknownValue: DocumentStatusDto.unknown,
      ),
      missingFields: (json['missing_fields'] as List<dynamic>)
          .map((e) => e as String)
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

FileLinkDto _$FileLinkDtoFromJson(Map<String, dynamic> json) => FileLinkDto(
  url: json['url'] as String,
  expiresAt: DateTime.parse(json['expires_at'] as String),
  fileName: json['file_name'] as String,
);
