// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'debt.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Debt _$DebtFromJson(Map<String, dynamic> json) => Debt(
  amount: json['amount'] as num?,
  approximate: json['approximate'] as bool?,
  period: json['period'] == null
      ? null
      : Period.fromJson(json['period'] as Map<String, dynamic>),
  hasCalcOrder: $enumDecodeNullable(
    _$YesNoUnknownEnumMap,
    json['has_calc_order'],
    unknownValue: YesNoUnknown.unknown,
  ),
  calcDate: const DateOnlyNullableJson().fromJson(json['calc_date'] as String?),
  calcRequested: $enumDecodeNullable(
    _$YesNoUnknownEnumMap,
    json['calc_requested'],
    unknownValue: YesNoUnknown.unknown,
  ),
);

Map<String, dynamic> _$DebtToJson(Debt instance) => <String, dynamic>{
  'amount': instance.amount,
  'approximate': instance.approximate,
  'period': instance.period?.toJson(),
  'has_calc_order': _$YesNoUnknownEnumMap[instance.hasCalcOrder],
  'calc_date': const DateOnlyNullableJson().toJson(instance.calcDate),
  'calc_requested': _$YesNoUnknownEnumMap[instance.calcRequested],
};

const _$YesNoUnknownEnumMap = {
  YesNoUnknown.yes: 'yes',
  YesNoUnknown.no: 'no',
  YesNoUnknown.unknown: 'unknown',
};
