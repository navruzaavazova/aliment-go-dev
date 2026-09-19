import 'package:json_annotation/json_annotation.dart';

part 'email_sent_response.g.dart';

/// Ответ `register`, `email/resend`, `password/reset` — схема `EmailSent`.
@JsonSerializable(createToJson: false, fieldRename: FieldRename.snake)
class EmailSentResponse {
  const EmailSentResponse({required this.resendAfterSec});

  factory EmailSentResponse.fromJson(Map<String, dynamic> json) =>
      _$EmailSentResponseFromJson(json);

  final int resendAfterSec;
}
