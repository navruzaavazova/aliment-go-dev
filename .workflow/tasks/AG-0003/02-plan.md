# План реализации — AG-0003

## Подход
Переносим из `../olamiz` 1:1 и снизу вверх: `core_contracts` → `network` → `common_base` → `modules/tokens`.
После каждого пакета — его `analyze` и `test`, потом точечная чистка olamiz-специфики. Переписывать
с нуля не стали: код olamiz уже прошёл отбор из homecreditbank (D31), его тесты — готовая страховка.
Корень собираем в самом конце: `workspace:`, скрипты melos, bootstrap.

Решения, согласованные на планировании (в анализе их не было):
1. **`analyze:l10n` проверяет свежесть генерации**, а не сверку ru/uz: при одном словаре сверять нечего,
   перенос `check_l10n` как есть — мёртвый код (D34). Скрипт генерирует l10n во временную папку
   и сравнивает с закоммиченным `generated/`. Ловит забытый `melos run l10n` при «генерации в git» (D34).
   Git-диф не используем — репозиторий не инициализирован.
2. **`AppDateFormat` — локальная зона устройства** (`toLocal()`), без пакета `timezone` и фиксированного
   офсета: в РФ 11 поясов, пользователь ждёт своё время, календарные даты (ISO-дата без времени) от сдвига
   не страдают. Уходят `tashkentOffset`, `toTashkentWallClock` и форматтеры под кит olamiz
   (`dayMonth`, `monthYear`, `weekdayShort`); остаются `date`, `time`, `dateTime`.
3. **`NetworkConfig.baseUrl` — из `--dart-define=API_BASE_URL`**, по умолчанию пусто: бэкенда нет,
   пресетов серверов olamiz (`server_presets`, `ServerEnvironmentResolver`) нет. Имя define — как в CLAUDE.md.
4. **ARB — три ключа:** `commonRetry`, `commonNoConnection`, `commonSomethingWentWrong`. Демо-ключи
   `commonGreeting` и `commonDaysCount` не берём; тест плюрализации уходит вместе с ними, тексты не сочиняем.
5. **Сервисы `common_base` переносим целиком** (share_plus, url_launcher, path_provider, uuid): понадобятся
   на S9, цена — нативные плагины уже сейчас, поэтому обязательна проверка сборкой (шаг 9).

## Шаги
1. **`packages/core_contracts`** — копия olamiz (`lib/`, `test/`, `pubspec.yaml`, `analysis_options.yaml`,
   `README.md`), без `*.iml`. Правки: комментарий `Logger` («`debug_service` пишет в Talker») → «реализация
   в приложении, сейчас — консольный логгер в debug». Проверка: `fvm dart analyze --fatal-infos` и
   `fvm dart test` в пакете.
2. **`packages/network`** — копия olamiz. Проверка та же. Логирование в `NetworkErrorHandlerImpl`
   просмотреть: пишет тип ошибки, статус, метод и путь — тела и заголовков быть не должно.
3. **`packages/common_base`** — копия olamiz, затем:
   - `description` без «ru/uz» и «токенов дизайн-системы»;
   - `lib/localization/app_uz.arb` и `generated/app_localizations_uz.dart` удалить; `app_ru.arb` — только
     три ключа из «Подход» п. 4 с `description`; перегенерировать `fvm flutter gen-l10n` в пакете;
   - `AppLocale` оставить как есть (`supported` = `[ru]` из генерации), комментарии про `uz_Cyrl` убрать;
   - `AppDateFormat` — по «Подход» п. 2; doc-комментарий объясняет выбор локальной зоны;
   - `FlavorConfig`, `MockDataPolicy`, DI, bloc, storage, сервисы, утилиты — без изменений кода;
   - тесты: `localization_extension_test` — только ru (`commonRetry`, `commonNoConnection`,
     `commonSomethingWentWrong`), без uz и plural; `app_locale_test` — любая локаль → `ru`;
     `app_date_format_test` — переписать под локальную зону: входные `DateTime` строить локальными
     (`DateTime(2026, 9, 4, 18, 30)`) и UTC-моментом с проверкой через `toLocal()`, чтобы тест не зависел
     от TZ машины; остальные тесты — как есть.
   Проверка: `fvm dart analyze --fatal-infos` и `fvm flutter test` в пакете.
4. **`modules/tokens`** — копия olamiz вместе с `*.g.dart`. Правки: `TokensUrls` — ссылка на
   `docs/api/openapi.yaml` (`/api/v1/auth/refresh`, `proposed`) вместо «OZ-0003»; комментарий
   `LoggingSessionLifecycleService` — «до решения Q10». Проверить, что обработка 401 refresh
   (`refresh_invalid`) чистит storage и вызывает `onSessionExpired` — тест в `tokens_service_impl_test`
   уже есть, убедиться, что он проходит, не дописывать. `fvm dart run melos run gen` не должен дать дифа
   в `*.g.dart`. Проверка: analyze + `fvm flutter test` в модуле.
5. **Корневой `pubspec.yaml`:**
   - `workspace:` — 4 пакета; в `dependencies` — path на них + `shared_preferences 2.5.5`,
     `flutter_secure_storage 11.0.0` (как в olamiz, нужны `CoreDiModule`); в `dev_dependencies` —
     `mocktail 1.0.5` (тест DI);
   - `test` = `test:dart && test:flutter && fvm flutter test`; `analyze:dcl` — `lib test packages modules`;
     `analyze` += `analyze:l10n`; оба `TODO(AG-0003)` снять;
   - `analyze:l10n`: `run: fvm dart tool/check_l10n.dart` (именно `dart <файл>`, не `dart run` — иначе
     «Running build hooks» в stderr красит прогон, см. olamiz);
   - `fvm dart run melos bootstrap`, `pubspec.lock` пересобран, пины разрезолвились точно.
6. **`analysis_options.yaml`** — вернуть из olamiz только исключения, которым теперь есть что исключать:
   `list-all-equatable-fields.exclude: **/core_contracts/lib/src/failures/app_failure.dart` (с комментарием)
   и `no-empty-block.exclude: **/common_base/lib/src/di/base_di_module.dart`. Исключения кита, каталога,
   `NoopHttpInspector` не возвращать.
7. **`tool/check_l10n.dart`** — свой, по «Подход» п. 1: находит пакеты с `l10n.yaml` в `packages/`,
   `modules/`; для каждого — `fvm flutter gen-l10n --output-dir <tmp>` из папки пакета, побайтовое
   сравнение с `output-dir` из `l10n.yaml` (лишние, отсутствующие, отличающиеся файлы); падает с exit 1
   и списком расхождений и подсказкой `melos run l10n`. Не найдено ни одного `l10n.yaml` — тоже падение.
   Проверка: поменять текст в `app_ru.arb` без генерации → `analyze:l10n` красный; сгенерировать → зелёный.
8. **`lib/` — composition root:**
   - `lib/core/debug_console_logger.dart` — `DebugConsoleLogger implements Logger`, конструктор
     `({required bool isEnabled})`; при `isEnabled` пишет через `debugPrint` уровень, сообщение, `error`,
     `stackTrace`; иначе ничего. Bootstrap передаёт `kDebugMode`. Doc-комментарий: не логировать токены
     и ПДн (запреты 2, 8) — ответственность вызывающего.
   - `lib/di/core_di_module.dart` — `CoreDiModule extends BaseDiModule`, `dependencies: [TokensDiModule()]`.
     Регистрации — по olamiz без дебага, навигации, каталога, темы, рестарта, `AuthConfig`:
     `Logger`, `SharedPreferences` (async), `FlutterSecureStorage`, `NetworkConfig(baseUrl: API_BASE_URL,
     isDebug: kDebugMode)`, `AcceptLanguageInterceptor(languageCode: () => AppLocale.fallback.languageCode)`,
     `Dio` (`createDio` + `[AuthInterceptor, AcceptLanguageInterceptor]`), `NetworkErrorHandler`,
     `RestClientService`, `LocalStorage`, `SecureStorage`, `FileStorage`, `ShareService`, `UuidGenerator`,
     `AppUrlLauncher`. `API_BASE_URL` и `isDebug` — параметрами конструктора из bootstrap (тестируемо).
   - `lib/app_bootstrap.dart` — `AppBootstrap.start()`: `WidgetsFlutterBinding.ensureInitialized` →
     `FlavorConfig.current = FlavorConfig.resolve(define: FLAVOR, isReleaseMode: kReleaseMode)` →
     `AppDateFormat.ensureInitialized()` → `BaseDiModule.initDi(CoreDiModule(...))` → `Logger.info` старта
     (flavor, baseUrl) → `runApp(const AlimentgoApp())`. Ориентация, edge-to-edge, Talker, `restart()` —
     не переносим.
   - `lib/main.dart` → `Future<void> main() => AppBootstrap.start();`
   - `lib/alimentgo_app.dart` — `MaterialApp` с `AppLocalizations.localizationsDelegates`,
     `supportedLocales`, `localeListResolutionCallback: AppLocale.resolve`, `home: Scaffold()`.
   - Тесты: `test/widget_test.dart` — `Localizations.localeOf` = `ru`, словарь доступен
     (`context.locale.commonRetry`); `test/core/debug_console_logger_test.dart` — выключенный не пишет,
     включённый пишет (перехват `debugPrint`); `test/di/core_di_module_test.dart` — `initDi` на моках
     (`SharedPreferences.setMockInitialValues`), резолвятся `RestClientService`, `TokensService`, у `Dio`
     есть `AuthInterceptor` и `AcceptLanguageInterceptor`, `tearDown` → `resetDi`.
9. **Нативная сборка:** iOS deployment target 13.0 → 15.0 (`project.pbxproj` ×3, `Podfile`
   `platform :ios, '15.0'`, если появится). Проверка: `fvm flutter build apk --debug` и
   `fvm flutter build ios --debug --no-codesign` проходят; `fvm flutter run` поднимает пустой экран.
10. **Docs:**
    - `docs/followups.md` §1 — статус «закрыто AG-0003» (Q18 остаётся открытым, ссылка на §3);
    - `docs/install.md` — запуск с `FLAVOR` / `API_BASE_URL` на время до Q18; скрипты melos без сноски
      про урезки; `analyze:l10n` — «генерация совпадает с ARB»;
    - `CLAUDE.md`, «Режимы запуска» — пометка: до Q18 работает `FLAVOR=dev|prod`, `APP_MODE` и тест
      release+`preproject` не реализованы (followups §3). Раздел не переписываем — это целевое состояние;
    - `docs/decisions.md`: D34 — строка «`analyze:l10n` проверяет свежесть генерации»; новый D37 —
      «даты пользователю — в локальной зоне устройства» (почему не фиксированный офсет и не `timezone`);
    - grep по `docs/` на `check_l10n`, `Tashkent`, `uz` — поправить упоминания, если описывают alimentgo.
11. **Финальный прогон:** `fvm dart run melos run analyze`, `fvm dart run melos run test`,
    `fvm dart format --set-exit-if-changed .`.

## Затрагиваемые модули и файлы
- Новые: `packages/core_contracts/`, `packages/network/`, `packages/common_base/`, `modules/tokens/`,
  `tool/check_l10n.dart`, `lib/app_bootstrap.dart`, `lib/di/core_di_module.dart`,
  `lib/core/debug_console_logger.dart`, `test/core/…`, `test/di/…`
- Меняются: `pubspec.yaml`, `pubspec.lock`, `analysis_options.yaml`, `lib/main.dart`,
  `lib/alimentgo_app.dart`, `test/widget_test.dart`, `ios/Runner.xcodeproj/project.pbxproj` (+ `Podfile`)
- Docs: `docs/followups.md`, `docs/install.md`, `docs/decisions.md`, `CLAUDE.md`
- Источник: `../olamiz/packages/*`, `../olamiz/modules/tokens`, `../olamiz/lib/app_bootstrap.dart`,
  `../olamiz/lib/di/core_di_module.dart`

## Вне scope
- `APP_MODE`, сведение с `FLAVOR`, тест «`preproject` в release падает» — Q18, followups §3.
- `debug_service`: Talker, `Bloc.observer`, обработчики ошибок, HTTP-инспектор, смена сервера, прокси,
  `restart()`, дебаг-меню — Q21, followups §3.
- Навигация (`modules/navigation`), кит, тема, `analyze:ui` — followups §2, §5.
- Реализация `MockDataPolicy` — появится с первыми `Mock*`.
- Вход и реальный `SessionLifecycleService` — Q10. Остальные эндпоинты `openapi.yaml` (`draft`).
- Блокировка ориентации и edge-to-edge из olamiz — решение продукта olamiz, не наше.
- `contract/`, `alimony_core`, харнесс; модель задача не трогает.
- `git init` и коммиты — репозиторий не инициализирован; при инициализации — ветка `tech/AG-0003`,
  коммиты `[AG-0003] …`.

## Риски и запасные варианты
- **melos 8.6.0 глотает `NoPackageFoundScriptException` с exit 0** (AG-0002): проверять по логу, что
  `test:dart` прогнал `core_contracts` и `network`, `test:flutter` — `common_base` и `tokens`.
- **`gen-l10n --output-dir` с путём вне пакета** может не сработать или ругаться на `l10n.yaml`.
  Запасной вариант: сохранить копию `generated/`, сгенерировать на место, сравнить и вернуть копию
  в `finally`.
- **Нативные плагины и iOS 15.0** — если сборка упадёт на пине, сначала смотреть совместимость с olamiz
  (там те же пины собираются), не поднимать версии молча.
- **ПДн и токены в логах:** консольный логгер печатает `error.toString()`. Ревью: `DioException` не несёт
  тела и заголовков, `AuthInterceptor`/`TokensServiceImpl` не пишут токены (сейчас — путь и текст).
- **Расхождение с CLAUDE.md (`APP_MODE`)** — закрывается пометкой в шаге 10 и followups §3; ревьюер
  сверяет с ними, а не возвращает задачу.
- **Тест `AppDateFormat` зависит от TZ машины**, если строить входы неправильно — только локальные
  `DateTime` и сравнение с `toLocal()`, CI-проверка с `TZ=Asia/Vladivostok` вручную один раз.

## Критерии готовности
- `fvm dart run melos run analyze` — exit 0, все пять шагов (`dart`, `dcl` на `lib test packages modules`,
  `bloc`, `l10n`); контроль: ARB изменён без генерации → `analyze:l10n` красный.
- `fvm dart run melos run test` — exit 0, в логе видны тесты всех 4 пакетов и приложения.
- `fvm dart format --set-exit-if-changed .` — 0 changed; `melos run gen` не меняет `*.g.dart`.
- В репо нет `uz`, `Tashkent`, `kit*`/`auth*`/`catalog*` ключей, `*.iml` пакетов, `TODO(AG-0003)`.
- Зависимости строго вниз: `tokens` → `common_base` → `network` → `core_contracts`; `common_base` без фич.
- `fvm flutter run --dart-define=FLAVOR=dev` поднимает пустой `MaterialApp`, локаль `ru`; в консоли —
  строка старта с flavor и baseUrl, без токенов. APK и iOS (no-codesign) собираются.
- Docs обновлены по шагу 10, followups §1 закрыт.
