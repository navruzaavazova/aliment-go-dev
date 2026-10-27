import 'package:auto_route/auto_route.dart';
import 'package:common_base/services.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:navigation/routes/app_router.dart';
import 'package:navigation/routes/session_expiry.dart';
import 'package:tokens/tokens.dart';

/// Refresh-токен мёртв: стек собирается заново со входа, где бы человек
/// ни находился. `replaceAll`, а не `push`: возвращаться в закрытую сессию
/// некуда — до входа.
///
/// Роутер приходит геттером, а не готовым объектом: `TokensService` создаётся
/// раньше графа (`AppRouter` → `AuthGuard` → `TokensService`), и резолв
/// по месту вызова разрывает круг — так же устроен `AuthInterceptor` с `Dio`.
///
/// Локальные данные фич здесь не стираются (D70): тот же человек в течение
/// суток вернётся на экран, где был. Решает вход — `SessionAccountService`
/// сверяет почту до того, как о входе узнают слушатели. Сразу стирается
/// только [_immediate] — кэш списка дел (Д-104): после входа список
/// загрузится заново. Список собирает корень приложения — навигация знает
/// интерфейс, а не фичи.
class SessionExpiredHandler implements SessionLifecycleService {
  const SessionExpiredHandler({
    required this._router,
    required this._accounts,
    required this._immediate,
    required this._logger,
  });

  /// Экраны входа в сохранённый стек не попадают: возвращаются за них.
  static const Set<String> _authRoutes = <String>{
    StartRoute.name,
    DisclaimerRoute.name,
    LoginRoute.name,
    RegisterRoute.name,
    VerifyEmailRoute.name,
    PasswordResetRoute.name,
    AccountCreatedRoute.name,
  };

  final AppRouter Function() _router;
  final SessionAccountService _accounts;
  final List<LocalDataReset> _immediate;
  final Logger _logger;

  @override
  Future<void> onSessionExpired() async {
    final router = _router();
    // Параллельные запросы могут закончить сессию дважды: второй раз стек —
    // уже один вход, и он затёр бы запомненный.
    if (router.current.name == LoginRoute.name) return;

    _logger.warning('Сессия истекла: refresh-токен мёртв, уводим на вход');

    final stack = <PageRouteInfo>[
      for (final data in router.stackData)
        if (!_authRoutes.contains(data.name)) data.route.toPageRouteInfo(),
    ];
    await _clearImmediate();
    final email = await _accounts.markExpired();

    await router.replaceAll(<PageRouteInfo>[
      LoginRoute(
        expiry: SessionExpiry(email: email, stack: stack),
      ),
    ]);
  }

  /// Сбой чистки увод на вход не отменяет: человек в закрытой сессии
  /// всё равно оставаться не должен.
  Future<void> _clearImmediate() async {
    for (final data in _immediate) {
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
