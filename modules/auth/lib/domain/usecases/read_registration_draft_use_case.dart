import 'package:auth/domain/entities/email.dart';
import 'package:auth/domain/repository_interfaces/registration_draft_repository.dart';
import 'package:core_contracts/core_contracts.dart';

/// Почта из черновика регистрации для S1.2. Не прочиталась — `null`:
/// черновик — удобство, и экран без него просто открывается пустым.
class ReadRegistrationDraftUseCase extends UseCase<Email?, EmptyUseCaseParams> {
  const ReadRegistrationDraftUseCase({
    required this._draftRepository,
    required this._logger,
  });

  final RegistrationDraftRepository _draftRepository;
  final Logger _logger;

  @override
  Future<Email?> makeRequest(EmptyUseCaseParams params) async {
    try {
      return await _draftRepository.readEmail();
    } on Object catch (error, stackTrace) {
      _logger.error(
        error,
        stackTrace,
        message: 'Черновик регистрации не прочитан',
      );

      return null;
    }
  }
}
