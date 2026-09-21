import 'package:auto_route/auto_route.dart';
import 'package:common_base/services.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:navigation/routes/app_router.dart';
import 'package:tokens/tokens.dart';

/// Refresh-токен мёртв: стек собирается заново со входа, где бы человек
/// ни находился. `replaceAll`, а не `push`: возвращаться в закрытую сессию
/// некуда.
///
/// Роутер приходит геттером, а не готовым объектом: `TokensService` создаётся
/// раньше графа (`AppRouter` → `AuthGuard` → `TokensService`), и резолв
/// по месту вызова разрывает круг — так же устроен `AuthInterceptor` с `Dio`.
///
/// Перед уводом стираются локальные данные фич ([LocalDataReset]): на этом же
/// устройстве может войти другой человек, а в черновике анкеты лежат ФИО
/// и адреса предыдущего (AG-0009). Список собирает корень приложения —
/// навигация знает интерфейс, а не фичи.
class SessionExpiredHandler implements SessionLifecycleService {
  const SessionExpiredHandler({
    required this._router,
    required this._localData,
    required this._logger,
  });

  final AppRouter Function() _router;
  final List<LocalDataReset> _localData;
  final Logger _logger;

  @override
  Future<void> onSessionExpired() async {
    _logger.warning('Сессия истекла: refresh-токен мёртв, уводим на вход');

    await _clearLocalData();
    await _router().replaceAll(<PageRouteInfo>[const LoginRoute()]);
  }

  /// Сбой чистки увод на вход не отменяет: человек в закрытой сессии
  /// всё равно оставаться не должен.
  Future<void> _clearLocalData() async {
    for (final data in _localData) {
      try {
        await data.clear();
      } on Object catch (error, stackTrace) {
        _logger.error(
          error,
          stackTrace,
          message: 'Локальные данные ${data.runtimeType} не стёрты',
        );
      }
    }
  }
}
