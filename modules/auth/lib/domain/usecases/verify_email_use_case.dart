import 'package:auth/domain/entities/email.dart';
import 'package:auth/domain/repository_interfaces/auth_repository.dart';
import 'package:auth/domain/services/session_opener.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:equatable/equatable.dart';

/// Подтверждение почты кодом из письма — открывает сессию.
class VerifyEmailUseCase extends UseCase<void, VerifyEmailParams> {
  const VerifyEmailUseCase({
    required this._repository,
    required this._sessionOpener,
  });

  final AuthRepository _repository;
  final SessionOpener _sessionOpener;

  @override
  Future<void> makeRequest(VerifyEmailParams params) async {
    final token = await _repository.verifyEmail(
      email: params.email,
      code: params.code,
    );

    // Новый аккаунт: вернуться в чужую истёкшую сессию нельзя — итог
    // сверки выходу не нужен, а стирание сверка делает сама.
    await _sessionOpener.open(token, email: params.email);
  }
}

class VerifyEmailParams extends Equatable {
  const VerifyEmailParams({required this.email, required this.code});

  final Email email;
  final String code;

  @override
  List<Object?> get props => <Object?>[email, code];
}
