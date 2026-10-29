import 'package:case_data/case_data.dart';
import 'package:common_base/di.dart';
import 'package:common_base/services.dart';
import 'package:common_base/storage.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigation/guards/auth_guard.dart';
import 'package:navigation/navigation.dart';
import 'package:navigation/routes/app_router.dart';
import 'package:navigation/services/session_expired_handler.dart';
import 'package:tokens/tokens.dart';

import '../support/pump_navigation.dart';

void main() {
  // `RootStackRouter.config()` строит провайдер маршрутной информации,
  // а тот требует WidgetsBinding — в чистом `test()` его иначе нет.
  TestWidgetsFlutterBinding.ensureInitialized();

  late MockTokensService tokensService;

  setUp(() async {
    tokensService = MockTokensService();

    await GetIt.instance.reset();
    BaseDiModule.resetLaunchedScopes();
    GetIt.instance
      ..registerLazySingleton<TokensService>(() => tokensService)
      ..registerLazySingleton<Logger>(MockLogger.new)
      // Список чистильщиков локальных данных собирает корень приложения;
      // навигации важно только, что он резолвится.
      ..registerLazySingleton<List<LocalDataReset>>(() => const [])
      ..registerLazySingleton<SessionAccountService>(_NoopAccounts.new)
      // Кэш списка дел стирается на 401 сразу (D70) — его сброс из case_data.
      ..registerLazySingleton<CaseListCacheReset>(
        () => CaseListCacheReset(
          secureStorage: _NoopSecureStorage(),
          logger: MockLogger(),
        ),
      )
      // Наблюдатель отметок «открыто» строится вместе с конфигом (D68).
      ..registerLazySingleton<CaseVisitService>(_NoopVisits.new)
      ..registerLazySingleton<GlobalKey<NavigatorState>>(
        GlobalKey<NavigatorState>.new,
      );
    await BaseDiModule.initDi(const NavigationDiModule());
  });

  group('NavigationDiModule', () {
    test('конфиг роутера строится один раз', () {
      expect(
        GetIt.instance<RouterConfig<UrlState>>(),
        same(GetIt.instance<RouterConfig<UrlState>>()),
      );
    });

    test('роутер получает общий с дебагом navigatorKey', () {
      expect(
        GetIt.instance<AppRouter>().navigatorKey,
        same(GetIt.instance<GlobalKey<NavigatorState>>()),
      );
    });

    test('гвард в графе — тот же экземпляр, что в контейнере', () {
      expect(
        GetIt.instance<AppRouter>().authGuard,
        same(GetIt.instance<AuthGuard>()),
      );
    });

    test('истёкшую сессию обрабатывает навигация, а не заглушка tokens', () {
      expect(
        GetIt.instance<SessionLifecycleService>(),
        isA<SessionExpiredHandler>(),
      );
    });

    test('на сбросе DI роутер закрывается, а не уходит в GC', () async {
      final router = GetIt.instance<AppRouter>();

      await BaseDiModule.resetDi();

      // ChangeNotifier после dispose бросает на любой подписке — этим
      // и проверяем, что диспоузер отработал (рестарт из дебаг-меню).
      expect(() => router.addListener(() {}), throwsFlutterError);
    });
  });
}

class _NoopVisits implements CaseVisitService {
  @override
  Future<void> markOpened(String caseId) async {}

  @override
  Future<Map<String, DateTime>> lastOpened() async => const {};

  @override
  Future<void> retainOnly(Set<String> caseIds) async {}

  @override
  Future<void> markTransferred(String caseId) async {}

  @override
  Future<Set<String>> transferred() async => const {};

  @override
  Future<void> clearTransferred(String caseId) async {}

  @override
  Future<void> forget(String caseId) async {}
}

class _NoopAccounts implements SessionAccountService {
  @override
  Future<String?> markExpired() async => null;

  @override
  Future<ExpiredSession?> pendingExpired() async => null;

  @override
  Future<PreviousSession> settle(String email) async => PreviousSession.none;

  @override
  Future<String?> currentEmail() async => null;

  @override
  Future<void> forget() async {}
}

class _NoopSecureStorage implements SecureStorage {
  @override
  Future<String?> getValue(StorageKey key) async => null;

  @override
  Future<void> setValue(StorageKey key, String value) async {}

  @override
  Future<void> deleteValue(StorageKey key) async {}
}
