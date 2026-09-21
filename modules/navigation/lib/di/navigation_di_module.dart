import 'package:auto_route/auto_route.dart';
import 'package:common_base/di.dart';
import 'package:common_base/services.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:flutter/widgets.dart';
import 'package:navigation/guards/auth_guard.dart';
import 'package:navigation/routes/app_router.dart';
import 'package:navigation/services/session_expired_handler.dart';
import 'package:tokens/tokens.dart';

/// DI-модуль навигации: гвард, роутер, его конфиг для `MaterialApp.router`
/// и реакция на истёкшую сессию.
///
/// Подключается в `CoreDiModule.dependencies` — навигация одна на приложение
/// и живёт столько же, сколько корневой скоуп.
class NavigationDiModule extends BaseDiModule {
  const NavigationDiModule();

  @override
  void initModule(GetIt getIt) {
    getIt
      ///
      /// Navigation
      ..registerLazySingleton<AuthGuard>(
        () => AuthGuard(tokensService: getIt<TokensService>()),
      )
      ..registerLazySingleton<AppRouter>(
        () => AppRouter(
          authGuard: getIt<AuthGuard>(),
          // Ключ общий с дебаг-оверлеем и HTTP-инспектором: они ходят
          // мимо графа роутов, обычным `Navigator` (D39).
          navigatorKey: getIt<GlobalKey<NavigatorState>>(),
        ),
        // Роутер — ChangeNotifier с наблюдателем pageless-роутов внутри.
        // На рестарте из дебаг-меню DI сбрасывается: старый экземпляр
        // закрываем явно, а не оставляем сборщику мусора.
        dispose: (router) => router.dispose(),
      )
      // Конфиг строится один раз: смена темы пересобирает `MaterialApp`,
      // и новый конфиг на каждый ребилд утаскивал бы за собой весь стек.
      ..registerLazySingleton<RouterConfig<UrlState>>(
        () => getIt<AppRouter>().config(),
      )
      ///
      /// Session
      // Живёт здесь, а не в модуле tokens: уводить на вход умеет только
      // тот, кто знает граф.
      ..registerLazySingleton<SessionLifecycleService>(
        () => SessionExpiredHandler(
          router: () => getIt<AppRouter>(),
          localData: getIt<List<LocalDataReset>>(),
          logger: getIt<Logger>(),
        ),
      );
  }
}
