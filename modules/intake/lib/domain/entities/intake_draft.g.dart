// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'intake_draft.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

IntakeDraft _$IntakeDraftFromJson(Map<String, dynamic> json) => IntakeDraft(
  step:
      $enumDecodeNullable(
        _$IntakeStepEnumMap,
        json['step'],
        unknownValue: IntakeStep.status,
      ) ??
      IntakeStep.status,
  completedSteps:
      (json['completed_steps'] as List<dynamic>?)
          ?.map((e) => $enumDecode(_$IntakeStepEnumMap, e))
          .toSet() ??
      const {},
  parties: json['parties'] == null
      ? const PartiesDraft()
      : PartiesDraft.fromJson(json['parties'] as Map<String, dynamic>),
  children:
      (json['children'] as List<dynamic>?)
          ?.map((e) => ChildDraft.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const [],
  writ: json['writ'] == null
      ? const WritDraft()
      : WritDraft.fromJson(json['writ'] as Map<String, dynamic>),
  enforcement: json['enforcement'] == null
      ? const EnforcementDraft()
      : EnforcementDraft.fromJson(json['enforcement'] as Map<String, dynamic>),
  debtor: json['debtor'] == null
      ? const DebtorDraft()
      : DebtorDraft.fromJson(json['debtor'] as Map<String, dynamic>),
  submissions:
      (json['submissions'] as List<dynamic>?)
          ?.map((e) => Submission.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const [],
);

Map<String, dynamic> _$IntakeDraftToJson(IntakeDraft instance) =>
    <String, dynamic>{
      'step': _$IntakeStepEnumMap[instance.step]!,
      'completed_steps': instance.completedSteps
          .map((e) => _$IntakeStepEnumMap[e]!)
          .toList(),
      'parties': instance.parties.toJson(),
      'children': instance.children.map((e) => e.toJson()).toList(),
      'writ': instance.writ.toJson(),
      'enforcement': instance.enforcement.toJson(),
      'debtor': instance.debtor.toJson(),
      'submissions': instance.submissions.map((e) => e.toJson()).toList(),
    };

const _$IntakeStepEnumMap = {
  IntakeStep.status: 'status',
  IntakeStep.parties: 'parties',
  IntakeStep.children: 'children',
  IntakeStep.writ: 'writ',
  IntakeStep.enforcement: 'enforcement',
  IntakeStep.debtor: 'debtor',
  IntakeStep.submissions: 'submissions',
};
