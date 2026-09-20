# Заметки разработки — AG-0003

## Что сделано
- **Шаг 1, `packages/core_contracts`** — копия olamiz без `*.iml`, `build/`, `.dart_tool/`. Комментарий
  `Logger`: реализация — консольный `DebugConsoleLogger`. Из README и library-doc убран «домен Olamiz»,
  из `extensions_test` — ссылка на OZ-0010.
- **Шаг 2, `packages/network`** — копия olamiz. **Убраны `LogInterceptor` и `NetworkConfig.isDebug`**
  (D38, см. «Отклонения»). `AcceptLanguageInterceptor`: doc «всегда `ru`», в тесте `uz` → `en`,
  пути `/catalog/*` → `/api/v1/cases*`. Комментарий `NetworkErrorHandlerImpl._logged` ссылается
  на запреты 2 и 8, упоминания HTTP-инспектора и дебаг-меню удалены.
- **Шаг 3, `packages/common_base`** — копия olamiz, затем:
  - `app_uz.arb` и `app_localizations_uz.dart` удалены, в `app_ru.arb` три ключа (`commonRetry`,
    `commonNoConnection`, `commonSomethingWentWrong`) с `description`, генерация пересобрана;
  - `AppDateFormat` показывает время в локальной зоне (`toLocal()`), остались `date`, `time`, `dateTime` (D37);
  - `AppLocale`: код не менялся, из комментариев убран `uz`;
  - README и `description` — без uz, дизайн-системы и Olamiz, граф зависимостей записан верно;
  - тесты локализации переписаны под ru, в тесте `local_storage_impl_test` строка `'olamiz'` → `'alimentgo'`.
- **Шаг 4, `modules/tokens`** — копия olamiz вместе с `*.g.dart`. Ссылки на контракт в `TokensUrls`
  и в обоих DTO ведут на `docs/api/openapi.yaml` (`proposed`). Комментарий `LoggingSessionLifecycleService`:
  «до решения Q10». Тест `401 от refresh: clear + onSessionExpired + rethrow` на месте и проходит.
- **Шаг 5, корневой `pubspec.yaml`**:
  - в `workspace:` четыре пакета, на них path-зависимости;
  - зависимости `shared_preferences 2.5.5` и `flutter_secure_storage 11.0.0`, dev-зависимость `mocktail 1.0.5`;
  - `test` = `test:dart && test:flutter && fvm flutter test`, `analyze:dcl` на `lib test packages modules`;
  - в `analyze` добавлен `analyze:l10n`, оба `TODO(AG-0003)` сняты.
- **Шаг 6, `analysis_options.yaml`** — исключения `list-all-equatable-fields` (`app_failure.dart`)
  и `no-empty-block` (`base_di_module.dart`), с комментариями.
- **Шаг 7, `tool/check_l10n.dart`** — проверяет, что закоммиченная генерация совпадает с ARB, во всех
  пакетах с `l10n.yaml`.
- **Шаг 8, composition root**:
  - `lib/core/debug_console_logger.dart`;
  - `lib/di/core_di_module.dart`: `apiBaseUrl` и `isLoggingEnabled` передаются параметрами, `TokensDiModule` подключён как зависимость;
  - `lib/app_bootstrap.dart`, `lib/main.dart`, `lib/alimentgo_app.dart`;
  - тесты: `test/widget_test.dart`, `test/core/debug_console_logger_test.dart`, `test/di/core_di_module_test.dart`.
- **Шаг 9, нативная часть** — iOS deployment target 15.0 (три места в `project.pbxproj`). Android:
  `compileSdk = 37` (см. «Отклонения»).
- **Шаг 10, docs**:
  - `followups.md` §1 закрыт;
  - `install.md`: запуск с `FLAVOR`/`API_BASE_URL`, `analyze:l10n`, граф зависимостей, сноска про урезки удалена;
  - `CLAUDE.md`: пометка про `FLAVOR` до Q18, граф зависимостей, состояние репозитория, `/auth/refresh` — `proposed`;
  - `decisions.md`: дополнен D34, новые D37 и D38;
  - `codestyle_and_instruments.md`: `analyze:l10n` и D37;
  - `.workflow/roles/_project.md`: граф зависимостей.
- **Шаг 11** — финальный прогон, см. «Проверка».

## Отклонения от плана
| Пункт плана | Что сделано вместо | Почему |
|---|---|---|
| Шаг 2: `network` как есть; шаг 8: `NetworkConfig(isDebug: kDebugMode)` | `LogInterceptor` и `isDebug` удалены из пакета, есть тест «HTTP-логгера нет», решение D38 | `LogInterceptor` пишет `Authorization: Bearer …` и тела (refresh-токен, дальше `facts`). Это нарушает запреты 2 и 8 даже в debug. Вариант согласован с пользователем |
| Шаг 7: `gen-l10n --output-dir <tmp>` | Запасной вариант из плана: сохранить копию `generated/` → сгенерировать на место → сравнить → вернуть копию в `finally` | Если рядом `l10n.yaml`, `gen-l10n` игнорирует флаги командной строки |
| Шаг 6 в конце | Исключения добавлены ещё на шаге 1 | Без них `core_contracts` не проходил analyze |
| Шаг 9: только iOS | Ещё `compileSdk = 37` в `android/app/build.gradle.kts`, как в olamiz | `flutter_secure_storage 11` требует SDK 37. Gradle, AGP и Kotlin не поднимались |
| Шаг 9: `Podfile`, «если появится» | Не появился | iOS собирается через SPM, как в olamiz |
| Чистка olamiz: `TokensUrls` и `Logger` | Шире: README пакетов, комментарии DTO, `uz` в тесте `AcceptLanguageInterceptor`, строки в тестах | Критерий готовности «в репо нет uz/olamiz-специфики» |
| Цепочка «`tokens` → `common_base` → `network` → `core_contracts`» | Граф: `network` и `common_base` → `core_contracts`, `tokens` → все три; формулировка поправлена в CLAUDE.md, install.md и `_project.md` | В olamiz `common_base` не зависит от `network`. Код не менялся, согласовано |
| Шаг 10: D37 | Ещё D38 (HTTP-логгер) | Следствие первой строки таблицы |

## Ключевые решения
- **`check_l10n` меняет рабочее дерево на время проверки.** Если процесс прервать, в `generated/`
  останется свежая генерация, а не мусор. Так что худший случай — актуальные файлы.
- **Порядок аргументов `Process.runSync` вынесен в константу `_genL10nArgs`**: форматтер и
  `prefer-trailing-comma` иначе спорят о переносе.
- **`AcceptLanguageInterceptor` получает `AppLocale.fallback`**, а не резолв системной локали,
  как в olamiz: язык один.
- **`CoreDiModule` не читает `String.fromEnvironment`**: значения передаёт bootstrap, так модуль тестируется.
- **`DebugConsoleLogger` ничего не фильтрует.** Ответственность за содержимое лога — на вызывающем,
  это записано в doc-комментарии.

## Затронутые файлы
- Новые:
  - пакеты `packages/core_contracts/`, `packages/network/`, `packages/common_base/`, `modules/tokens/`;
  - `tool/check_l10n.dart`;
  - `lib/app_bootstrap.dart`, `lib/di/core_di_module.dart`, `lib/core/debug_console_logger.dart`;
  - `test/core/debug_console_logger_test.dart`, `test/di/core_di_module_test.dart`.
- Изменены:
  - `pubspec.yaml`, `pubspec.lock`, `analysis_options.yaml`;
  - `lib/main.dart`, `lib/alimentgo_app.dart`, `test/widget_test.dart`;
  - `ios/Runner.xcodeproj/project.pbxproj`, `android/app/build.gradle.kts`.
- Docs: `CLAUDE.md`, `docs/install.md`, `docs/followups.md`, `docs/decisions.md`,
  `docs/code_rules/codestyle_and_instruments.md`, `.workflow/roles/_project.md`.

## Проверка
- **`fvm dart run melos run analyze`** — exit 0. Шаги `analyze:dart`, `analyze:dcl` (`lib test packages modules`),
  `analyze:bloc`, `analyze:l10n` прошли без замечаний.
- **`fvm dart run melos run test`** — exit 0, 187 тестов: `core_contracts` 30, `network` 62, `common_base` 54,
  `tokens` 33, приложение 8. `NoPackageFoundScriptException` в логе нет, все пакеты действительно запускались.
- **Формат и генерация** — `fvm dart format --set-exit-if-changed .` не нашёл изменений; `build_runner build`
  в `tokens` даёт `*.g.dart` побайтно как в репо.
- **`analyze:l10n` на ошибке** — ARB изменён без генерации → exit 1 со списком устаревших файлов.
  После прогона `generated/` восстановлен.
- **`app_date_format_test` в чужих часовых поясах** — проходит при `TZ=Asia/Vladivostok` и `TZ=America/Los_Angeles`.
- **Сборки** — `fvm flutter build apk --debug` и `fvm flutter build ios --debug --no-codesign` проходят.
- **На устройстве** — `fvm flutter run --dart-define=FLAVOR=dev` на симуляторе iPhone 16 Pro (iOS 18.6):
  пустой `MaterialApp`, в логе `[INFO] Старт: flavor=dev, baseUrl=`, токенов в логе нет.
  **Не прогонялось:** Android-эмулятор и устройство (APK только собран), release-сборка, `FLAVOR=prod`,
  реальный запрос с 401 и refresh (бэкенда нет; покрыто unit-тестами `tokens`).
- **Харнесс** — не нужен: задача не трогает модель, промпт, валидатор и контракт хода.

## Ревьюверу смотреть особо
- **ПДн и токены в логах.** `DebugConsoleLogger` печатает `error.toString()`. Проверены все вызовы логгера
  в `tokens` и `NetworkErrorHandlerImpl`: пишут путь, тип ошибки и статус, токенов и тел нет.
  Каждый новый вызов логгера — пункт ревью.
- **`tool/check_l10n.dart`** — перезапись `generated/` на время проверки и восстановление в `finally`.
- **Расхождение с CLAUDE.md по `APP_MODE`.** Сделано осознанно (анализ, решение пользователя):
  в «Режимах запуска» стоит пометка, техдолг — `followups.md` §3, вопрос — Q18.
- **D38** — изменение пакета относительно olamiz. В olamiz тот же `LogInterceptor` остаётся.

## Известные ограничения / TODO
- **Q18** — `APP_MODE` не введён, теста «release с `preproject` падает на старте» нет (`followups.md` §3).
- **Урезанный bootstrap** — без Talker, `Bloc.observer`, обработчиков ошибок, `restart()`, прокси
  и дебаг-меню. Вернутся с `debug_service` после Q21 (`followups.md` §3).
- **Android toolchain** — при сборке Flutter предупреждает, что скоро перестанет поддерживать Gradle 8.14,
  AGP 8.11.1 и Kotlin 2.2.20. В olamiz уже стоят 9.3.1 / 9.1.0 / 2.4.0 — нужна отдельная задача.
- **`melos bootstrap` генерирует `melos_*.iml` в пакетах.** Они в `.gitignore`, в git не попадут.
- **`/api/v1/auth/refresh` ждёт подтверждения бэкендом** (`proposed` → `confirmed`).
- **Git не инициализирован** — коммитов по шагам нет. При инициализации: ветка `tech/AG-0003`, коммиты `[AG-0003] …`.

## Исправления по ревью/тестам (итерация 1)

По `04-review.md`: исправлены все три замечания — одно важное и два незначительных.

- **`AuthToken.toString` не раскрывает токены** (важное). В `modules/tokens/lib/domain/entities/auth_token.dart`
  переопределён `toString`: `AuthToken(access: ***, refresh: ***)`, отсутствующий токен — `-`.
  Equatable в debug больше не печатает JWT. В `test/domain/entities/auth_token_test.dart` два теста:
  значения в строку не попадают; пустое поле выводится прочерком. DTO `RefreshTokenRequest` и `RefreshTokenResponse`
  не трогал: они не `Equatable`, их `toString` — стандартный `Instance of '…'`, токенов не выводит.
- **`operationId: refreshTokens`** у `POST /api/v1/auth/refresh` в `docs/api/openapi.yaml` (незначительное).
  Стоит после `x-status`, как в остальных операциях; теперь `operationId` есть у всех 16.
- **Уточнение к «Ключевым решениям» про `check_l10n`** (незначительное; код не менялся, как предложил ревьюер).
  Фраза «худший случай — актуальные файлы» неточна. При Ctrl+C (SIGINT) Dart не выполняет `finally`.
  Если прервать скрипт между `output.deleteSync` и `_copy(backup, output)`, папка `generated/` пропадёт,
  и сборка будет падать, пока не запустить `fvm dart run melos run l10n`. Окно — миллисекунды, чинится
  одной командой. При прерывании в любой другой момент в `generated/` останется либо закоммиченная,
  либо свежая генерация.

**Проверка:**
- `fvm dart run melos run analyze` — exit 0: No issues / 0 issues, генерация l10n совпадает с ARB.
- `fvm dart run melos run test` — exit 0, 189 тестов: `core_contracts` 30, `network` 62, `tokens` 35 (+2),
  `common_base` 54, приложение 8.
- `fvm dart format --set-exit-if-changed .` — 0 изменений.
- На устройстве повторно не запускал: правки не затрагивают старт и UI.
