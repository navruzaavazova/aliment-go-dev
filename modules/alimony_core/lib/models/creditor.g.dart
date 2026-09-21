// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'creditor.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Creditor _$CreditorFromJson(Map<String, dynamic> json) => Creditor(
  fullName: json['full_name'] as String?,
  address: json['address'] as String?,
  phone: json['phone'] as String?,
  email: json['email'] as String?,
);

Map<String, dynamic> _$CreditorToJson(Creditor instance) => <String, dynamic>{
  'full_name': instance.fullName,
  'address': instance.address,
  'phone': instance.phone,
  'email': instance.email,
};
