// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'submission_track_response.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

SubmissionTrackResponse _$SubmissionTrackResponseFromJson(
  Map<String, dynamic> json,
) => SubmissionTrackResponse(
  submissionId: json['submission_id'] as String,
  state: $enumDecode(
    _$SubmissionTrackStateEnumMap,
    json['state'],
    unknownValue: SubmissionTrackState.unknown,
  ),
  deadlineKind: $enumDecode(
    _$TrackDeadlineKindEnumMap,
    json['deadline_kind'],
    unknownValue: TrackDeadlineKind.unknown,
  ),
  exitInPlan: json['exit_in_plan'] as bool? ?? false,
  deadlineFrom: $enumDecodeNullable(
    _$TrackDeadlineFromEnumMap,
    json['deadline_from'],
    unknownValue: TrackDeadlineFrom.unknown,
  ),
  deadlineTotal: (json['deadline_total'] as num?)?.toInt(),
  elapsed: (json['elapsed'] as num?)?.toInt(),
  dueAt: const DateOnlyNullableJson().fromJson(json['due_at'] as String?),
  exitTemplateId: json['exit_template_id'] as String?,
);

const _$SubmissionTrackStateEnumMap = {
  SubmissionTrackState.waiting: 'waiting',
  SubmissionTrackState.check: 'check',
  SubmissionTrackState.overdue: 'overdue',
  SubmissionTrackState.inTransit: 'in_transit',
  SubmissionTrackState.appeal: 'appeal',
  SubmissionTrackState.closed: 'closed',
  SubmissionTrackState.reply: 'reply',
  SubmissionTrackState.fulfilled: 'fulfilled',
  SubmissionTrackState.sent: 'sent',
  SubmissionTrackState.unknown: 'unknown',
};

const _$TrackDeadlineKindEnumMap = {
  TrackDeadlineKind.workingDays: 'working_days',
  TrackDeadlineKind.calendarDays: 'calendar_days',
  TrackDeadlineKind.none: 'none',
  TrackDeadlineKind.unknown: 'unknown',
};

const _$TrackDeadlineFromEnumMap = {
  TrackDeadlineFrom.delivery: 'delivery',
  TrackDeadlineFrom.refusal: 'refusal',
  TrackDeadlineFrom.decision: 'decision',
  TrackDeadlineFrom.unknown: 'unknown',
};
