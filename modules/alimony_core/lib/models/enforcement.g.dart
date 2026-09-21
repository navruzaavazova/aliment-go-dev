// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'enforcement.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Enforcement _$EnforcementFromJson(Map<String, dynamic> json) => Enforcement(
  status: $enumDecodeNullable(
    _$EnforcementStatusEnumMap,
    json['status'],
    unknownValue: EnforcementStatus.unknown,
  ),
  number: json['number'] as String?,
  openedAt: const DateOnlyNullableJson().fromJson(json['opened_at'] as String?),
  closedAt: const DateOnlyNullableJson().fromJson(json['closed_at'] as String?),
  osp: json['osp'] == null
      ? null
      : Osp.fromJson(json['osp'] as Map<String, dynamic>),
  bailiffName: json['bailiff_name'] as String?,
  ospHeadName: json['osp_head_name'] as String?,
);

Map<String, dynamic> _$EnforcementToJson(Enforcement instance) =>
    <String, dynamic>{
      'status': _$EnforcementStatusEnumMap[instance.status],
      'number': instance.number,
      'opened_at': const DateOnlyNullableJson().toJson(instance.openedAt),
      'closed_at': const DateOnlyNullableJson().toJson(instance.closedAt),
      'osp': instance.osp?.toJson(),
      'bailiff_name': instance.bailiffName,
      'osp_head_name': instance.ospHeadName,
    };

const _$EnforcementStatusEnumMap = {
  EnforcementStatus.notOpened: 'not_opened',
  EnforcementStatus.active: 'active',
  EnforcementStatus.closed: 'closed',
  EnforcementStatus.unknown: 'unknown',
};
