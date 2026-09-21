// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'debtor.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Debtor _$DebtorFromJson(Map<String, dynamic> json) => Debtor(
  fullName: json['full_name'] as String?,
  birthDate: const DateOnlyNullableJson().fromJson(
    json['birth_date'] as String?,
  ),
  addressRegistration: json['address_registration'] as String?,
  addressActual: json['address_actual'] as String?,
);

Map<String, dynamic> _$DebtorToJson(Debtor instance) => <String, dynamic>{
  'full_name': instance.fullName,
  'birth_date': const DateOnlyNullableJson().toJson(instance.birthDate),
  'address_registration': instance.addressRegistration,
  'address_actual': instance.addressActual,
};
