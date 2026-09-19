import 'package:auth/domain/entities/email.dart';
import 'package:auth/domain/entities/email_sent.dart';
import 'package:auth/domain/repository_interfaces/auth_repository.dart';
import 'package:core_contracts/core_contracts.dart';

/// Выслать ссылку для нового пароля. Ответ один и тот же для любой валидной
/// почты — существование аккаунта не раскрывается.
class RequestPasswordResetUseCase extends UseCase<EmailSent, Email> {
  const RequestPasswordResetUseCase({required this._repository});

  final AuthRepository _repository;

  @override
  Future<EmailSent> makeRequest(Email params) =>
      _repository.requestPasswordReset(params);
}
