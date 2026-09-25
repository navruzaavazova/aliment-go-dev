// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'answer_choice.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

AnswerChoice _$AnswerChoiceFromJson(Map<String, dynamic> json) => AnswerChoice(
  values: (json['values'] as List<dynamic>).map((e) => e as String).toSet(),
  isUnknown: json['isUnknown'] as bool,
);

Map<String, dynamic> _$AnswerChoiceToJson(AnswerChoice instance) =>
    <String, dynamic>{
      'values': instance.values.toList(),
      'isUnknown': instance.isUnknown,
    };
