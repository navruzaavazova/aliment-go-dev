// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'plan_document.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

PlanDocument _$PlanDocumentFromJson(Map<String, dynamic> json) => PlanDocument(
  templateId: json['template_id'] as String,
  required: json['required'] as bool,
  condition: json['condition'] as String?,
);

Map<String, dynamic> _$PlanDocumentToJson(PlanDocument instance) =>
    <String, dynamic>{
      'template_id': instance.templateId,
      'required': instance.required,
      'condition': instance.condition,
    };
