import 'package:auth/auth.dart';
import 'package:auto_route/auto_route.dart';
import 'package:common_base/di.dart';
import 'package:common_base/localization.dart';
import 'package:common_base/services.dart';
import 'package:common_base/storage.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:navigation/guards/auth_guard.dart';
import 'package:navigation/routes/app_router.dart';
import 'package:network/network.dart';
import 'package:tokens/tokens.dart';
import 'package:ui_kit/ui_kit.dart';

class MockTokensService extends Mock implements TokensService {}

class MockRestClientService extends Mock implements RestClientService {}

class MockAppUrlLauncher extends Mock implements AppUrlLauncher {}

class MockLogger extends Mock implements Logger {}

/// Хранилища в памяти: согласие S0 и черновик регистрации переживают переходы
/// внутри теста, платформенных каналов при этом нет.
class _InMemoryLocalStorage implements LocalStorage {
  final Map<String, Object> _values = <String, Object>{};

  @override
  bool? getBool(StorageKey key) => _values[key.key] as bool?;

  @override
  Future<void> setBool(StorageKey key, bool value) async =>
      _values[key.key] = value;

  @override
  String? getString(StorageKey key) => _values[key.key] as String?;

  @override
  Future<void> setString(StorageKey key, String value) async =>
      _values[key.key] = value;

  @override
  Future<void> remove(StorageKey key) async => _values.remove(key.key);
}

class _InMemorySecureStorage implements SecureStorage {
  final Map<String, String> _values = <String, String>{};

  @override
  Future<String?> getValue(StorageKey key) async => _values[key.key];

  @override
  Future<void> setValue(StorageKey key, String value) async =>
      _values[key.key] = value;

  @override
  Future<void> deleteValue(StorageKey key) async => _values.remove(key.key);
}

/// Регистрирует то, что экраны графа берут из корневого скоупа: сеть, ссылки,
/// конфиг, лог, хранилища, генератор id и сессию. Всё моками и памятью — тесты навигации
/// проверяют переходы, а не запросы.
Future<void> setUpNavigationDi(TokensService tokensService) async {
  await GetIt.instance.reset();
  BaseDiModule.resetLaunchedScopes();

  GetIt.instance
    ..registerLazySingleton<TokensService>(() => tokensService)
    ..registerLazySingleton<RestClientService>(MockRestClientService.new)
    ..registerLazySingleton<AppUrlLauncher>(MockAppUrlLauncher.new)
    ..registerLazySingleton<Logger>(MockLogger.new)
    ..registerLazySingleton<LocalStorage>(_InMemoryLocalStorage.new)
    ..registerLazySingleton<SecureStorage>(_InMemorySecureStorage.new)
    // Ключ идемпотентности и метка установки черновика анкеты.
    ..registerLazySingleton<UuidGenerator>(() => const UuidGeneratorImpl())
    ..registerLazySingleton<AuthConfig>(
      () => const AuthConfig(
        privacyPolicyUrl: 'https://alimentgo.example/privacy',
      ),
    );
}

/// Ответ проверки сессии — единственное, что читает гвард.
void stubSession(TokensService tokensService, {required bool isLive}) =>
    when(tokensService.hasLiveSession).thenAnswer((_) async => isLive);

/// Приложение с настоящим графом роутов на теме кита.
///
/// Возвращает роутер: по нему проверяется стек — что лежит и в каком порядке.
/// Анимации по умолчанию выключены; тесты переходов включают их сами.
Future<AppRouter> pumpNavigation(
  WidgetTester tester, {
  bool disableAnimations = true,
}) async {
  final router = AppRouter(
    authGuard: AuthGuard(tokensService: GetIt.instance<TokensService>()),
  );
  // Роутер — ChangeNotifier: в приложении его закрывает диспоузер DI,
  // в тесте закрыть некому.
  addTearDown(router.dispose);

  await tester.pumpWidget(
    MaterialApp.router(
      debugShowCheckedModeBanner: false,
      theme: AlgTheme.light(),
      locale: const Locale('ru'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      routerConfig: router.config(),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(disableAnimations: disableAnimations),
        child: child ?? const SizedBox.shrink(),
      ),
    ),
  );
  // Роутер разбирает начальный URL и монтирует initial route
  // не в том же кадре, что `pumpWidget`.
  await tester.pump();

  return router;
}

/// Проход S0: две отметки и «Принять и продолжить». После него старт решает
/// заново и уводит на список дел — так согласие появляется у тестов, которым
/// нужен экран дальше дисклеймера.
///
/// Зовётся, когда S0 уже на экране: переход старта отыгрывает вызывающий.
///
/// Строки берутся из словаря, а не литералами: тексты дисклеймера ещё
/// поменяются (⏳ Q25), и тесты навигации падали бы на «tap on a widget
/// that was not found».
Future<void> acceptDisclaimer(WidgetTester tester) async {
  final AppLocalizations locale = AppLocalizations.of(
    tester.element(find.byType(DisclaimerScreen)),
  );

  await tester.tap(find.text(locale.authDisclaimerCheckLawyer));
  await tester.tap(find.text(locale.authDisclaimerCheckAdult));
  await tester.pump();
  await tester.tap(find.text(locale.authDisclaimerAccept));
  await tester.pumpAndSettle();
}

/// Имена роутов в текущем стеке — читаемее, чем сравнение объектов.
List<String?> stackOf(RootStackRouter router) =>
    router.stack.map((route) => route.name).toList(growable: false);

/// Имена шагов во вложенном стеке анкеты; анкеты нет — пусто.
List<String?> intakeStackOf(RootStackRouter router) =>
    router
        .innerRouterOf<StackRouter>(IntakeFlowRoute.name)
        ?.stack
        .map((route) => route.name)
        .toList(growable: false) ??
    const <String?>[];
