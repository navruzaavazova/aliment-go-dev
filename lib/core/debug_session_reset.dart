import 'package:auth/auth.dart';
import 'package:common_base/services.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:debug_service/debug_service.dart';

/// «Сбросить сессию» из дебаг-меню: согласие S0, черновик регистрации
/// и локальные данные фич ([LocalDataReset] — черновики анкеты и ситуации) стираются,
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

    // Каждый участник — отдельно: упавший не мешает стереть остальных.
    // Рестарт нужен в любом случае: без него токены останутся, а экран
    // меню — висеть над живым приложением.
    await _guard(_authReset.reset, 'Согласие или черновик регистрации');
    for (final data in _localData) {
      await _guard(data.clear, 'Локальные данные ${data.runtimeType}');
    }

    await _restarter.restart();
  }

  Future<void> _guard(Future<void> Function() reset, String what) async {
    try {
      await reset();
    } on Object catch (error, stackTrace) {
      _logger.error(
        error,
        stackTrace,
        message: '$what не стёрты, рестарт всё равно',
      );
    }
  }
}
