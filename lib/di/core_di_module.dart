import 'package:alimentgo/config/contract_config.dart';
import 'package:alimentgo/config/server_presets.dart';
import 'package:alimentgo/core/app_restarter_impl.dart';
import 'package:app_update/app_update.dart';
import 'package:auth/auth.dart';
import 'package:case_data/case_data.dart';
import 'package:cases/cases.dart';
import 'package:common_base/di.dart';
import 'package:common_base/localization.dart';
import 'package:common_base/services.dart';
import 'package:common_base/storage.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:debug_service/debug_service.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:intake/intake.dart';
import 'package:navigation/navigation.dart';
import 'package:network/network.dart';
import 'package:reference/reference.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:situation/situation.dart';
import 'package:tokens/tokens.dart';
import 'package:turn/turn.dart';

/// Core-модуль приложения: инфраструктура, общая для всех фич.
/// Регистрируется один раз в bootstrap через `BaseDiModule.initDi`.
/// Фичи сюда не добавляются — у каждой свой модуль в `modules/`;
/// общие для всего приложения модули приезжают через `dependencies`.
///
/// `talker` и `isDebugAvailable` приходят из bootstrap: логгер живёт дольше
/// DI (переживает рестарт), а гейт дебага считается один раз на запуск.
/// `restartApp` — пересоздание корня приложения, владелец — bootstrap.
class CoreDiModule extends BaseDiModule {
  CoreDiModule({
    required Talker talker,
    required bool isDebugAvailable,
    required this._restartApp,
  }) : _isDebugAvailable = isDebugAvailable,
       super(
         dependencies: [
           DebugDiModule(
             talker: talker,
             presets: appServerPresets,
             isDebugAvailable: isDebugAvailable,
           ),
           const TokensDiModule(),
           // Домен дела и отправка анкеты — на весь процесс: анкета, перенос
           // после входа и S5 делят одну отправку за раз (D51).
           const CaseDiModule(),
           const IntakeSharedDiModule(),
           // Справочники — общие для S7 и S8 (D54).
           const ReferenceDiModule(),
           const NavigationDiModule(),
           // Блок обязательного обновления по `426` (D70).
           const AppUpdateDiModule(contractVersion: appContractVersion),
         ],
       );

  final bool _isDebugAvailable;
  final Future<void> Function() _restartApp;

  @override
  void initModule(GetIt getIt) {
    getIt
      ///
      /// Infrastructure
      ..registerSingletonAsync<SharedPreferences>(SharedPreferences.getInstance)
      ..registerLazySingleton<FlutterSecureStorage>(
        () => const FlutterSecureStorage(),
      )
      // Навигация вне контекста: дебаг-экран и HTTP-инспектор. Пересоздаётся
      // на рестарте вместе с деревом — GlobalKey нельзя делить между деревьями.
      // Тот же ключ уходит в `AppRouter`: граф роутов и дебаг стоят
      // на одном `Navigator` (D39).
      ..registerLazySingleton<GlobalKey<NavigatorState>>(
        GlobalKey<NavigatorState>.new,
      )
      ..registerLazySingleton<AppRestarter>(
        () => AppRestarterImpl(
          tokensService: getIt<TokensService>(),
          restartApp: _restartApp,
          logger: getIt<Logger>(),
        ),
      )
      ///
      /// Network
      ..registerLazySingleton<NetworkConfig>(
        // Адрес сервера — из дебаг-модуля: в prod это всегда пресет флейвора,
        // в dev — сохранённый выбор QA.
        () => NetworkConfig(
          baseUrl: getIt<ServerEnvironmentResolver>().resolveBaseUrl(),
          isDebug: _isDebugAvailable,
        ),
      )
      // Язык у приложения один (D34) — заголовок всегда `ru`, резолв
      // системной локали не нужен.
      ..registerLazySingleton<AcceptLanguageInterceptor>(
        () => AcceptLanguageInterceptor(
          languageCode: () => AppLocale.fallback.languageCode,
        ),
      )
      // Версия контракта — в каждый запрос к API, `426` поднимает блок
      // обновления (D70). Сигнал один на процесс: его делят основной `Dio`
      // и `Dio` refresh-токена.
      ..registerLazySingleton<UpgradeRequiredSignal>(UpgradeRequiredSignal.new)
      ..registerLazySingleton<ContractVersionInterceptor>(
        () => ContractVersionInterceptor(
          version: appContractVersion,
          signal: getIt<UpgradeRequiredSignal>(),
        ),
      )
      ..registerLazySingleton<Dio>(
        () => createDio(
          getIt<NetworkConfig>(),
          interceptors: [
            getIt<ContractVersionInterceptor>(),
            getIt<AuthInterceptor>(),
            getIt<AcceptLanguageInterceptor>(),
            // Демо-дела на Mockoon (AG-0059): в prod и без дебага ничего не ставит.
            getIt<DemoCasesInterceptor>(),
            ?getIt<HttpInspector>().dioInterceptor,
          ],
        ),
      )
      ..registerLazySingleton<NetworkErrorHandler>(
        () => NetworkErrorHandlerImpl(getIt<Logger>()),
      )
      // Файлы по подписанным ссылкам (D56): свой Dio без `AuthInterceptor`
      // и base URL — токен на хост хранилища не уходит; тела в лог не льём.
      ..registerLazySingleton<FileDownloader>(
        () => FileDownloader(
          createDio(
            NetworkConfig(baseUrl: '', isDebug: _isDebugAvailable),
            interceptors: [?getIt<HttpInspector>().dioInterceptor],
            logBodies: false,
          ),
          errorHandler: getIt<NetworkErrorHandler>(),
        ),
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
      // Фабрика: сервис помнит файл последнего «Поделиться» — свой у экрана.
      ..registerFactory<ShareFileService>(
        () => TempShareFileService(shareService: getIt<ShareService>()),
      )
      ..registerLazySingleton<FileSaveService>(FilePickerSaveService.new)
      // «Открыть» PDF-инструкции системным просмотром (AG-0047).
      ..registerLazySingleton<FileOpenService>(
        () => const OpenFilexFileOpenService(),
      )
      ..registerLazySingleton<ZipService>(() => const ZipService())
      ..registerLazySingleton<UuidGenerator>(() => const UuidGeneratorImpl())
      ..registerLazySingleton<AppUrlLauncher>(() => const AppUrlLauncherImpl())
      // Версия сборки для профиля S11 (D71).
      ..registerLazySingleton<AppInfoService>(
        () => PackageInfoAppInfoService(logger: getIt<Logger>()),
      )
      ///
      /// Local data
      // Что стирается, когда приложение забывает человека: конец сессии,
      // выход и удаление аккаунта (D71), сброс из дебаг-меню. Остаются
      // согласие S0, вердикт обновления, настройки дебага и справочники.
      // Список собирается здесь — навигация и дебаг знают интерфейс, а не фичи
      // (AG-0009).
      ..registerLazySingleton<List<LocalDataReset>>(
        () => [
          IntakeLocalReset(
            secureStorage: getIt<SecureStorage>(),
            localStorage: getIt<LocalStorage>(),
            uuid: getIt<UuidGenerator>(),
            logger: getIt<Logger>(),
          ),
          // Черновики S5 — текст ситуации, ПДн (AG-0011).
          SituationLocalReset(
            secureStorage: getIt<SecureStorage>(),
            localStorage: getIt<LocalStorage>(),
            uuid: getIt<UuidGenerator>(),
            logger: getIt<Logger>(),
          ),
          // Черновик ответов S7 (AG-0014); поля работодателя — ПДн (D66).
          TurnLocalReset(
            localStorage: getIt<LocalStorage>(),
            secureStorage: getIt<SecureStorage>(),
            logger: getIt<Logger>(),
          ),
          // Отметки «последнее открытое» (D68).
          CaseLocalReset(
            localStorage: getIt<LocalStorage>(),
            logger: getIt<Logger>(),
          ),
          // Кэш списка дел — имя должника, своё название (Д-104, D70).
          getIt<CaseListCacheReset>(),
          // Свёрнутость «Завершённых» на S2 (D71).
          CasesLocalReset(localStorage: getIt<LocalStorage>()),
          // Черновик регистрации — почта (D71).
          RegistrationDraftLocalReset(secureStorage: getIt<SecureStorage>()),
        ],
      )
      // Что стирается вместе с удалённым делом (AG-0031): черновик анкеты
      // с его `case_id`, черновик S5, отметки «открыто» и гостевая пометка.
      // Черновик ответов S7 — один на устройство и без `case_id`: его
      // перезапишет следующий раунд вопросов или сотрёт сброс (D70).
      ..registerLazySingleton<List<CaseLocalData>>(
        () => [
          getIt<LocalIntakeDraftService>(),
          getIt<CaseVisitService>(),
          SituationCaseLocalData(
            secureStorage: getIt<SecureStorage>(),
            localStorage: getIt<LocalStorage>(),
            uuid: getIt<UuidGenerator>(),
            logger: getIt<Logger>(),
          ),
        ],
      )
      // Кому сообщить о входе: анкета гостя уходит на сервер (D51).
      ..registerLazySingleton<List<SessionOpenedListener>>(
        () => [
          IntakeSessionOpenedListener(syncService: getIt<IntakeSyncService>()),
        ],
      );
  }
}
