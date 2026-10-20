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
      templateId: json['template_id'] as String?,
      inPlan: json['in_plan'] as bool?,
      dueAt: const DateOnlyNullableJson().fromJson(json['due_at'] as String?),
      documents: (json['documents'] as num?)?.toInt(),
    );

const _$NextActionKindEnumMap = {
  NextActionKind.responseOverdue: 'response_overdue',
  NextActionKind.appealRunning: 'appeal_running',
  NextActionKind.stop: 'stop',
  NextActionKind.missingData: 'missing_data',
  NextActionKind.readyToSubmit: 'ready_to_submit',
  NextActionKind.planStale: 'plan_stale',
  NextActionKind.unknown: 'unknown',
};
