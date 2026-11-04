// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'step_alternative.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

StepAlternative _$StepAlternativeFromJson(Map<String, dynamic> json) =>
    StepAlternative(
      title: json['title'] as String,
      body: json['body'] as String,
      documents:
          (json['documents'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList() ??
          const [],
    );

Map<String, dynamic> _$StepAlternativeToJson(StepAlternative instance) =>
    <String, dynamic>{
      'title': instance.title,
      'body': instance.body,
      'documents': instance.documents,
    };
