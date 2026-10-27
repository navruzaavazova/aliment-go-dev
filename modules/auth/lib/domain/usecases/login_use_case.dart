import 'package:auth/domain/entities/email.dart';
import 'package:auth/domain/entities/password.dart';
import 'package:auth/domain/repository_interfaces/auth_repository.dart';
import 'package:auth/domain/services/session_opener.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:equatable/equatable.dart';
import 'package:tokens/tokens.dart';

/// Вход по почте и паролю: пара токенов сразу уходит в хранилище —
/// наружу возвращать её незачем. Наружу — итог сверки с истёкшей сессией:
/// тот же человек в течение суток возвращается туда, где был (D70).
class LoginUseCase extends UseCase<PreviousSession, LoginParams> {
  const LoginUseCase({required this._repository, required this._sessionOpener});

  final AuthRepository _repository;
  final SessionOpener _sessionOpener;

  @override
  Future<PreviousSession> makeRequest(LoginParams params) async {
    final token = await _repository.login(
      email: params.email,
      password: params.password.value,
    );

    return _sessionOpener.open(token, email: params.email);
  }
}

class LoginParams extends Equatable {
  const LoginParams({required this.email, required this.password});

  final Email email;
  final Password password;

  @override
  List<Object?> get props => <Object?>[email, password];
}
