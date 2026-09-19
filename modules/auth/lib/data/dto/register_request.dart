import 'package:core_contracts/core_contracts.dart';
import 'package:json_annotation/json_annotation.dart';

part 'register_request.g.dart';

/// Тело `POST /api/v1/auth/register` — схема `RegisterRequest`.
@JsonSerializable(createFactory: false, fieldRename: FieldRename.snake)
class RegisterRequest implements ToJson {
  const RegisterRequest({required this.email, required this.password});

  final String email;
  final String password;

  @override
  Map<String, dynamic> toJson() => _$RegisterRequestToJson(this);
}
