// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'question_bank_response.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

QuestionBankResponse _$QuestionBankResponseFromJson(
  Map<String, dynamic> json,
) => QuestionBankResponse(
  version: json['version'] as String,
  questions: (json['questions'] as List<dynamic>)
      .map((e) => QuestionDto.fromJson(e as Map<String, dynamic>))
      .toList(),
);

Map<String, dynamic> _$QuestionBankResponseToJson(
  QuestionBankResponse instance,
) => <String, dynamic>{
  'version': instance.version,
  'questions': instance.questions.map((e) => e.toJson()).toList(),
};

QuestionDto _$QuestionDtoFromJson(Map<String, dynamic> json) => QuestionDto(
  id: json['id'] as String,
  block: json['block'] as String,
  text: json['text'] as String,
  type: $enumDecode(
    _$QuestionTypeEnumMap,
    json['type'],
    unknownValue: QuestionType.unknown,
  ),
  options: (json['options'] as List<dynamic>)
      .map((e) => QuestionOptionDto.fromJson(e as Map<String, dynamic>))
      .toList(),
  field: json['field'] as String,
);

Map<String, dynamic> _$QuestionDtoToJson(QuestionDto instance) =>
    <String, dynamic>{
      'id': instance.id,
      'block': instance.block,
      'text': instance.text,
      'type': _$QuestionTypeEnumMap[instance.type]!,
      'options': instance.options.map((e) => e.toJson()).toList(),
      'field': instance.field,
    };

const _$QuestionTypeEnumMap = {
  QuestionType.single: 'single',
  QuestionType.multi: 'multi',
  QuestionType.text: 'text',
  QuestionType.number: 'number',
  QuestionType.date: 'date',
  QuestionType.period: 'period',
  QuestionType.region: 'region',
  QuestionType.unknown: 'unknown',
};

QuestionOptionDto _$QuestionOptionDtoFromJson(Map<String, dynamic> json) =>
    QuestionOptionDto(
      value: json['value'] as String,
      label: json['label'] as String,
    );

Map<String, dynamic> _$QuestionOptionDtoToJson(QuestionOptionDto instance) =>
    <String, dynamic>{'value': instance.value, 'label': instance.label};
