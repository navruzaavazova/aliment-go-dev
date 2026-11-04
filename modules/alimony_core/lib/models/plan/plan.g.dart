// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'plan.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Plan _$PlanFromJson(Map<String, dynamic> json) => Plan(
  id: json['id'] as String,
  caseId: json['case_id'] as String,
  turnId: json['turn_id'] as String,
  version: (json['version'] as num).toInt(),
  createdAt: DateTime.parse(json['created_at'] as String),
  algorithm: $enumDecode(
    _$PlanAlgorithmEnumMap,
    json['algorithm'],
    unknownValue: PlanAlgorithm.unknown,
  ),
  summary: json['summary'] as String,
  stale: json['stale'] as bool? ?? false,
  missingFields:
      (json['missing_fields'] as Map<String, dynamic>?)?.map(
        (k, e) =>
            MapEntry(k, (e as List<dynamic>).map((e) => e as String).toList()),
      ) ??
      const {},
  assumptions:
      (json['assumptions'] as List<dynamic>?)
          ?.map((e) => e as String)
          .toList() ??
      const [],
  warnings:
      (json['warnings'] as List<dynamic>?)
          ?.map((e) => PlanWarning.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const [],
  steps:
      (json['steps'] as List<dynamic>?)
          ?.map((e) => PlanStep.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const [],
  documents:
      (json['documents'] as List<dynamic>?)
          ?.map((e) => PlanDocument.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const [],
  blocks:
      (json['blocks'] as List<dynamic>?)
          ?.map((e) => PlanBlock.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const [],
);

Map<String, dynamic> _$PlanToJson(Plan instance) => <String, dynamic>{
  'id': instance.id,
  'case_id': instance.caseId,
  'turn_id': instance.turnId,
  'version': instance.version,
  'stale': instance.stale,
  'created_at': instance.createdAt.toIso8601String(),
  'missing_fields': instance.missingFields,
  'algorithm': _$PlanAlgorithmEnumMap[instance.algorithm]!,
  'summary': instance.summary,
  'assumptions': instance.assumptions,
  'warnings': instance.warnings.map((e) => e.toJson()).toList(),
  'steps': instance.steps.map((e) => e.toJson()).toList(),
  'documents': instance.documents.map((e) => e.toJson()).toList(),
  'blocks': instance.blocks.map((e) => e.toJson()).toList(),
};

const _$PlanAlgorithmEnumMap = {
  PlanAlgorithm.base: 'base',
  PlanAlgorithm.notOpened: 'not_opened',
  PlanAlgorithm.closedWithDebt: 'closed_with_debt',
  PlanAlgorithm.hiddenIncome: 'hidden_income',
  PlanAlgorithm.search: 'search',
  PlanAlgorithm.reopen: 'reopen',
  PlanAlgorithm.noAction: 'no_action',
  PlanAlgorithm.unknown: 'unknown',
};
