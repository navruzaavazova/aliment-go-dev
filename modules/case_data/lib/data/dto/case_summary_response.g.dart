// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'case_summary_response.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

CaseSummaryResponse _$CaseSummaryResponseFromJson(Map<String, dynamic> json) =>
    CaseSummaryResponse(
      id: json['id'] as String,
      title: json['title'] as String,
      status: $enumDecode(
        _$CaseStatusEnumMap,
        json['status'],
        unknownValue: CaseStatus.unknown,
      ),
      planStatus: $enumDecode(
        _$PlanStatusEnumMap,
        json['plan_status'],
        unknownValue: PlanStatus.unknown,
      ),
      createdAt: DateTime.parse(json['created_at'] as String),
      updatedAt: DateTime.parse(json['updated_at'] as String),
      customTitle: json['custom_title'] as String?,
      archivedAt: json['archived_at'] == null
          ? null
          : DateTime.parse(json['archived_at'] as String),
      activeTurnId: json['active_turn_id'] as String?,
      nextAction: json['next_action'] == null
          ? null
          : NextActionResponse.fromJson(
              json['next_action'] as Map<String, dynamic>,
            ),
      digest: json['digest'] == null
          ? null
          : CaseDigestResponse.fromJson(json['digest'] as Map<String, dynamic>),
    );

Map<String, dynamic> _$CaseSummaryResponseToJson(
  CaseSummaryResponse instance,
) => <String, dynamic>{
  'id': instance.id,
  'title': instance.title,
  'custom_title': instance.customTitle,
  'archived_at': instance.archivedAt?.toIso8601String(),
  'status': _$CaseStatusEnumMap[instance.status]!,
  'plan_status': _$PlanStatusEnumMap[instance.planStatus]!,
  'active_turn_id': instance.activeTurnId,
  'next_action': instance.nextAction?.toJson(),
  'digest': instance.digest?.toJson(),
  'created_at': instance.createdAt.toIso8601String(),
  'updated_at': instance.updatedAt.toIso8601String(),
};

const _$CaseStatusEnumMap = {
  CaseStatus.draft: 'draft',
  CaseStatus.active: 'active',
  CaseStatus.archived: 'archived',
  CaseStatus.unknown: 'unknown',
};

const _$PlanStatusEnumMap = {
  PlanStatus.none: 'none',
  PlanStatus.actual: 'actual',
  PlanStatus.stale: 'stale',
  PlanStatus.unknown: 'unknown',
};
