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
  overdueDocuments:
      (json['overdue_documents'] as List<dynamic>?)
          ?.map((e) => e as String)
          .toList() ??
      const [],
  condition: json['condition'] == null
      ? null
      : StepCondition.fromJson(json['condition'] as Map<String, dynamic>),
  deadline: json['deadline'] == null
      ? null
      : Deadline.fromJson(json['deadline'] as Map<String, dynamic>),
  howtoId: json['howto_id'] as String?,
  blockId: json['block_id'] as String?,
  warnings:
      (json['warnings'] as List<dynamic>?)
          ?.map((e) => PlanWarning.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const [],
  checklistId: json['checklist_id'] as String?,
  links:
      (json['links'] as List<dynamic>?)
          ?.map(
            (e) => $enumDecode(
              _$StepLinkEnumMap,
              e,
              unknownValue: StepLink.unknown,
            ),
          )
          .toList() ??
      const [],
  goToBlock: json['go_to_block'] as String?,
  alternatives:
      (json['alternatives'] as List<dynamic>?)
          ?.map((e) => StepAlternative.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const [],
  switchStatus: $enumDecodeNullable(
    _$EnforcementStatusEnumMap,
    json['switch_status'],
    unknownValue: EnforcementStatus.unknown,
  ),
  ask:
      (json['ask'] as List<dynamic>?)?.map((e) => e as String).toList() ??
      const [],
  notBefore: json['not_before'] == null
      ? null
      : Deadline.fromJson(json['not_before'] as Map<String, dynamic>),
);

Map<String, dynamic> _$PlanStepToJson(PlanStep instance) => <String, dynamic>{
  'n': instance.n,
  'kind': _$StepKindEnumMap[instance.kind]!,
  'phase': _$PlanPhaseEnumMap[instance.phase]!,
  'title': instance.title,
  'body': instance.body,
  'documents': instance.documents,
  'overdue_documents': instance.overdueDocuments,
  'condition': instance.condition?.toJson(),
  'deadline': instance.deadline?.toJson(),
  'howto_id': instance.howtoId,
  'block_id': instance.blockId,
  'warnings': instance.warnings.map((e) => e.toJson()).toList(),
  'checklist_id': instance.checklistId,
  'links': instance.links.map((e) => _$StepLinkEnumMap[e]!).toList(),
  'go_to_block': instance.goToBlock,
  'alternatives': instance.alternatives.map((e) => e.toJson()).toList(),
  'switch_status': _$EnforcementStatusEnumMap[instance.switchStatus],
  'ask': instance.ask,
  'not_before': instance.notBefore?.toJson(),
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

const _$StepLinkEnumMap = {
  StepLink.fsspOspSearch: 'fssp_osp_search',
  StepLink.fsspIpDatabase: 'fssp_ip_database',
  StepLink.rosimRegional: 'rosim_regional',
  StepLink.torgiGovLots: 'torgi_gov_lots',
  StepLink.alimonyIndexationCalc: 'alimony_indexation_calc',
  StepLink.rosstatSalaries: 'rosstat_salaries',
  StepLink.penaltyCalc: 'penalty_calc',
  StepLink.fsspWantedSearch: 'fssp_wanted_search',
  StepLink.adminClaimGuide: 'admin_claim_guide',
  StepLink.unknown: 'unknown',
};

const _$EnforcementStatusEnumMap = {
  EnforcementStatus.notOpened: 'not_opened',
  EnforcementStatus.active: 'active',
  EnforcementStatus.closed: 'closed',
  EnforcementStatus.unknown: 'unknown',
};
