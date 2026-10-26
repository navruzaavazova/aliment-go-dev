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

const _$TrackDeadlineKindEnumMap = {
  TrackDeadlineKind.workingDays: 'working_days',
  TrackDeadlineKind.calendarDays: 'calendar_days',
  TrackDeadlineKind.none: 'none',
  TrackDeadlineKind.unknown: 'unknown',
};
