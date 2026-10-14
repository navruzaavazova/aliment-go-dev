// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'submission.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Submission _$SubmissionFromJson(Map<String, dynamic> json) => Submission(
  templateId: json['template_id'] as String,
  submittedAt: const DateOnlyJson().fromJson(json['submitted_at'] as String),
  channel: $enumDecode(
    _$SubmissionChannelEnumMap,
    json['channel'],
    unknownValue: SubmissionChannel.unknown,
  ),
  id: json['id'] as String?,
  deliveredAt: const DateOnlyNullableJson().fromJson(
    json['delivered_at'] as String?,
  ),
  response:
      $enumDecodeNullable(
        _$SubmissionResponseEnumMap,
        json['response'],
        unknownValue: SubmissionResponse.unknown,
      ) ??
      SubmissionResponse.none,
  responseAt: const DateOnlyNullableJson().fromJson(
    json['response_at'] as String?,
  ),
  refusalKind: $enumDecodeNullable(
    _$RefusalKindEnumMap,
    json['refusal_kind'],
    unknownValue: RefusalKind.unknown,
  ),
  trackingNumber: json['tracking_number'] as String?,
  responseDocKind: $enumDecodeNullable(
    _$ResponseDocKindEnumMap,
    json['response_doc_kind'],
    unknownValue: ResponseDocKind.unknown,
  ),
  responseNumber: json['response_number'] as String?,
  responseEssence: $enumDecodeNullable(
    _$ResponseEssenceEnumMap,
    json['response_essence'],
    unknownValue: ResponseEssence.unknown,
  ),
  responseEssenceText: json['response_essence_text'] as String?,
);

Map<String, dynamic> _$SubmissionToJson(Submission instance) =>
    <String, dynamic>{
      'id': ?instance.id,
      'template_id': instance.templateId,
      'submitted_at': const DateOnlyJson().toJson(instance.submittedAt),
      'channel': _$SubmissionChannelEnumMap[instance.channel]!,
      'delivered_at': const DateOnlyNullableJson().toJson(instance.deliveredAt),
      'response': _$SubmissionResponseEnumMap[instance.response]!,
      'response_at': const DateOnlyNullableJson().toJson(instance.responseAt),
      'refusal_kind': _$RefusalKindEnumMap[instance.refusalKind],
      'tracking_number': instance.trackingNumber,
      'response_doc_kind': _$ResponseDocKindEnumMap[instance.responseDocKind],
      'response_number': instance.responseNumber,
      'response_essence': _$ResponseEssenceEnumMap[instance.responseEssence],
      'response_essence_text': instance.responseEssenceText,
    };

const _$SubmissionChannelEnumMap = {
  SubmissionChannel.inPerson: 'in_person',
  SubmissionChannel.post: 'post',
  SubmissionChannel.unknown: 'unknown',
};

const _$SubmissionResponseEnumMap = {
  SubmissionResponse.none: 'none',
  SubmissionResponse.reply: 'reply',
  SubmissionResponse.refusal: 'refusal',
  SubmissionResponse.formalReply: 'formal_reply',
  SubmissionResponse.fulfilled: 'fulfilled',
  SubmissionResponse.unknown: 'unknown',
};

const _$RefusalKindEnumMap = {
  RefusalKind.unmotivated: 'unmotivated',
  RefusalKind.motivated: 'motivated',
  RefusalKind.unknown: 'unknown',
};

const _$ResponseDocKindEnumMap = {
  ResponseDocKind.ruling: 'ruling',
  ResponseDocKind.certificate: 'certificate',
  ResponseDocKind.notice: 'notice',
  ResponseDocKind.other: 'other',
  ResponseDocKind.unknown: 'unknown',
};

const _$ResponseEssenceEnumMap = {
  ResponseEssence.refuseDebtCalc: 'refuse_debt_calc',
  ResponseEssence.refuseAccountArrest: 'refuse_account_arrest',
  ResponseEssence.refuseSpecialRightLimit: 'refuse_special_right_limit',
  ResponseEssence.refuseAccountingCheck: 'refuse_accounting_check',
  ResponseEssence.refuseAddressVisit: 'refuse_address_visit',
  ResponseEssence.refuseSearch: 'refuse_search',
  ResponseEssence.refuseAdminLiability: 'refuse_admin_liability',
  ResponseEssence.other: 'other',
  ResponseEssence.unknown: 'unknown',
};
