// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'writ.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Writ _$WritFromJson(Map<String, dynamic> json) => Writ(
  type: $enumDecodeNullable(
    _$WritTypeEnumMap,
    json['type'],
    unknownValue: WritType.unknown,
  ),
  issuedBy: json['issued_by'] as String?,
  issuedAt: const DateOnlyNullableJson().fromJson(json['issued_at'] as String?),
  number: json['number'] as String?,
);

Map<String, dynamic> _$WritToJson(Writ instance) => <String, dynamic>{
  'type': _$WritTypeEnumMap[instance.type],
  'issued_by': instance.issuedBy,
  'issued_at': const DateOnlyNullableJson().toJson(instance.issuedAt),
  'number': instance.number,
};

const _$WritTypeEnumMap = {
  WritType.courtDecision: 'court_decision',
  WritType.courtOrder: 'court_order',
  WritType.unknown: 'unknown',
};
