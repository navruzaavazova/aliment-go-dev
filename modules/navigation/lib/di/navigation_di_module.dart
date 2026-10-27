import 'package:auto_route/auto_route.dart';
import 'package:case_data/case_data.dart';
import 'package:common_base/di.dart';
import 'package:common_base/services.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:flutter/widgets.dart';
import 'package:navigation/guards/auth_guard.dart';
import 'package:navigation/routes/app_router.dart';
import 'package:navigation/services/background_reset_observer.dart';
import 'package:navigation/services/case_visit_observer.dart';
import 'package:navigation/services/created_case_visit_marker.dart';
import 'package:navigation/services/session_expired_handler.dart';
import 'package:tokens/tokens.dart';

/// DI-модуль навигации: гвард, роутер, его конфиг для `MaterialApp.router`,
/// реакция на истёкшую сессию и возврат в приложение (D68).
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
      // Наблюдатель — новый на каждый навигатор: один экземпляр к двум
      // навигаторам не цепляется.
      ..registerLazySingleton<RouterConfig<UrlState>>(
        () => getIt<AppRouter>().config(
          navigatorObservers: () => <NavigatorObserver>[
            CaseVisitObserver(visits: getIt<CaseVisitService>()),
          ],
        ),
      )
      ///
      /// Return to app (D68)
      // Сброс на старт после 24 ч в фоне и отметка дела из анкеты —
      // запускает composition root (`attach`), снимает сброс DI.
      ..registerLazySingleton<BackgroundResetObserver>(
        () => BackgroundResetObserver(
          router: () => getIt<AppRouter>(),
          clock: const SystemAppClock(),
        ),
        dispose: (observer) => observer.detach(),
      )
      ..registerLazySingleton<CreatedCaseVisitMarker>(
        () => CreatedCaseVisitMarker(
          pendingCase: getIt<PendingCaseService>(),
          visits: getIt<CaseVisitService>(),
        ),
        dispose: (marker) => marker.detach(),
      )
      ///
      /// Session
      // Живёт здесь, а не в модуле tokens: уводить на вход умеет только
      // тот, кто знает граф.
      ..registerLazySingleton<SessionLifecycleService>(
        () => SessionExpiredHandler(
          router: () => getIt<AppRouter>(),
          accounts: getIt<SessionAccountService>(),
          // Кэш списка дел стирается сразу (Д-104): после входа список
          // загрузится заново. Остальное ждёт сверки аккаунта (D70).
          immediate: <LocalDataReset>[getIt<CaseListCacheReset>()],
          logger: getIt<Logger>(),
        ),
      );
  }
}
