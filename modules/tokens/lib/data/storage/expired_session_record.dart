import 'package:json_annotation/json_annotation.dart';
import 'package:tokens/domain/entities/expired_session.dart';

part 'expired_session_record.g.dart';

/// [ExpiredSession] в secure storage — JSON.
@JsonSerializable(fieldRename: FieldRename.snake)
class ExpiredSessionRecord {
  const ExpiredSessionRecord({required this.expiredAt, this.email});

  factory ExpiredSessionRecord.fromJson(Map<String, dynamic> json) =>
      _$ExpiredSessionRecordFromJson(json);

  factory ExpiredSessionRecord.fromEntity(ExpiredSession session) =>
      ExpiredSessionRecord(email: session.email, expiredAt: session.expiredAt);

  final String? email;
  final DateTime expiredAt;

  ExpiredSession toEntity() =>
      ExpiredSession(email: email, expiredAt: expiredAt);

  Map<String, dynamic> toJson() => _$ExpiredSessionRecordToJson(this);
}
