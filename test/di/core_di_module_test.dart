import 'package:alimentgo/config/auth_config.dart';
import 'package:alimentgo/config/server_presets.dart';
import 'package:alimentgo/di/core_di_module.dart';
import 'package:auth/auth.dart';
import 'package:case_data/case_data.dart';
import 'package:cases/cases.dart';
import 'package:common_base/di.dart';
import 'package:common_base/services.dart';
import 'package:common_base/storage.dart';
import 'package:common_base/utils.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:debug_service/debug_service.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intake/intake.dart';
import 'package:navigation/navigation.dart';
import 'package:network/network.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:situation/situation.dart';
import 'package:tokens/tokens.dart';
import 'package:turn/turn.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final getIt = GetIt.instance;

  Future<CoreDiModule> initCore({bool isDebugAvailable = false}) async {
    final module = CoreDiModule(
      talker: createAppTalker(isDebugAvailable: isDebugAvailable),
      isDebugAvailable: isDebugAvailable,
      restartApp: () async {},
    );
    await BaseDiModule.initDi(module);

    return module;
  }

  setUp(() => SharedPreferences.setMockInitialValues(<String, Object>{}));

  tearDown(() async {
    await BaseDiModule.resetDi();
    FlavorConfig.current = Flavor.dev;
  });

  group('CoreDiModule', () {
    // Обычный test(), не testWidgets: initDi ждёт async-синглтоны,
    // а FakeAsync без pump микротаски не крутит.
    test('все регистрации резолвятся после initDi', () async {
      await initCore();

      expect(getIt<Logger>(), isA<Logger>());
      expect(getIt<NetworkConfig>().baseUrl, appServerPresets.dev);
      expect(getIt<Dio>().options.baseUrl, appServerPresets.dev);
      expect(getIt<RestClientService>(), isA<RestClientService>());
      expect(getIt<LocalStorage>(), isA<LocalStorage>());
      expect(getIt<SecureStorage>(), isA<SecureStorage>());
      expect(getIt<FileStorage>(), isA<FileStorage>());
      expect(getIt<ShareService>(), isA<ShareService>());
      expect(getIt<UuidGenerator>().v4(), hasLength(36));
      expect(getIt<AppUrlLauncher>(), isA<AppUrlLauncher>());
      // Чистильщики локальных данных фич: их зовут конец сессии, выход
      // и удаление аккаунта, дебаг-сброс (D71). Состав — полный: забытое
      // хранилище — ПДн прошлого аккаунта у следующего человека.
      expect(getIt<List<LocalDataReset>>(), <Matcher>[
        isA<IntakeLocalReset>(),
        isA<SituationLocalReset>(),
        isA<TurnLocalReset>(),
        isA<CaseLocalReset>(),
        isA<CaseListCacheReset>(),
        isA<CasesLocalReset>(),
        isA<RegistrationDraftLocalReset>(),
      ]);
      expect(
        getIt<GlobalKey<NavigatorState>>(),
        isA<GlobalKey<NavigatorState>>(),
      );
      expect(getIt<AppRestarter>(), isA<AppRestarter>());
      expect(getIt<AuthConfig>(), appAuthConfig);
      // Модули tokens и navigation приезжают через dependencies core-модуля.
      expect(getIt<TokensService>(), isA<TokensService>());
      expect(getIt<RouterConfig<UrlState>>(), isA<RouterConfig<UrlState>>());
      // Регистрация есть — значит, её дал `NavigationDiModule`: в `tokens`
      // её больше нет. Какая именно реализация — за барелом навигации,
      // это проверяет `navigation/test/di/navigation_di_module_test.dart`.
      expect(getIt<SessionLifecycleService>(), isA<SessionLifecycleService>());
      // В dev-сборке без сохранённого выбора — встроенные моки.
      expect(getIt<MockDataPolicy>().isEnabled, isTrue);
    });

    test('отправка анкеты одна на приложение и слушает вход (D51)', () async {
      await initCore();

      final syncService = getIt<IntakeSyncService>();

      // Анкета, ситуация и перенос после входа делят один экземпляр —
      // одна отправка за раз.
      expect(identical(getIt<PendingCaseService>(), syncService), isTrue);
      expect(getIt<CaseRepository>(), isA<CaseRepository>());
      expect(getIt<TurnRepository>(), isA<TurnRepository>());
      expect(
        getIt<List<SessionOpenedListener>>(),
        contains(isA<IntakeSessionOpenedListener>()),
      );
    });

    test('Dio несёт AuthInterceptor и AcceptLanguageInterceptor', () async {
      await initCore();

      final interceptors = getIt<Dio>().interceptors;

      expect(interceptors, contains(getIt<AuthInterceptor>()));
      expect(interceptors, contains(getIt<AcceptLanguageInterceptor>()));
    });

    test('Accept-Language всегда ru', () async {
      await initCore();

      final options = RequestOptions(path: '/api/v1/cases');

      getIt<AcceptLanguageInterceptor>().onRequest(
        options,
        RequestInterceptorHandler(),
      );

      expect(options.headers[AcceptLanguageInterceptor.headerName], 'ru');
    });

    test('дебаг недоступен — ни инспектора, ни HTTP-лога в Dio', () async {
      await initCore();

      expect(getIt<HttpInspector>().dioInterceptor, isNull);
      expect(getIt<NetworkConfig>().isDebug, isFalse);
      expect(getIt<Dio>().interceptors.whereType<LogInterceptor>(), isEmpty);
    });

    test('дебаг доступен — интерцептор инспектора добавлен в Dio', () async {
      await initCore(isDebugAvailable: true);

      final interceptor = getIt<HttpInspector>().dioInterceptor;
      expect(interceptor, isNotNull);
      expect(getIt<Dio>().interceptors, contains(interceptor));
      expect(getIt<NetworkConfig>().isDebug, isTrue);
    });

    test('в dev-сборке baseUrl берётся из сохранённого конфига', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'debug_server_kind': 'custom',
        'debug_custom_base_url': 'http://10.0.2.2:8000',
      });

      await initCore(isDebugAvailable: true);

      expect(getIt<Dio>().options.baseUrl, 'http://10.0.2.2:8000');
    });

    test('prod-сборка игнорирует сохранённый конфиг дебага', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'debug_server_kind': 'custom',
        'debug_custom_base_url': 'http://10.0.2.2:8000',
      });
      FlavorConfig.current = Flavor.prod;

      await initCore();

      expect(getIt<Dio>().options.baseUrl, appServerPresets.prod);
      expect(getIt<MockDataPolicy>().isEnabled, isFalse);
    });
  });
}
