// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'deadline.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Deadline _$DeadlineFromJson(Map<String, dynamic> json) => Deadline(
  kind: $enumDecode(
    _$DeadlineKindEnumMap,
    json['kind'],
    unknownValue: DeadlineKind.unknown,
  ),
  value: (json['value'] as num).toInt(),
  from: $enumDecode(
    _$DeadlineFromEnumMap,
    json['from'],
    unknownValue: DeadlineFrom.unknown,
  ),
  submissionTemplateId: json['submission_template_id'] as String?,
);

Map<String, dynamic> _$DeadlineToJson(Deadline instance) => <String, dynamic>{
  'kind': _$DeadlineKindEnumMap[instance.kind]!,
  'value': instance.value,
  'from': _$DeadlineFromEnumMap[instance.from]!,
  'submission_template_id': instance.submissionTemplateId,
};

const _$DeadlineKindEnumMap = {
  DeadlineKind.workingDays: 'working_days',
  DeadlineKind.calendarDays: 'calendar_days',
  DeadlineKind.months: 'months',
  DeadlineKind.unknown: 'unknown',
};

const _$DeadlineFromEnumMap = {
  DeadlineFrom.delivery: 'delivery',
  DeadlineFrom.refusal: 'refusal',
  DeadlineFrom.writReceived: 'writ_received',
  DeadlineFrom.lastReply: 'last_reply',
  DeadlineFrom.arrestImposed: 'arrest_imposed',
  DeadlineFrom.appraisalDone: 'appraisal_done',
  DeadlineFrom.rulingReceived: 'ruling_received',
  DeadlineFrom.unknown: 'unknown',
};
