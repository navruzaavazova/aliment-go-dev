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
