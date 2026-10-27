// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'case_digest_response.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

CaseDigestResponse _$CaseDigestResponseFromJson(Map<String, dynamic> json) =>
    CaseDigestResponse(
      debtorShortName: json['debtor_short_name'] as String?,
      submissions: (json['submissions'] as num?)?.toInt() ?? 0,
      planVersion: (json['plan_version'] as num?)?.toInt(),
      documents: (json['documents'] as num?)?.toInt() ?? 0,
      counts: json['counts'] == null
          ? null
          : CaseCountsResponse.fromJson(json['counts'] as Map<String, dynamic>),
      nearestReply: json['nearest_reply'] == null
          ? null
          : NearestReplyResponse.fromJson(
              json['nearest_reply'] as Map<String, dynamic>,
            ),
      factsUpdatedAt: json['facts_updated_at'] == null
          ? null
          : DateTime.parse(json['facts_updated_at'] as String),
    );

Map<String, dynamic> _$CaseDigestResponseToJson(CaseDigestResponse instance) =>
    <String, dynamic>{
      'debtor_short_name': instance.debtorShortName,
      'submissions': instance.submissions,
      'plan_version': instance.planVersion,
      'documents': instance.documents,
      'counts': instance.counts?.toJson(),
      'nearest_reply': instance.nearestReply?.toJson(),
      'facts_updated_at': instance.factsUpdatedAt?.toIso8601String(),
    };

CaseCountsResponse _$CaseCountsResponseFromJson(Map<String, dynamic> json) =>
    CaseCountsResponse(
      appeals: (json['appeals'] as num?)?.toInt() ?? 0,
      missingData: (json['missing_data'] as num?)?.toInt() ?? 0,
      readyToSubmit: (json['ready_to_submit'] as num?)?.toInt() ?? 0,
      awaitingReply: (json['awaiting_reply'] as num?)?.toInt() ?? 0,
    );

Map<String, dynamic> _$CaseCountsResponseToJson(CaseCountsResponse instance) =>
    <String, dynamic>{
      'appeals': instance.appeals,
      'missing_data': instance.missingData,
      'ready_to_submit': instance.readyToSubmit,
      'awaiting_reply': instance.awaitingReply,
    };
