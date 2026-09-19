import 'package:auth/domain/entities/email.dart';
import 'package:auth/domain/entities/email_sent.dart';
import 'package:auth/domain/entities/password.dart';
import 'package:auth/domain/repository_interfaces/auth_repository.dart';
import 'package:auth/domain/repository_interfaces/registration_draft_repository.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:equatable/equatable.dart';

/// Регистрация: аккаунт создан неподтверждённым, код ушёл на почту.
///
/// После ответа почта ложится в черновик (SPEC §6): закрыли приложение
/// на коде — S1.2 откроется с ней. Пароль не сохраняется никогда.
class RegisterUseCase extends UseCase<EmailSent, RegisterParams> {
  const RegisterUseCase({
    required this._repository,
    required this._draftRepository,
    required this._logger,
  });

  final AuthRepository _repository;
  final RegistrationDraftRepository _draftRepository;
  final Logger _logger;

  @override
  Future<EmailSent> makeRequest(RegisterParams params) async {
    final sent = await _repository.register(
      email: params.email,
      password: params.password.value,
    );

    try {
      await _draftRepository.saveEmail(params.email);
    } on Object catch (error, stackTrace) {
      // Черновик — удобство, а не условие регистрации: код уже ушёл.
      _logger.error(
        error,
        stackTrace,
        message: 'Черновик регистрации не сохранён',
      );
    }

    return sent;
  }
}

class RegisterParams extends Equatable {
  const RegisterParams({required this.email, required this.password});

  final Email email;
  final Password password;

  @override
  List<Object?> get props => <Object?>[email, password];
}
