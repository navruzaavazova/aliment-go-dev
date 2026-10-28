import 'package:json_annotation/json_annotation.dart';

part 'delete_account_request.g.dart';

/// Тело `POST /me/delete` — схема `DeleteAccountRequest`. Пароль — ПДн:
/// в лог prod не пишется.
@JsonSerializable(createFactory: false)
class DeleteAccountRequest {
  const DeleteAccountRequest({required this.password});

  final String password;

  Map<String, dynamic> toJson() => _$DeleteAccountRequestToJson(this);
}
