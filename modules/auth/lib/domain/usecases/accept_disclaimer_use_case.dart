import 'package:auth/domain/entities/consent.dart';
import 'package:auth/domain/repository_interfaces/consent_repository.dart';
import 'package:auth/domain/services/clock.dart';
import 'package:core_contracts/core_contracts.dart';

/// Согласие с дисклеймером S0: версия текущего текста и время принятия.
/// Отметки до принятия нигде не хранятся — они живут в стейте экрана.
///
/// Результат — первое ли это согласие на устройстве: новый человек после S0
/// идёт сразу в анкету, а принявший новую версию текста — как обычно,
/// через старт (D51).
class AcceptDisclaimerUseCase extends UseCase<bool, EmptyUseCaseParams> {
  const AcceptDisclaimerUseCase({
    required this._consentRepository,
    required this._clock,
    required this._logger,
  });

  final ConsentRepository _consentRepository;
  final Clock _clock;
  final Logger _logger;

  /// Сбой хранилища устройства — не баг, а среда: он становится
  /// `UnhandledFailure` в `Result`, экран остаётся на S0 с тостом, причина
  /// уходит в лог. Без обёртки исключение ушло бы мимо `Result` в
  /// `BaseBloc.onError`, и кнопка осталась бы в загрузке навсегда.
  @override
  Future<bool> makeRequest(EmptyUseCaseParams params) async {
    try {
      // Нечитаемое согласие — как «не было»: первый запуск после сбоя
      // хранилища не отличить от настоящего первого.
      final isFirst = await _consentRepository.read() == null;

      await _consentRepository.accept(
        Consent(
          version: currentDisclaimerVersion,
          acceptedAt: _clock.now().toUtc(),
        ),
      );

      return isFirst;
    } on Object catch (error, stackTrace) {
      _logger.error(error, stackTrace, message: 'Согласие не записалось');
      if (error is AppFailure) rethrow;

      throw UnhandledFailure(error, stackTrace);
    }
  }
}
