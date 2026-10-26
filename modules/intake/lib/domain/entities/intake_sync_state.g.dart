// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'intake_sync_state.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

IntakeSyncState _$IntakeSyncStateFromJson(Map<String, dynamic> json) =>
    IntakeSyncState(
      idempotencyKey: json['idempotency_key'] as String,
      caseId: json['case_id'] as String?,
      caseTitle: json['case_title'] as String?,
      createSent: json['create_sent'] as bool? ?? false,
      hasPendingChanges: json['has_pending_changes'] as bool? ?? false,
      revision: (json['revision'] as num?)?.toInt() ?? 0,
      startedAsGuest: json['started_as_guest'] as bool? ?? false,
    );

Map<String, dynamic> _$IntakeSyncStateToJson(IntakeSyncState instance) =>
    <String, dynamic>{
      'idempotency_key': instance.idempotencyKey,
      'case_id': instance.caseId,
      'case_title': instance.caseTitle,
      'create_sent': instance.createSent,
      'has_pending_changes': instance.hasPendingChanges,
      'revision': instance.revision,
      'started_as_guest': instance.startedAsGuest,
    };
