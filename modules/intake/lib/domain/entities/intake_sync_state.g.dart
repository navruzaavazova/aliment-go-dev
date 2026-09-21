// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'intake_sync_state.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

IntakeSyncState _$IntakeSyncStateFromJson(Map<String, dynamic> json) =>
    IntakeSyncState(
      idempotencyKey: json['idempotency_key'] as String,
      caseId: json['case_id'] as String?,
      hasPendingChanges: json['has_pending_changes'] as bool? ?? false,
      revision: (json['revision'] as num?)?.toInt() ?? 0,
    );

Map<String, dynamic> _$IntakeSyncStateToJson(IntakeSyncState instance) =>
    <String, dynamic>{
      'idempotency_key': instance.idempotencyKey,
      'case_id': instance.caseId,
      'has_pending_changes': instance.hasPendingChanges,
      'revision': instance.revision,
    };
