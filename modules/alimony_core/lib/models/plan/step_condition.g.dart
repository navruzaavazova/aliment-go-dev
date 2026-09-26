// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'step_condition.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

StepCondition _$StepConditionFromJson(Map<String, dynamic> json) =>
    StepCondition(
      text: json['text'] as String,
      dependsOnStep: (json['depends_on_step'] as num?)?.toInt(),
    );

Map<String, dynamic> _$StepConditionToJson(StepCondition instance) =>
    <String, dynamic>{
      'text': instance.text,
      'depends_on_step': instance.dependsOnStep,
    };
