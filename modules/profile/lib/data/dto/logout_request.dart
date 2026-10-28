import 'package:json_annotation/json_annotation.dart';

part 'logout_request.g.dart';

/// Тело `POST /auth/logout`.
@JsonSerializable(createFactory: false, fieldRename: FieldRename.snake)
class LogoutRequest {
  const LogoutRequest({required this.refreshToken});

  final String refreshToken;

  Map<String, dynamic> toJson() => _$LogoutRequestToJson(this);
}
