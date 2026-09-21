// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'enforcement_draft.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

EnforcementDraft _$EnforcementDraftFromJson(
  Map<String, dynamic> json,
) => EnforcementDraft(
  status: $enumDecodeNullable(
    _$EnforcementStatusEnumMap,
    json['status'],
    unknownValue: EnforcementStatus.unknown,
  ),
  number: json['number'] as String?,
  openedAt: const DateOnlyNullableJson().fromJson(json['opened_at'] as String?),
  closedAt: const DateOnlyNullableJson().fromJson(json['closed_at'] as String?),
  ospName: json['osp_name'] as String?,
  ospAddress: json['osp_address'] as String?,
  bailiffName: json['bailiff_name'] as String?,
  ospHeadName: json['osp_head_name'] == null
      ? const FieldEmpty()
      : const FieldValueStringJson().fromJson(
          json['osp_head_name'] as Map<String, dynamic>?,
        ),
  debtAmount: (json['debt_amount'] as num?)?.toInt(),
  debtApproximate: json['debt_approximate'] as bool?,
  hasCalcOrder: $enumDecodeNullable(
    _$YesNoUnknownEnumMap,
    json['has_calc_order'],
    unknownValue: YesNoUnknown.unknown,
  ),
);

Map<String, dynamic> _$EnforcementDraftToJson(
  EnforcementDraft instance,
) => <String, dynamic>{
  'status': _$EnforcementStatusEnumMap[instance.status],
  'number': instance.number,
  'opened_at': const DateOnlyNullableJson().toJson(instance.openedAt),
  'closed_at': const DateOnlyNullableJson().toJson(instance.closedAt),
  'osp_name': instance.ospName,
  'osp_address': instance.ospAddress,
  'bailiff_name': instance.bailiffName,
  'osp_head_name': const FieldValueStringJson().toJson(instance.ospHeadName),
  'debt_amount': instance.debtAmount,
  'debt_approximate': instance.debtApproximate,
  'has_calc_order': _$YesNoUnknownEnumMap[instance.hasCalcOrder],
};

const _$EnforcementStatusEnumMap = {
  EnforcementStatus.notOpened: 'not_opened',
  EnforcementStatus.active: 'active',
  EnforcementStatus.closed: 'closed',
  EnforcementStatus.unknown: 'unknown',
};

const _$YesNoUnknownEnumMap = {
  YesNoUnknown.yes: 'yes',
  YesNoUnknown.no: 'no',
  YesNoUnknown.unknown: 'unknown',
};
