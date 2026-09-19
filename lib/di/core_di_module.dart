import 'package:alimentgo/core/debug_console_logger.dart';
import 'package:common_base/di.dart';
import 'package:common_base/localization.dart';
import 'package:common_base/services.dart';
import 'package:common_base/storage.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:network/network.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tokens/tokens.dart';

/// Core-модуль приложения: инфраструктура, общая для всех фич.
/// Регистрируется один раз в bootstrap через `BaseDiModule.initDi`.
/// Фичи сюда не добавляются — у каждой свой модуль в `modules/`;
/// общие для всего приложения модули приезжают через `dependencies`.
///
/// [apiBaseUrl] и [isLoggingEnabled] приходят из bootstrap параметрами,
/// а не читаются здесь из окружения — так модуль собирается в тесте.
class CoreDiModule extends BaseDiModule {
  CoreDiModule({required this.apiBaseUrl, required this.isLoggingEnabled})
    : super(dependencies: const [TokensDiModule()]);

  /// Адрес бэкенда (`--dart-define=API_BASE_URL`). Пока бэкенда нет — пусто.
  final String apiBaseUrl;

  /// Консольный лог: в bootstrap — `kDebugMode`.
  final bool isLoggingEnabled;

  @override
  void initModule(GetIt getIt) {
    getIt
      ///
      /// Infrastructure
      ..registerLazySingleton<Logger>(
        () => DebugConsoleLogger(isEnabled: isLoggingEnabled),
      )
      ..registerSingletonAsync<SharedPreferences>(SharedPreferences.getInstance)
      ..registerLazySingleton<FlutterSecureStorage>(
        () => const FlutterSecureStorage(),
      )
      ///
      /// Network
      ..registerLazySingleton<NetworkConfig>(
        () => NetworkConfig(baseUrl: apiBaseUrl),
      )
      // Язык у приложения один (D34) — заголовок всегда `ru`, резолв
      // системной локали не нужен.
      ..registerLazySingleton<AcceptLanguageInterceptor>(
        () => AcceptLanguageInterceptor(
          languageCode: () => AppLocale.fallback.languageCode,
        ),
      )
      ..registerLazySingleton<Dio>(
        () => createDio(
          getIt<NetworkConfig>(),
          interceptors: [
            getIt<AuthInterceptor>(),
            getIt<AcceptLanguageInterceptor>(),
          ],
        ),
      )
      ..registerLazySingleton<NetworkErrorHandler>(
        () => NetworkErrorHandlerImpl(getIt<Logger>()),
      )
      ..registerLazySingleton<RestClientService>(
        () => RestClientService(
          getIt<Dio>(),
          errorHandler: getIt<NetworkErrorHandler>(),
        ),
      )
      ///
      /// Storage
      ..registerSingletonWithDependencies<LocalStorage>(
        () => LocalStorageImpl(getIt<SharedPreferences>()),
        dependsOn: [SharedPreferences],
      )
      ..registerLazySingleton<SecureStorage>(
        () => SecureStorageImpl(getIt<FlutterSecureStorage>()),
      )
      ..registerLazySingleton<FileStorage>(() => const FileStorageImpl())
      ///
      /// Services
      ..registerLazySingleton<ShareService>(() => const SharePlusServiceImpl())
      ..registerLazySingleton<UuidGenerator>(() => const UuidGeneratorImpl())
      ..registerLazySingleton<AppUrlLauncher>(() => const AppUrlLauncherImpl());
  }
}
