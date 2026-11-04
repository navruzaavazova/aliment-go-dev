// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'case_response.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

CaseResponse _$CaseResponseFromJson(Map<String, dynamic> json) => CaseResponse(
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
  facts: Facts.fromJson(json['facts'] as Map<String, dynamic>),
  rawFacts:
      _readRawFacts(json, 'raw_facts') as Map<String, dynamic>? ?? const {},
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
  lastTurn: json['last_turn'] == null
      ? null
      : LastTurnResponse.fromJson(json['last_turn'] as Map<String, dynamic>),
  submissionTracks:
      (json['submission_tracks'] as List<dynamic>?)
          ?.map(
            (e) => SubmissionTrackResponse.fromJson(e as Map<String, dynamic>),
          )
          .toList() ??
      [],
);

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
