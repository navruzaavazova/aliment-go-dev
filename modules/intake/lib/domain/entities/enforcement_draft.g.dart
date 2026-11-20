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
  inFsspDatabase: $enumDecodeNullable(
    _$YesNoUnknownEnumMap,
    json['in_fssp_database'],
    unknownValue: YesNoUnknown.unknown,
  ),
  region: json['region'] as String?,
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
  debtPeriodFrom: const DateOnlyNullableJson().fromJson(
    json['debt_period_from'] as String?,
  ),
  debtPeriodTo: const DateOnlyNullableJson().fromJson(
    json['debt_period_to'] as String?,
  ),
  debtPeriodToToday: json['debt_period_to_today'] as bool? ?? false,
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
  writSent: json['writ_sent'] as bool?,
  writChannel: $enumDecodeNullable(
    _$SubmissionChannelEnumMap,
    json['writ_channel'],
    unknownValue: SubmissionChannel.unknown,
  ),
  writReceivedAt: const DateOnlyNullableJson().fromJson(
    json['writ_received_at'] as String?,
  ),
  closedReason: $enumDecodeNullable(
    _$ClosedReasonEnumMap,
    json['closed_reason'],
    unknownValue: ClosedReason.unknown,
  ),
  writLost: $enumDecodeNullable(
    _$WritLostEnumMap,
    json['writ_lost'],
    unknownValue: WritLost.unknown,
  ),
  closingOrderOnHand: $enumDecodeNullable(
    _$YesNoUnknownEnumMap,
    json['closing_order_on_hand'],
    unknownValue: YesNoUnknown.unknown,
  ),
  knownInfo: json['known_info'] as String?,
);

Map<String, dynamic> _$EnforcementDraftToJson(
  EnforcementDraft instance,
) => <String, dynamic>{
  'status': _$EnforcementStatusEnumMap[instance.status],
  'number': instance.number,
  'opened_at': const DateOnlyNullableJson().toJson(instance.openedAt),
  'closed_at': const DateOnlyNullableJson().toJson(instance.closedAt),
  'in_fssp_database': _$YesNoUnknownEnumMap[instance.inFsspDatabase],
  'region': instance.region,
  'osp_name': instance.ospName,
  'osp_address': instance.ospAddress,
  'bailiff_name': instance.bailiffName,
  'osp_head_name': const FieldValueStringJson().toJson(instance.ospHeadName),
  'debt_amount': instance.debtAmount,
  'debt_approximate': instance.debtApproximate,
  'debt_period_from': const DateOnlyNullableJson().toJson(
    instance.debtPeriodFrom,
  ),
  'debt_period_to': const DateOnlyNullableJson().toJson(instance.debtPeriodTo),
  'debt_period_to_today': instance.debtPeriodToToday,
  'has_calc_order': _$YesNoUnknownEnumMap[instance.hasCalcOrder],
  'calc_date': const DateOnlyNullableJson().toJson(instance.calcDate),
  'calc_requested': _$YesNoUnknownEnumMap[instance.calcRequested],
  'writ_sent': instance.writSent,
  'writ_channel': _$SubmissionChannelEnumMap[instance.writChannel],
  'writ_received_at': const DateOnlyNullableJson().toJson(
    instance.writReceivedAt,
  ),
  'closed_reason': _$ClosedReasonEnumMap[instance.closedReason],
  'writ_lost': _$WritLostEnumMap[instance.writLost],
  'closing_order_on_hand': _$YesNoUnknownEnumMap[instance.closingOrderOnHand],
  'known_info': instance.knownInfo,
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

const _$SubmissionChannelEnumMap = {
  SubmissionChannel.inPerson: 'in_person',
  SubmissionChannel.post: 'post',
  SubmissionChannel.unknown: 'unknown',
};

const _$ClosedReasonEnumMap = {
  ClosedReason.actualExecution: 'actual_execution',
  ClosedReason.sentToEmployer: 'sent_to_employer',
  ClosedReason.impossible: 'impossible',
  ClosedReason.unknown: 'unknown',
};

const _$WritLostEnumMap = {
  WritLost.bailiffs: 'bailiffs',
  WritLost.creditor: 'creditor',
  WritLost.no: 'no',
  WritLost.unknown: 'unknown',
};
