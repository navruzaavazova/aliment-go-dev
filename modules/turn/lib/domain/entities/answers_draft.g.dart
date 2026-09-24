// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'answers_draft.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

AnswersDraft _$AnswersDraftFromJson(Map<String, dynamic> json) => AnswersDraft(
  turnId: json['turn_id'] as String,
  choices:
      (json['choices'] as Map<String, dynamic>?)?.map(
        (k, e) => MapEntry(k, AnswerChoice.fromJson(e as Map<String, dynamic>)),
      ) ??
      const {},
  idempotencyKey: json['idempotency_key'] as String?,
  sentChoices: (json['sent_choices'] as Map<String, dynamic>?)?.map(
    (k, e) => MapEntry(k, AnswerChoice.fromJson(e as Map<String, dynamic>)),
  ),
);

Map<String, dynamic> _$AnswersDraftToJson(
  AnswersDraft instance,
) => <String, dynamic>{
  'turn_id': instance.turnId,
  'choices': instance.choices.map((k, e) => MapEntry(k, e.toJson())),
  'idempotency_key': instance.idempotencyKey,
  'sent_choices': instance.sentChoices?.map((k, e) => MapEntry(k, e.toJson())),
};
