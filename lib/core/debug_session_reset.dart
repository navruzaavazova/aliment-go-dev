import 'package:auth/auth.dart';
import 'package:common_base/services.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:debug_service/debug_service.dart';

/// «Сбросить сессию» из дебаг-меню: согласие S0, черновик регистрации
/// и локальные данные фич ([LocalDataReset] — черновик анкеты) стираются,
/// пару токенов чистит рестарт. Приложение стартует как после установки (S0).
/// Нужно для прогонов входа против Mockoon.
class DebugSessionReset {
  const DebugSessionReset({
    required this._authReset,
    required this._localData,
    required this._restarter,
    required this._logger,
  });

  final AuthLocalReset _authReset;
  final List<LocalDataReset> _localData;
  final AppRestarter _restarter;
  final Logger _logger;

  Future<void> call() async {
    _logger.info('Сброс сессии из дебаг-меню: согласие, черновики, токены');

    try {
      await _authReset.reset();

      for (final data in _localData) {
        await data.clear();
      }
    } on Object catch (error, stackTrace) {
      // Рестарт всё равно нужен: без него токены останутся, а экран меню —
      // висеть над живым приложением.
      _logger.error(
        error,
        stackTrace,
        message: 'Согласие или черновики не стёрты, рестарт всё равно',
      );
    }

    await _restarter.restart();
  }
}
