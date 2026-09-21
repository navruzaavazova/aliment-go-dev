// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'child.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Child _$ChildFromJson(Map<String, dynamic> json) => Child(
  fullName: json['full_name'] as String,
  birthDate: const DateOnlyJson().fromJson(json['birth_date'] as String),
);

Map<String, dynamic> _$ChildToJson(Child instance) => <String, dynamic>{
  'full_name': instance.fullName,
  'birth_date': const DateOnlyJson().toJson(instance.birthDate),
};
