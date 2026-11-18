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
  blocks: (json['blocks'] as List<dynamic>?)
      ?.map((e) => QuestionBlockDto.fromJson(e as Map<String, dynamic>))
      .toList(),
);

Map<String, dynamic> _$QuestionBankResponseToJson(
  QuestionBankResponse instance,
) => <String, dynamic>{
  'version': instance.version,
  'questions': instance.questions.map((e) => e.toJson()).toList(),
  'blocks': instance.blocks?.map((e) => e.toJson()).toList(),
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
  fields:
      (json['fields'] as List<dynamic>?)
          ?.map((e) => QuestionFieldDto.fromJson(e as Map<String, dynamic>))
          .toList() ??
      [],
  followUp: json['follow_up'] == null
      ? null
      : QuestionFollowUpDto.fromJson(json['follow_up'] as Map<String, dynamic>),
  showIf: json['show_if'] == null
      ? null
      : QuestionShowIfDto.fromJson(json['show_if'] as Map<String, dynamic>),
  askWhen: json['ask_when'] as String?,
);

Map<String, dynamic> _$QuestionDtoToJson(QuestionDto instance) =>
    <String, dynamic>{
      'id': instance.id,
      'block': instance.block,
      'text': instance.text,
      'type': _$QuestionTypeEnumMap[instance.type]!,
      'options': instance.options.map((e) => e.toJson()).toList(),
      'field': instance.field,
      'fields': instance.fields.map((e) => e.toJson()).toList(),
      'follow_up': instance.followUp?.toJson(),
      'show_if': instance.showIf?.toJson(),
      'ask_when': instance.askWhen,
    };

const _$QuestionTypeEnumMap = {
  QuestionType.single: 'single',
  QuestionType.multi: 'multi',
  QuestionType.text: 'text',
  QuestionType.number: 'number',
  QuestionType.date: 'date',
  QuestionType.period: 'period',
  QuestionType.region: 'region',
  QuestionType.fields: 'fields',
  QuestionType.unknown: 'unknown',
};

QuestionOptionDto _$QuestionOptionDtoFromJson(Map<String, dynamic> json) =>
    QuestionOptionDto(
      value: json['value'] as String,
      label: json['label'] as String,
      exclusive: json['exclusive'] as bool? ?? false,
    );

Map<String, dynamic> _$QuestionOptionDtoToJson(QuestionOptionDto instance) =>
    <String, dynamic>{
      'value': instance.value,
      'label': instance.label,
      'exclusive': instance.exclusive,
    };

QuestionFieldDto _$QuestionFieldDtoFromJson(Map<String, dynamic> json) =>
    QuestionFieldDto(
      key: json['key'] as String,
      label: json['label'] as String,
      required: json['required'] as bool,
    );

Map<String, dynamic> _$QuestionFieldDtoToJson(QuestionFieldDto instance) =>
    <String, dynamic>{
      'key': instance.key,
      'label': instance.label,
      'required': instance.required,
    };

QuestionFollowUpDto _$QuestionFollowUpDtoFromJson(Map<String, dynamic> json) =>
    QuestionFollowUpDto(
      onValue: json['on_value'] as String,
      type: $enumDecode(
        _$QuestionFollowUpKindEnumMap,
        json['type'],
        unknownValue: QuestionFollowUpKind.unknown,
      ),
      label: json['label'] as String?,
      maxLength: (json['max_length'] as num?)?.toInt(),
    );

Map<String, dynamic> _$QuestionFollowUpDtoToJson(
  QuestionFollowUpDto instance,
) => <String, dynamic>{
  'on_value': instance.onValue,
  'type': _$QuestionFollowUpKindEnumMap[instance.type]!,
  'label': instance.label,
  'max_length': instance.maxLength,
};

const _$QuestionFollowUpKindEnumMap = {
  QuestionFollowUpKind.yearPeriod: 'year_period',
  QuestionFollowUpKind.monthPeriod: 'month_period',
  QuestionFollowUpKind.date: 'date',
  QuestionFollowUpKind.text: 'text',
  QuestionFollowUpKind.unknown: 'unknown',
};

QuestionShowIfDto _$QuestionShowIfDtoFromJson(Map<String, dynamic> json) =>
    QuestionShowIfDto(
      questionId: json['question_id'] as String,
      values: (json['values'] as List<dynamic>)
          .map((e) => e as String)
          .toList(),
    );

Map<String, dynamic> _$QuestionShowIfDtoToJson(QuestionShowIfDto instance) =>
    <String, dynamic>{
      'question_id': instance.questionId,
      'values': instance.values,
    };

QuestionBlockDto _$QuestionBlockDtoFromJson(
  Map<String, dynamic> json,
) => QuestionBlockDto(
  id: json['id'] as String,
  title: json['title'] as String,
  hint: json['hint'] as String,
  order: (json['order'] as num).toInt(),
  closedReasons:
      (json['closed_reasons'] as List<dynamic>?)
          ?.map((e) => BlockClosedReasonDto.fromJson(e as Map<String, dynamic>))
          .toList() ??
      [],
  checklists:
      (json['checklists'] as List<dynamic>?)
          ?.map((e) => BlockChecklistDto.fromJson(e as Map<String, dynamic>))
          .toList() ??
      [],
);

Map<String, dynamic> _$QuestionBlockDtoToJson(QuestionBlockDto instance) =>
    <String, dynamic>{
      'id': instance.id,
      'title': instance.title,
      'hint': instance.hint,
      'order': instance.order,
      'closed_reasons': instance.closedReasons.map((e) => e.toJson()).toList(),
      'checklists': instance.checklists.map((e) => e.toJson()).toList(),
    };

BlockClosedReasonDto _$BlockClosedReasonDtoFromJson(
  Map<String, dynamic> json,
) => BlockClosedReasonDto(
  code: json['code'] as String,
  text: json['text'] as String,
);

Map<String, dynamic> _$BlockClosedReasonDtoToJson(
  BlockClosedReasonDto instance,
) => <String, dynamic>{'code': instance.code, 'text': instance.text};

BlockChecklistDto _$BlockChecklistDtoFromJson(Map<String, dynamic> json) =>
    BlockChecklistDto(
      id: json['id'] as String,
      items: (json['items'] as List<dynamic>).map((e) => e as String).toList(),
    );

Map<String, dynamic> _$BlockChecklistDtoToJson(BlockChecklistDto instance) =>
    <String, dynamic>{'id': instance.id, 'items': instance.items};
