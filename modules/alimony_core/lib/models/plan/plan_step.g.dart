// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'plan_step.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

PlanStep _$PlanStepFromJson(Map<String, dynamic> json) => PlanStep(
  n: (json['n'] as num).toInt(),
  kind: $enumDecode(
    _$StepKindEnumMap,
    json['kind'],
    unknownValue: StepKind.unknown,
  ),
  phase: $enumDecode(
    _$PlanPhaseEnumMap,
    json['phase'],
    unknownValue: PlanPhase.unknown,
  ),
  title: json['title'] as String,
  body: json['body'] as String,
  documents:
      (json['documents'] as List<dynamic>?)?.map((e) => e as String).toList() ??
      const [],
  condition: json['condition'] == null
      ? null
      : StepCondition.fromJson(json['condition'] as Map<String, dynamic>),
  deadline: json['deadline'] == null
      ? null
      : Deadline.fromJson(json['deadline'] as Map<String, dynamic>),
);

Map<String, dynamic> _$PlanStepToJson(PlanStep instance) => <String, dynamic>{
  'n': instance.n,
  'kind': _$StepKindEnumMap[instance.kind]!,
  'phase': _$PlanPhaseEnumMap[instance.phase]!,
  'title': instance.title,
  'body': instance.body,
  'documents': instance.documents,
  'condition': instance.condition?.toJson(),
  'deadline': instance.deadline?.toJson(),
};

const _$StepKindEnumMap = {
  StepKind.action: 'action',
  StepKind.document: 'document',
  StepKind.wait: 'wait',
  StepKind.check: 'check',
  StepKind.unknown: 'unknown',
};

const _$PlanPhaseEnumMap = {
  PlanPhase.now: 'now',
  PlanPhase.later: 'later',
  PlanPhase.conditional: 'if',
  PlanPhase.unknown: 'unknown',
};
