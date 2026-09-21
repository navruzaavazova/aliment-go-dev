// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'intake_draft.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

IntakeDraft _$IntakeDraftFromJson(Map<String, dynamic> json) => IntakeDraft(
  caseId: json['case_id'] as String?,
  step:
      $enumDecodeNullable(
        _$IntakeStepEnumMap,
        json['step'],
        unknownValue: IntakeStep.parties,
      ) ??
      IntakeStep.parties,
  hasPendingChanges: json['has_pending_changes'] as bool? ?? false,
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
);

Map<String, dynamic> _$IntakeDraftToJson(IntakeDraft instance) =>
    <String, dynamic>{
      'case_id': instance.caseId,
      'step': _$IntakeStepEnumMap[instance.step]!,
      'has_pending_changes': instance.hasPendingChanges,
      'parties': instance.parties.toJson(),
      'children': instance.children.map((e) => e.toJson()).toList(),
      'writ': instance.writ.toJson(),
      'enforcement': instance.enforcement.toJson(),
    };

const _$IntakeStepEnumMap = {
  IntakeStep.parties: 'parties',
  IntakeStep.children: 'children',
  IntakeStep.writ: 'writ',
  IntakeStep.enforcement: 'enforcement',
  IntakeStep.submissions: 'submissions',
};
