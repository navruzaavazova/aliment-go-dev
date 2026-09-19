import 'package:core_contracts/core_contracts.dart';
import 'package:json_annotation/json_annotation.dart';

part 'login_request.g.dart';

/// Тело `POST /api/v1/auth/login` — схема `LoginRequest`.
@JsonSerializable(createFactory: false, fieldRename: FieldRename.snake)
class LoginRequest implements ToJson {
  const LoginRequest({required this.email, required this.password});

  final String email;
  final String password;

  @override
  Map<String, dynamic> toJson() => _$LoginRequestToJson(this);
}
