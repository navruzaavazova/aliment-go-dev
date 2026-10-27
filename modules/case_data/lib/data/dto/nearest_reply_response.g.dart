// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'nearest_reply_response.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

NearestReplyResponse _$NearestReplyResponseFromJson(
  Map<String, dynamic> json,
) => NearestReplyResponse(
  submissionId: json['submission_id'] as String,
  dueAt: const DateOnlyJson().fromJson(json['due_at'] as String),
  deadlineKind: $enumDecode(
    _$TrackDeadlineKindEnumMap,
    json['deadline_kind'],
    unknownValue: TrackDeadlineKind.unknown,
  ),
  deadlineTotal: (json['deadline_total'] as num).toInt(),
  elapsed: (json['elapsed'] as num).toInt(),
);

Map<String, dynamic> _$NearestReplyResponseToJson(
  NearestReplyResponse instance,
) => <String, dynamic>{
  'submission_id': instance.submissionId,
  'due_at': const DateOnlyJson().toJson(instance.dueAt),
  'deadline_kind': _$TrackDeadlineKindEnumMap[instance.deadlineKind]!,
  'deadline_total': instance.deadlineTotal,
  'elapsed': instance.elapsed,
};

const _$TrackDeadlineKindEnumMap = {
  TrackDeadlineKind.workingDays: 'working_days',
  TrackDeadlineKind.calendarDays: 'calendar_days',
  TrackDeadlineKind.none: 'none',
  TrackDeadlineKind.unknown: 'unknown',
};
