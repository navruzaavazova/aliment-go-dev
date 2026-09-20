# План реализации — AG-0004

## Подход
Переносим `modules/debug_service` из olamiz почти без правок: Flutter тот же (3.47.2), зависимости
модуля (`common_base`, `core_contracts`, `network`) в alimentgo уже есть вместе со всем, что ему нужно
(`MockDataPolicy`, `AppUrlLauncher`, `FlavorConfig`, `LocalStorage`), `auto_route` модуль не использует —
дебаг-экран открывается `MaterialPageRoute` через `navigatorKey`. Обвязку в приложении восстанавливаем
по `olamiz/lib/app_bootstrap.dart` и `lib/di/core_di_module.dart`, выкидывая olamiz-специфику.

Спорные места решены «как в olamiz» (решение владельца на стадии плана):

| Вопрос | Решение | Комментарий |
|---|---|---|
| `navigatorKey` без `modules/navigation` (followups §2 не сделан) | `GlobalKey<NavigatorState>` — синглтон в `CoreDiModule`, как в olamiz; передаётся в `MaterialApp(navigatorKey:)`, оверлей — через `MaterialApp.builder` | В olamiz ключ сидит в конфиге роутера; с модулем навигации переедет туда. Ждать §2 — блокировать задачу без причины |
| Строки дебаг-экрана | **Не в ARB — хардкод, как в olamiz.** Так уже записано в `docs/code_rules/codestyle_and_instruments.md` («Что не локализуется»: строки дебаг-инструментов и `_StartupFailedScreen`) | **Отклонение от `01-analysis.md`** (там — ARB). Источник истины — `docs/`, он совпадает с olamiz; анализ этим планом перекрыт |
| `_StartupFailedScreen` в `AppRoot` | Хардкод, как в olamiz (рисуется выше `MaterialApp`) | То же правило code_rules |
| `LogInterceptor` / `NetworkConfig.isDebug` (D38) | **Возвращаем, как в olamiz**: `isDebug = isDebugAvailable`, `LogInterceptor` с `developer.log(name: 'network')` | D38 отменял его только до Q21 («Почему» D38). D39 закрывает Q21 — D38 пересматривается целиком. `developer.log` пишет в DevTools, не в logcat |
| `TalkerBlocObserver` full data | `printEventFullData/printStateFullData: false`, как в olamiz | «Без маскирования» ≠ «полные стейты»: выключено ради читаемости ленты. Маскирования нет нигде |
| Секция «Данные», `useMocks = true` по умолчанию | Как в olamiz; потребителей `MockDataPolicy` пока нет | Пересечение с `APP_MODE=mock` дописать в Q18 |

Не переносим из olamiz: портрет/edge-to-edge в bootstrap, `AppThemeBloc` и тему, `StartWarmup`,
`AuthConfig`, пункт «Галерея UI Kit» (`_debugEntries` не создаём — список пунктов пуст),
исключения анализатора под `ui_kit`/`catalog`.

## Шаги

Ветка `tech/AG-0004`. Коммиты — по шагам, префикс `[AG-0004]`. Контракт не трогаем.

1. **Модуль и workspace.**
   - Скопировать `olamiz/modules/debug_service` → `modules/debug_service` **без** `build/`,
     `test/**/failures/`, `*.iml`.
   - Корневой `pubspec.yaml`: `modules/debug_service` в `workspace:` и в `dependencies` (path).
     Пины модуля как в olamiz: `talker`/`talker_bloc_logger`/`talker_flutter` 5.1.20, `flutter_alice` 2.0.1,
     `equatable` 2.1.0; dev — `bloc_test` 10.0.0, `mocktail` 1.0.5.
   - `fvm flutter pub get` в корне; сверить в `pubspec.lock` резолв транзитивных с olamiz
     (расхождение — разобраться, не поднимать пины молча).
   - Поиск по модулю: `olamiz`, `Olz`, `OZ-` — заменить/убрать упоминания (доккомменты, TODO).
   - Проверка: `fvm flutter test` в `modules/debug_service` — тесты и golden-снимки olamiz зелёные как есть
     (шрифты и Flutter те же; если снимки разъедутся — `--update-goldens` и глазами сверить diff).

2. **Анализатор.** `analysis_options.yaml`: вернуть исключение `**/debug_service/lib/data/network/noop_http_inspector.dart`
   для правила пустых тел (как в olamiz, строки ~227–232) и поправить комментарий над ним.

3. **`network`: вернуть HTTP-лог (D39 вместо D38).** Из olamiz 1:1: `NetworkConfig.isDebug` (default `false`),
   в `createDio` — `if (config.isDebug) LogInterceptor(requestBody: true, responseBody: true, logPrint: _log)`
   с `developer.log`. Тест фабрики — как в olamiz (`packages/network/test`), если там есть; иначе — два кейса:
   `isDebug` → логгер последним, иначе — нет.

4. **Конфиг приложения** (из olamiz, адаптировать):
   - `lib/config/server_presets.dart` — `appServerPresets`: dev `https://dev.api.alimentgo.example`,
     prod `https://api.alimentgo.example`; `TODO(AG-0004)`-комментарий: заглушки RFC 2606 до бэкенда.
   - `lib/core/app_restarter_impl.dart` — как в olamiz (чистит `TokensService`, логирует, `restartApp`).

5. **`CoreDiModule`** (`lib/di/core_di_module.dart`) по образцу olamiz:
   - конструктор `({required Talker talker, required bool isDebugAvailable, required Future<void> Function() restartApp})`;
     параметры `apiBaseUrl` и `isLoggingEnabled` уходят;
   - `dependencies`: `DebugDiModule(talker:, presets: appServerPresets, isDebugAvailable:)`, `TokensDiModule()`;
   - регистрация `Logger` (`DebugConsoleLogger`) удаляется — `Logger` теперь из `DebugDiModule` (`TalkerAppLogger`);
   - `GlobalKey<NavigatorState>`, `AppRestarter` → `AppRestarterImpl`;
   - `NetworkConfig(baseUrl: getIt<ServerEnvironmentResolver>().resolveBaseUrl(), isDebug: isDebugAvailable)`;
   - в `Dio`: `?getIt<HttpInspector>().dioInterceptor` после `AcceptLanguageInterceptor`;
   - `AcceptLanguageInterceptor` оставить как в alimentgo (всегда `ru`, D34).

6. **`API_BASE_URL`.** В olamiz его нет — адрес только из пресетов/дебаг-меню. Решение: убрать
   `--dart-define=API_BASE_URL` из bootstrap, адрес — `ServerEnvironmentResolver` (пресет флейвора или выбор QA).
   Поправить упоминания: CLAUDE.md («До решения Q18 работает `FLAVOR` … и `API_BASE_URL`», пример `APP_MODE=prod`
   оставить — это целевое состояние), `docs/install.md`.

7. **`AppBootstrap`** (`lib/app_bootstrap.dart`) по olamiz: флейвор → `DebugAvailability.resolve` →
   `createAppTalker` + `attachTalkerErrorHandlers` + `Bloc.observer` (если дебаг) → `AppDateFormat` → `_initDi`
   (DI, чтение `DebugConfigStorage` только при дебаге, `ProxyHttpOverrides.apply`, `_logStartup`) → `runApp`.
   `restart()` с `AppRoot(key: UniqueKey())` — 1:1. `_buildApp()`: `AlimentgoApp(navigatorKey:, builder: isDebugAvailable
   ? (ctx, child) => DebugOverlay(navigatorKey:, child:) : null)`. Доккоммент про «минимальный AG-0003» убрать.

8. **`AlimentgoApp`** (`lib/alimentgo_app.dart`): параметры `navigatorKey` и `builder` (`TransitionBuilder?`),
   `debugShowCheckedModeBanner: false`, `home` пока пустой `Scaffold`. `AppRoot` и `_StartupFailedScreen` — из olamiz;
   вместо `OlzColors`/`OlzTypography` — стандартные `Colors.white` / `Colors.black87` и дефолтный `TextStyle` (кита нет, D23/D30).

9. **Удалить** `lib/core/debug_console_logger.dart`; доккоммент `packages/core_contracts/lib/src/logging/logger.dart` —
   вернуть формулировку olamiz (реализация — `debug_service`, Talker).

10. **Тесты приложения.**
    - `test/core/app_restarter_impl_test.dart` — из olamiz (очистка токенов, рестарт при сбое очистки).
    - `test/widget_test.dart` / существующие тесты `AlimentgoApp` и `CoreDiModule` — обновить под новые конструкторы.
    - Тест `AppRoot`: `data` → приложение, `error` → экран сбоя (если в olamiz нет — добавить, два кейса).

11. **Документация.**
    - `docs/decisions.md`: **D39** — дебаг-инструменты без маскирования за гейтом `DebugAvailability`
      (debug + release `dev`), в prod их нет; share/экспорт оставлен; `LogInterceptor` возвращён; внешних приёмников
      логов нет. D38 — пометка «пересмотрено D39». Шапка реестра: D1–D39.
    - `docs/open-questions.md`: Q21 → ✅ (D39); в Q18 дописать: `MockDataPolicy`/секция «Данные» и `APP_MODE=mock`
      сводятся вместе.
    - `CLAUDE.md`: запреты 2 и 8 — уточнить, что они про модель, внешние приёмники и prod, а дебаг-инструменты
      на устройстве за гейтом — D39; строку Q21 из таблицы убрать; в «Структуре» — `modules/debug_service`;
      «Режимы запуска» — без `API_BASE_URL` до бэкенда; фраза «Инфраструктурные модули olamiz … дебаг-инструменты — Q21» — поправить.
    - `docs/followups.md`: §3 → «Закрыто AG-0004 (D39)», открытым остаётся Q18 (`APP_MODE`, тест «`preproject`
      в release падает»); §5 — пункт «Галерея кита в дебаг-меню через `DebugMenuEntry`».
    - `docs/install.md`: раздел «Flavors и дебаг-инструменты» из olamiz, без Mockoon (в alimentgo его нет).
    - `.workflow/roles/_project.md` — если упоминает Q21/дебаг, сверить.

12. **Прогон.** `fvm dart run melos run analyze`, `fvm dart run melos run test`; сборки `fvm flutter build apk --debug`
    и `--release --dart-define=FLAVOR=dev` / без define (prod); iOS — `fvm flutter build ios --no-codesign`.

## Затрагиваемые модули и файлы
- новое: `modules/debug_service/**`, `lib/config/server_presets.dart`, `lib/core/app_restarter_impl.dart`,
  `test/core/app_restarter_impl_test.dart`
- правка: `pubspec.yaml`, `pubspec.lock`, `analysis_options.yaml`, `lib/app_bootstrap.dart`, `lib/alimentgo_app.dart`,
  `lib/di/core_di_module.dart`, `packages/network/lib/src/{network_config,dio_factory}.dart` (+ тест),
  `packages/core_contracts/lib/src/logging/logger.dart`, тесты приложения
- удаление: `lib/core/debug_console_logger.dart`
- доки: `CLAUDE.md`, `docs/decisions.md`, `docs/open-questions.md`, `docs/followups.md`, `docs/install.md`

## Вне scope
- Модуль навигации (followups §2): ключ навигатора живёт в `CoreDiModule`, переедет в роутер позже.
- Галерея кита и любые пункты `DebugMenuEntry` (followups §5).
- `APP_MODE`, тест «`preproject` в release падает», сведение моков с `APP_MODE` — Q18.
- Реальные адреса dev/prod — когда появится бэкенд.
- Крашлитика/аналитика/внешние приёмники логов (`TalkerObserver` не подключаем).
- Локализация строк дебаг-экрана (см. «Подход»).
- Модель, `contract/`, `alimony_core`, харнесс — задача модели не касается.

## Риски и запасные варианты
- **`flutter_alice` 2.0.1 малоподдерживаемый.** В olamiz собирается на том же Flutter 3.47.2 — риск низкий.
  Если `pub get`/сборка упадут на alimentgo — стоп и вопрос владельцу (форк или другой инспектор), без молчаливой замены.
- **ПДн и `YC_API_KEY` в Alice/Talker в QA-сборке `dev`** и уход с устройства через share — принято (D39).
  Смягчение: prod-гейт покрыт тестами `DebugAvailability`, в prod — `NoopHttpInspector`, `isDebug = false`.
- **Golden-снимки** могут разъехаться из-за окружения — перегенерировать и проверить diff глазами.
- **Отклонение от анализа по ARB** — если владелец всё же захочет ARB, это ~18 ключей `debug*` в `app_ru.arb`,
  отдельный шаг без влияния на остальное.
- **Смена сигнатуры `CoreDiModule`** ломает тесты приложения — правятся в шаге 10.

## Критерии готовности
- Debug и release `FLAVOR=dev`: на экране кнопка оверлея → дебаг-экран: лента Talker, Alice (запросы видны
  целиком), «Сервер» (dev/prod/custom, текущий адрес), «Прокси», «Данные»; «Применить и перезапустить»
  перезапускает приложение, в ленте — новая строка «Старт: … baseUrl=…».
- Невалидный custom-URL / адрес прокси → кнопка «Применить» недоступна.
- Release без define (prod): кнопки нет, `HttpInspector` — noop, `LogInterceptor` не добавлен, сохранённый конфиг не читается.
- Секции «ИНСТРУМЕНТЫ» нет (пунктов нет).
- `DebugConsoleLogger` удалён, `Logger` — Talker.
- `fvm dart run melos run analyze` и `fvm dart run melos run test` зелёные; тесты модуля и golden-снимки перенесены
  и проходят; есть тест `AppRestarterImpl`.
- Доки: D39 записан, D38 помечен, Q21 ✅, followups §3 закрыт, §5 дополнен, CLAUDE.md и install.md согласованы с кодом.
