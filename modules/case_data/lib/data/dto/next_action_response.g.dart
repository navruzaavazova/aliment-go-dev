// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'next_action_response.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

NextActionResponse _$NextActionResponseFromJson(Map<String, dynamic> json) =>
    NextActionResponse(
      kind: $enumDecode(
        _$NextActionKindEnumMap,
        json['kind'],
        unknownValue: NextActionKind.unknown,
      ),
      turnId: json['turn_id'] as String?,
      submissionId: json['submission_id'] as String?,
      exitReason: $enumDecodeNullable(
        _$ExitReasonEnumMap,
        json['exit_reason'],
        unknownValue: ExitReason.unknown,
      ),
      responseAt: const DateOnlyNullableJson().fromJson(
        json['response_at'] as String?,
      ),
      templateId: json['template_id'] as String?,
      inPlan: json['in_plan'] as bool?,
      dueAt: const DateOnlyNullableJson().fromJson(json['due_at'] as String?),
      deadlineKind: $enumDecodeNullable(
        _$TrackDeadlineKindEnumMap,
        json['deadline_kind'],
        unknownValue: TrackDeadlineKind.unknown,
      ),
      deadlineTotal: (json['deadline_total'] as num?)?.toInt(),
      elapsed: (json['elapsed'] as num?)?.toInt(),
      documents: (json['documents'] as num?)?.toInt(),
    );

Map<String, dynamic> _$NextActionResponseToJson(NextActionResponse instance) =>
    <String, dynamic>{
      'kind': _$NextActionKindEnumMap[instance.kind]!,
      'turn_id': instance.turnId,
      'submission_id': instance.submissionId,
      'exit_reason': _$ExitReasonEnumMap[instance.exitReason],
      'response_at': const DateOnlyNullableJson().toJson(instance.responseAt),
      'template_id': instance.templateId,
      'in_plan': instance.inPlan,
      'due_at': const DateOnlyNullableJson().toJson(instance.dueAt),
      'deadline_kind': _$TrackDeadlineKindEnumMap[instance.deadlineKind],
      'deadline_total': instance.deadlineTotal,
      'elapsed': instance.elapsed,
      'documents': instance.documents,
    };

const _$NextActionKindEnumMap = {
  NextActionKind.responseOverdue: 'response_overdue',
  NextActionKind.appealRunning: 'appeal_running',
  NextActionKind.stop: 'stop',
  NextActionKind.missingData: 'missing_data',
  NextActionKind.readyToSubmit: 'ready_to_submit',
  NextActionKind.planStale: 'plan_stale',
  NextActionKind.unknown: 'unknown',
};

const _$ExitReasonEnumMap = {
  ExitReason.refusal: 'refusal',
  ExitReason.ruling: 'ruling',
  ExitReason.formalReply: 'formal_reply',
  ExitReason.certificate: 'certificate',
  ExitReason.notice: 'notice',
  ExitReason.unknown: 'unknown',
};

const _$TrackDeadlineKindEnumMap = {
  TrackDeadlineKind.workingDays: 'working_days',
  TrackDeadlineKind.calendarDays: 'calendar_days',
  TrackDeadlineKind.none: 'none',
  TrackDeadlineKind.unknown: 'unknown',
};
