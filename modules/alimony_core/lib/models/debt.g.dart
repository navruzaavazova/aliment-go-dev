// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'debt.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Debt _$DebtFromJson(Map<String, dynamic> json) => Debt(
  amount: json['amount'] as num?,
  approximate: json['approximate'] as bool?,
  hasCalcOrder: $enumDecodeNullable(
    _$YesNoUnknownEnumMap,
    json['has_calc_order'],
    unknownValue: YesNoUnknown.unknown,
  ),
);

Map<String, dynamic> _$DebtToJson(Debt instance) => <String, dynamic>{
  'amount': instance.amount,
  'approximate': instance.approximate,
  'has_calc_order': _$YesNoUnknownEnumMap[instance.hasCalcOrder],
};

const _$YesNoUnknownEnumMap = {
  YesNoUnknown.yes: 'yes',
  YesNoUnknown.no: 'no',
  YesNoUnknown.unknown: 'unknown',
};
