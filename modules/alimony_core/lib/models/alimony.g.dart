// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'alimony.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Alimony _$AlimonyFromJson(Map<String, dynamic> json) => Alimony(
  kind: $enumDecodeNullable(
    _$AlimonyKindEnumMap,
    json['kind'],
    unknownValue: AlimonyKind.unknown,
  ),
  share: json['share'] as String?,
  fixedAmount: json['fixed_amount'] as num?,
  fixedSince: const DateOnlyNullableJson().fromJson(
    json['fixed_since'] as String?,
  ),
);

Map<String, dynamic> _$AlimonyToJson(Alimony instance) => <String, dynamic>{
  'kind': _$AlimonyKindEnumMap[instance.kind],
  'share': instance.share,
  'fixed_amount': instance.fixedAmount,
  'fixed_since': const DateOnlyNullableJson().toJson(instance.fixedSince),
};

const _$AlimonyKindEnumMap = {
  AlimonyKind.share: 'share',
  AlimonyKind.fixed: 'fixed',
  AlimonyKind.mixed: 'mixed',
  AlimonyKind.unknown: 'unknown',
};
