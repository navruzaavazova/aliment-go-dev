import 'package:core_contracts/core_contracts.dart';
import 'package:debug_service/debug_service.dart';
import 'package:tokens/tokens.dart';

/// Рестарт из дебаг-меню. Сессия чистится до пересоздания DI: смена сервера —
/// это смена базы пользователей, старые токены на новом сервере невалидны.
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
  Future<void> restart() async {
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
