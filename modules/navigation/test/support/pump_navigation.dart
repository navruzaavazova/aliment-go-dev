import 'dart:typed_data';

import 'package:auth/auth.dart';
import 'package:auth/data/repository/consent_repository_impl.dart';
import 'package:auth/domain/entities/consent.dart';
import 'package:auto_route/auto_route.dart';
import 'package:case_data/case_data.dart';
import 'package:common_base/di.dart';
import 'package:common_base/localization.dart';
import 'package:common_base/services.dart';
import 'package:common_base/storage.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intake/intake.dart';
import 'package:mocktail/mocktail.dart';
import 'package:navigation/guards/auth_guard.dart';
import 'package:navigation/routes/app_router.dart';
import 'package:network/network.dart';
import 'package:reference/reference.dart';
import 'package:tokens/tokens.dart';
import 'package:ui_kit/ui_kit.dart';

class MockTokensService extends Mock implements TokensService {}

/// Сервер по умолчанию: S2 и S3 получают пустой список дел и «плана нет»
/// ([casesScreensGet]), остальное — «нет сети». Файлы, которым нужен
/// сервер, регистрируют свой.
class DefaultTestServer extends Fake implements RestClientService {
  @override
  Future<T> get<T>(
    String url, {
    Map<String, dynamic>? params,
    Options? options,
    CancelToken? cancelToken,
    DataParser<T>? parser,
  }) =>
      casesScreensGet(url, parser) ?? Future.error(const NoConnectionFailure());
}

/// Ответы списка дел S2 и плана S3 (AG-0029) для фейковых серверов тестов
/// навигации: дел нет, плана нет — тесты проверяют переходы, а не данные.
/// `null` — адрес не их.
Future<T>? casesScreensGet<T>(String url, DataParser<T>? parser) {
  if (url == '/api/v1/cases') {
    return Future.value(parser!.parse(<String, dynamic>{'items': <Object>[]}));
  }
  if (url.endsWith('/plan')) {
    return Future.error(
      const ServerFailure<ServerError>(
        statusCode: 404,
        model: ServerError(code: 'plan_not_found', message: 'No plan'),
      ),
    );
  }

  return null;
}

class MockAppUrlLauncher extends Mock implements AppUrlLauncher {}

class MockLogger extends Mock implements Logger {}

class MockFileDownloader extends Mock implements FileDownloader {}

class MockFileSaveService extends Mock implements FileSaveService {}

class MockFileOpenService extends Mock implements FileOpenService {}

/// «Поделиться» S9: переходы его не вызывают, удаление файлов — тишина.
class _NoopShareFileService implements ShareFileService {
  @override
  Future<void> share({
    required Uint8List bytes,
    required String fileName,
    Rect? origin,
  }) async {}

  @override
  Future<void> delete() async {}

  @override
  Future<void> purge() async {}
}

class _NoAppInfo implements AppInfoService {
  @override
  Future<AppInfo?> read() async => null;
}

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
/// скачивание и сохранение файлов,
/// конфиг, лог, хранилища, генератор id, сессию, домен дела с отправкой
/// анкеты и слушателей входа (D51). Всё моками и памятью — тесты навигации
/// проверяют переходы, а не запросы.
Future<void> setUpNavigationDi(TokensService tokensService) async {
  await GetIt.instance.reset();
  BaseDiModule.resetLaunchedScopes();

  GetIt.instance
    ..registerLazySingleton<TokensService>(() => tokensService)
    ..registerLazySingleton<RestClientService>(DefaultTestServer.new)
    ..registerLazySingleton<AppUrlLauncher>(MockAppUrlLauncher.new)
    // Скачивание документов с S8 (AG-0017): переходы его не вызывают.
    ..registerLazySingleton<FileDownloader>(MockFileDownloader.new)
    ..registerLazySingleton<FileSaveService>(MockFileSaveService.new)
    // PDF-инструкция шага (AG-0047, D83): адрес справочного файла и «Открыть»
    // — переходы их не вызывают.
    ..registerLazySingleton<NetworkConfig>(
      () => const NetworkConfig(baseUrl: 'https://test.local'),
    )
    ..registerLazySingleton<FileOpenService>(MockFileOpenService.new)
    ..registerLazySingleton<ZipService>(() => const ZipService())
    ..registerFactory<ShareFileService>(_NoopShareFileService.new)
    ..registerLazySingleton<Logger>(MockLogger.new)
    ..registerLazySingleton<LocalStorage>(_InMemoryLocalStorage.new)
    ..registerLazySingleton<SecureStorage>(_InMemorySecureStorage.new)
    // Ключ идемпотентности и метка установки черновика анкеты.
    ..registerLazySingleton<UuidGenerator>(() => const UuidGeneratorImpl())
    // Сверка входа после 401 (D70) — настоящая, на памяти: тесты входа
    // проверяют и возврат, и стирание.
    ..registerLazySingleton<SessionAccountService>(
      () => SessionAccountServiceImpl(
        storage: GetIt.instance<SecureStorage>(),
        localData: const <LocalDataReset>[],
        clock: const SystemAppClock(),
        logger: GetIt.instance<Logger>(),
      ),
    )
    // Что стирать при выходе и удалении аккаунта (D71) — переходам не важно.
    ..registerLazySingleton<List<LocalDataReset>>(
      () => const <LocalDataReset>[],
    )
    // Версия сборки в профиле — платформы в тестах нет.
    ..registerLazySingleton<AppInfoService>(_NoAppInfo.new)
    // Что стирать вместе с удалённым делом (AG-0031) — переходам не важно.
    ..registerLazySingleton<List<CaseLocalData>>(() => const <CaseLocalData>[])
    ..registerLazySingleton<List<SessionOpenedListener>>(
      () => <SessionOpenedListener>[
        IntakeSessionOpenedListener(
          syncService: GetIt.instance<IntakeSyncService>(),
        ),
      ],
    );

  // Как в корне приложения: домен дела, отправка анкеты и справочники —
  // на весь процесс.
  const CaseDiModule().init();
  const IntakeSharedDiModule().init();
  const ReferenceDiModule().init();
}

/// Согласие с текущей версией S0 уже принято — повторный запуск: старт
/// ведёт на список дел.
Future<void> seedConsent({int version = currentDisclaimerVersion}) =>
    ConsentRepositoryImpl(storage: GetIt.instance<LocalStorage>())
        .accept(Consent(version: version, acceptedAt: DateTime.utc(2026)));

/// Повторный запуск до списка дел: согласие уже есть, старт → S2.
Future<AppRouter> pumpToCases(
  WidgetTester tester, {
  bool disableAnimations = true,
}) async {
  await seedConsent();
  final router = await pumpNavigation(
    tester,
    disableAnimations: disableAnimations,
  );
  await tester.pumpAndSettle();

  return router;
}

/// «У меня уже есть аккаунт» на S2 — вход для гостя.
Future<void> openLoginFromCases(WidgetTester tester) async {
  await tester.tap(find.text('У меня уже есть аккаунт'));
  await tester.pumpAndSettle();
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

/// Проход S0: две отметки и «Принять и продолжить». Первое согласие ведёт
/// сразу в анкету, под ней список дел (D51).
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

/// Шаг анкеты на экране — по подзаголовку «Анкета · шаг N из M»: анкета
/// одним экраном (D55), шаг живёт в ней, а не в стеке роутов. Номер —
/// по полной ветке «Возбуждено» (D73). Анкеты на экране нет — `null`.
IntakeStep? intakeStepOf(WidgetTester tester) {
  final subtitle = find.textContaining(RegExp(r'^Анкета · шаг \d из \d$'));
  if (subtitle.evaluate().isEmpty) return null;

  final text = tester.widget<Text>(subtitle.first).data ?? '';
  final number = int.parse(RegExp(r'шаг (\d)').firstMatch(text)!.group(1)!);

  return IntakeStep.values[number - 1];
}
