// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'child_draft.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

ChildDraft _$ChildDraftFromJson(Map<String, dynamic> json) => ChildDraft(
  fullName: json['full_name'] as String?,
  birthDate: const DateOnlyNullableJson().fromJson(
    json['birth_date'] as String?,
  ),
);

Map<String, dynamic> _$ChildDraftToJson(ChildDraft instance) =>
    <String, dynamic>{
      'full_name': instance.fullName,
      'birth_date': const DateOnlyNullableJson().toJson(instance.birthDate),
    };
