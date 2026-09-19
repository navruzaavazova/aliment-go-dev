import 'package:core_contracts/core_contracts.dart';
import 'package:json_annotation/json_annotation.dart';

part 'email_request.g.dart';

/// Тело `email/resend` и `password/reset` — схема `EmailRequest`.
@JsonSerializable(createFactory: false, fieldRename: FieldRename.snake)
class EmailRequest implements ToJson {
  const EmailRequest({required this.email});

  final String email;

  @override
  Map<String, dynamic> toJson() => _$EmailRequestToJson(this);
}
