// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'answer_choice.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

AnswerChoice _$AnswerChoiceFromJson(Map<String, dynamic> json) => AnswerChoice(
  values: (json['values'] as List<dynamic>).map((e) => e as String).toSet(),
  isUnknown: json['isUnknown'] as bool,
  period: json['period'] == null
      ? null
      : AnswerPeriodDraft.fromJson(json['period'] as Map<String, dynamic>),
  date: json['date'] as String?,
);

Map<String, dynamic> _$AnswerChoiceToJson(AnswerChoice instance) =>
    <String, dynamic>{
      'values': instance.values.toList(),
      'isUnknown': instance.isUnknown,
      'period': instance.period?.toJson(),
      'date': instance.date,
    };

AnswerPeriodDraft _$AnswerPeriodDraftFromJson(Map<String, dynamic> json) =>
    AnswerPeriodDraft(
      from: json['from'] as String? ?? '',
      to: json['to'] as String? ?? '',
      toToday: json['toToday'] as bool? ?? false,
    );

Map<String, dynamic> _$AnswerPeriodDraftToJson(AnswerPeriodDraft instance) =>
    <String, dynamic>{
      'from': instance.from,
      'to': instance.to,
      'toToday': instance.toToday,
    };
