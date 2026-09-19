import 'package:json_annotation/json_annotation.dart';

part 'refresh_token_response.g.dart';

/// Ответ `POST /api/v1/auth/refresh`: новая пара токенов (ротация —
/// старый refresh сервер гасит). Контракт — `docs/api/openapi.yaml`.
@JsonSerializable(createToJson: false, fieldRename: FieldRename.snake)
class RefreshTokenResponse {
  const RefreshTokenResponse({
    required this.accessToken,
    required this.refreshToken,
  });

  factory RefreshTokenResponse.fromJson(Map<String, dynamic> json) =>
      _$RefreshTokenResponseFromJson(json);

  final String accessToken;
  final String refreshToken;
}
