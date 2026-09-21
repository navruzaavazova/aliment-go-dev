// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'parties_draft.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

PartiesDraft _$PartiesDraftFromJson(Map<String, dynamic> json) => PartiesDraft(
  creditorFullName: json['creditor_full_name'] as String?,
  creditorAddress: json['creditor_address'] as String?,
  creditorPhone: json['creditor_phone'] as String?,
  creditorEmail: json['creditor_email'] as String?,
  debtorFullName: json['debtor_full_name'] as String?,
  debtorBirthDate: json['debtor_birth_date'] == null
      ? const FieldEmpty()
      : const FieldValueDateJson().fromJson(
          json['debtor_birth_date'] as Map<String, dynamic>?,
        ),
  debtorAddressRegistration: json['debtor_address_registration'] as String?,
  debtorAddressActual: json['debtor_address_actual'] == null
      ? const FieldEmpty()
      : const FieldValueStringJson().fromJson(
          json['debtor_address_actual'] as Map<String, dynamic>?,
        ),
);

Map<String, dynamic> _$PartiesDraftToJson(PartiesDraft instance) =>
    <String, dynamic>{
      'creditor_full_name': instance.creditorFullName,
      'creditor_address': instance.creditorAddress,
      'creditor_phone': instance.creditorPhone,
      'creditor_email': instance.creditorEmail,
      'debtor_full_name': instance.debtorFullName,
      'debtor_birth_date': const FieldValueDateJson().toJson(
        instance.debtorBirthDate,
      ),
      'debtor_address_registration': instance.debtorAddressRegistration,
      'debtor_address_actual': const FieldValueStringJson().toJson(
        instance.debtorAddressActual,
      ),
    };
