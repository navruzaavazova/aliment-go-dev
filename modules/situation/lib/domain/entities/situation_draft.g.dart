// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'situation_draft.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

SituationDraft _$SituationDraftFromJson(Map<String, dynamic> json) =>
    SituationDraft(
      text: json['text'] as String? ?? '',
      hints:
          (json['hints'] as List<dynamic>?)
              ?.map((e) => $enumDecode(_$SituationHintEnumMap, e))
              .toSet() ??
          const {},
      idempotencyKey: json['idempotency_key'] as String?,
      sentMessage: json['sent_message'] as String?,
    );

Map<String, dynamic> _$SituationDraftToJson(SituationDraft instance) =>
    <String, dynamic>{
      'text': instance.text,
      'hints': instance.hints.map((e) => _$SituationHintEnumMap[e]!).toList(),
      'idempotency_key': instance.idempotencyKey,
      'sent_message': instance.sentMessage,
    };

const _$SituationHintEnumMap = {
  SituationHint.bailiffInactive: 'bailiffInactive',
  SituationHint.hidesIncome: 'hidesIncome',
  SituationHint.debtorHiding: 'debtorHiding',
  SituationHint.notInitiated: 'notInitiated',
  SituationHint.proceedingsClosed: 'proceedingsClosed',
};
