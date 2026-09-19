import 'package:auth/domain/entities/email.dart';
import 'package:auth/domain/entities/email_sent.dart';
import 'package:auth/domain/repository_interfaces/auth_repository.dart';
import 'package:core_contracts/core_contracts.dart';

/// Выслать код подтверждения повторно — новый гасит прежние.
class ResendCodeUseCase extends UseCase<EmailSent, Email> {
  const ResendCodeUseCase({required this._repository});

  final AuthRepository _repository;

  @override
  Future<EmailSent> makeRequest(Email params) => _repository.resendCode(params);
}
