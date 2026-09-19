import 'package:core_contracts/core_contracts.dart';
import 'package:json_annotation/json_annotation.dart';

part 'refresh_token_request.g.dart';

/// Тело `POST /api/v1/auth/refresh`. Контракт — `docs/api/openapi.yaml`
/// (`proposed`, ждёт подтверждения бэкенда).
@JsonSerializable(createFactory: false, fieldRename: FieldRename.snake)
class RefreshTokenRequest implements ToJson {
  const RefreshTokenRequest({required this.refreshToken});

  final String refreshToken;

  @override
  Map<String, dynamic> toJson() => _$RefreshTokenRequestToJson(this);
}
