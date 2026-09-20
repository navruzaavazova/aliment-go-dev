import 'package:auto_route/auto_route.dart';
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
class SessionExpiredHandler implements SessionLifecycleService {
  const SessionExpiredHandler({required this._router, required this._logger});

  final AppRouter Function() _router;
  final Logger _logger;

  @override
  Future<void> onSessionExpired() async {
    _logger.warning('Сессия истекла: refresh-токен мёртв, уводим на вход');

    await _router().replaceAll(<PageRouteInfo>[const LoginRoute()]);
  }
}
