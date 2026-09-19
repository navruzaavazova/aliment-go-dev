import 'package:auth/auth.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:debug_service/debug_service.dart';

/// «Сбросить сессию» из дебаг-меню: согласие S0 и черновик регистрации
/// стираются, пару токенов чистит рестарт — приложение стартует как после
/// установки (S0). Нужно для прогонов входа против Mockoon.
class DebugSessionReset {
  const DebugSessionReset({
    required this._authReset,
    required this._restarter,
    required this._logger,
  });

  final AuthLocalReset _authReset;
  final AppRestarter _restarter;
  final Logger _logger;

  Future<void> call() async {
    _logger.info('Сброс сессии из дебаг-меню: согласие, черновик, токены');

    try {
      await _authReset.reset();
    } on Object catch (error, stackTrace) {
      // Рестарт всё равно нужен: без него токены останутся, а экран меню —
      // висеть над живым приложением.
      _logger.error(
        error,
        stackTrace,
        message: 'Согласие или черновик не стёрты, рестарт всё равно',
      );
    }

    await _restarter.restart();
  }
}
