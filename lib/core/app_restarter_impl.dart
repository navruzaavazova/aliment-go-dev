import 'package:core_contracts/core_contracts.dart';
import 'package:debug_service/debug_service.dart';
import 'package:tokens/tokens.dart';

/// Рестарт из дебаг-меню. При смене сервера сессия чистится до пересоздания DI:
/// это смена базы пользователей, старые токены на новом сервере невалидны.
/// Сервер тот же — сессия остаётся (AG-0059).
class AppRestarterImpl implements AppRestarter {
  const AppRestarterImpl({
    required this._tokensService,
    required this._restartApp,
    required this._logger,
  });

  final TokensService _tokensService;
  final Future<void> Function() _restartApp;
  final Logger _logger;

  @override
  Future<void> restart({bool keepSession = false}) async {
    if (keepSession) {
      _logger.info('Рестарт из дебаг-меню: сервер тот же, сессия остаётся');
      await _restartApp();

      return;
    }

    _logger.info('Рестарт из дебаг-меню: чистим сессию и пересобираем DI');

    try {
      await _tokensService.clear();
    } on Object catch (error, stackTrace) {
      // Конфиг уже сохранён, а экран ждёт рестарта: сбой secure storage
      // не должен оставить пользователя со спиннером навсегда.
      _logger.error(
        error,
        stackTrace,
        message: 'Токены не очищены, рестарт всё равно продолжаем',
      );
    }

    await _restartApp();
  }
}
