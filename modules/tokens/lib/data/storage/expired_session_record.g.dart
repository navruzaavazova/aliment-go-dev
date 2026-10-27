// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'expired_session_record.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

ExpiredSessionRecord _$ExpiredSessionRecordFromJson(
  Map<String, dynamic> json,
) => ExpiredSessionRecord(
  expiredAt: DateTime.parse(json['expired_at'] as String),
  email: json['email'] as String?,
);

Map<String, dynamic> _$ExpiredSessionRecordToJson(
  ExpiredSessionRecord instance,
) => <String, dynamic>{
  'email': instance.email,
  'expired_at': instance.expiredAt.toIso8601String(),
};
