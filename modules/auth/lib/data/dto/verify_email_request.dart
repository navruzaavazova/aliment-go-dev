import 'package:core_contracts/core_contracts.dart';
import 'package:json_annotation/json_annotation.dart';

part 'verify_email_request.g.dart';

/// Тело `POST /api/v1/auth/email/verify` — схема `VerifyEmailRequest`.
@JsonSerializable(createFactory: false, fieldRename: FieldRename.snake)
class VerifyEmailRequest implements ToJson {
  const VerifyEmailRequest({required this.email, required this.code});

  final String email;

  /// Шесть цифр.
  final String code;

  @override
  Map<String, dynamic> toJson() => _$VerifyEmailRequestToJson(this);
}
