import 'package:auth/domain/repository_interfaces/registration_draft_repository.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:tokens/tokens.dart';

/// Общий хвост входа и подтверждения почты: пара токенов — в хранилище,
/// черновик регистрации больше не нужен.
class SessionOpener {
  const SessionOpener({
    required this._tokensService,
    required this._draftRepository,
    required this._logger,
  });

  final TokensService _tokensService;
  final RegistrationDraftRepository _draftRepository;
  final Logger _logger;

  /// Сохраняет [token]. Не сохранилась пара — `UnhandledFailure`: экрану
  /// это общий сбой («попробуйте ещё раз»), а причина уходит в лог.
  /// Отдельного типа нет намеренно: пароль у пользователя есть, и войти
  /// заново он может всегда.
  ///
  /// Черновик регистрации чистится молча: сбой его чистки сессию не отменяет.
  Future<void> open(AuthToken token) async {
    try {
      await _tokensService.saveAuthToken(token);
    } on Object catch (error, stackTrace) {
      _logger.error(error, stackTrace, message: 'Пара токенов не сохранилась');
      if (error is AppFailure) rethrow;

      throw UnhandledFailure(error, stackTrace);
    }

    try {
      await _draftRepository.clear();
    } on Object catch (error, stackTrace) {
      _logger.error(
        error,
        stackTrace,
        message: 'Черновик регистрации не очищен после входа',
      );
    }
  }
}
