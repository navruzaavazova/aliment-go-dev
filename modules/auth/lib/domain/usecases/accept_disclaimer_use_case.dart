import 'package:auth/domain/entities/consent.dart';
import 'package:auth/domain/repository_interfaces/consent_repository.dart';
import 'package:auth/domain/services/clock.dart';
import 'package:core_contracts/core_contracts.dart';

/// Согласие с дисклеймером S0: версия текущего текста и время принятия.
/// Отметки до принятия нигде не хранятся — они живут в стейте экрана.
class AcceptDisclaimerUseCase extends UseCase<void, EmptyUseCaseParams> {
  const AcceptDisclaimerUseCase({
    required this._consentRepository,
    required this._clock,
  });

  final ConsentRepository _consentRepository;
  final Clock _clock;

  @override
  Future<void> makeRequest(EmptyUseCaseParams params) =>
      _consentRepository.accept(
        Consent(
          version: currentDisclaimerVersion,
          acceptedAt: _clock.now().toUtc(),
        ),
      );
}
