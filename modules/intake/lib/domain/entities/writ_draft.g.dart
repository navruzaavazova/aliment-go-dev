// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'writ_draft.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

WritDraft _$WritDraftFromJson(Map<String, dynamic> json) => WritDraft(
  type: $enumDecodeNullable(
    _$WritTypeEnumMap,
    json['type'],
    unknownValue: WritType.unknown,
  ),
  issuedBy: json['issued_by'] as String?,
  issuedAt: const DateOnlyNullableJson().fromJson(json['issued_at'] as String?),
  number: json['number'] as String?,
  alimonyKind: $enumDecodeNullable(
    _$AlimonyKindEnumMap,
    json['alimony_kind'],
    unknownValue: AlimonyKind.unknown,
  ),
  share: json['share'] as String?,
  fixedAmount: (json['fixed_amount'] as num?)?.toInt(),
  fixedSince: const DateOnlyNullableJson().fromJson(
    json['fixed_since'] as String?,
  ),
);

Map<String, dynamic> _$WritDraftToJson(WritDraft instance) => <String, dynamic>{
  'type': _$WritTypeEnumMap[instance.type],
  'issued_by': instance.issuedBy,
  'issued_at': const DateOnlyNullableJson().toJson(instance.issuedAt),
  'number': instance.number,
  'alimony_kind': _$AlimonyKindEnumMap[instance.alimonyKind],
  'share': instance.share,
  'fixed_amount': instance.fixedAmount,
  'fixed_since': const DateOnlyNullableJson().toJson(instance.fixedSince),
};

const _$WritTypeEnumMap = {
  WritType.courtDecision: 'court_decision',
  WritType.courtOrder: 'court_order',
  WritType.unknown: 'unknown',
};

const _$AlimonyKindEnumMap = {
  AlimonyKind.share: 'share',
  AlimonyKind.fixed: 'fixed',
  AlimonyKind.mixed: 'mixed',
  AlimonyKind.unknown: 'unknown',
};
