# Ревью — AG-0003

## Вердикт
Нужны исправления. Критичных замечаний нет. Мержить после маскировки `AuthToken.toString`,
остальное — незначительное, на усмотрение разработчика.

## Замечания
### Критичные (блокируют)
Нет.

### Важные
- [x] `modules/tokens/lib/domain/entities/auth_token.dart:7` — `AuthToken extends Equatable` без своего
  `toString`. В debug Equatable печатает все поля, поэтому `'$token'` выводит оба JWT целиком.
  Сейчас `AuthToken` никто не логирует, но `DebugConsoleLogger` ничего не фильтрует. Когда стреляет:
  первый же `logger.debug('…$token')`, сообщение mocktail в упавшем тесте или вернувшийся
  `Bloc.observer` со state, где лежит токен, отправят refresh-токен в консоль (запреты 2 и 8; риск назван
  в `01-analysis.md`). Фикс: переопределить `toString` с маской (`AuthToken(access: ***, refresh: ***)`,
  для пустого токена — `-`) и добавить тест, что значения токенов в строку не попадают.

### Незначительные
- [x] `docs/api/openapi.yaml:71` — у `/api/v1/auth/refresh` нет `operationId`. Это единственная операция
  без него из 16. Для будущей генерации клиента и единообразия предлагаю `refreshTokens`.
- [x] `tool/check_l10n.dart:114-121` — в `03-dev-notes.md` («Ключевые решения») написано, что «худший случай —
  актуальные файлы». Это неточно: при Ctrl+C Dart не выполняет `finally`. Если прервать скрипт между
  `output.deleteSync` и `_copy(backup, output)`, папка `generated/` пропадёт, и сборка сломается
  до `melos run l10n`. Окно крошечное и лечится одной командой, код можно не трогать — поправить формулировку.

## Что проверено и ок
- `fvm dart run melos run analyze` — exit 0: `analyze:dart` No issues, `analyze:dcl` 0 issues (`lib test packages modules`),
  `analyze:bloc` ок, `analyze:l10n` — «генерация совпадает с ARB (1 пак.)».
- `fvm dart run melos run test` — exit 0, 187 тестов: `core_contracts` 30, `network` 62, `tokens` 33,
  `common_base` 54, приложение 8. Совпадает с dev-notes, `NoPackageFoundScriptException` в логе нет.
- `fvm dart format --set-exit-if-changed .` — 0 из 121 файла изменено.
- Перенос — `diff -ru` с `../olamiz` по всем четырём пакетам: отличия только осмысленные (uz/Tashkent/кит/OZ-ссылки,
  D37 `AppDateFormat` в локальной зоне, D38 без `LogInterceptor` и `isDebug`). `description` в pubspec и README пакетов почищены,
  `*.iml` не перенесены (`melos_*.iml` в `.gitignore`), `TODO(AG-0003)` нет.
- Логирование: прошёл все вызовы `Logger` в `network`, `tokens` и bootstrap. В логи попадают путь без query,
  тип ошибки, статус, flavor, baseUrl; токенов, заголовков и тел нет. `TokenPairStorage` хранит простые строки,
  JSON не разбирается, так что `FormatException` с куском токена возникнуть не может. Отсутствие HTTP-логгера
  закреплено тестами (`dio_factory_test`, `core_di_module_test`).
- Refresh: `RefreshTokenRequest`/`Response` совпадают с `TokenPair` и телом эндпоинта. 401 `refresh_invalid` →
  `UnauthorizedFailure` → очистка storage и `onSessionExpired` (есть тест). Сбои сети и 5xx токены не трогают.
  У refresh отдельный Dio без `AuthInterceptor`, зацикливания нет. Single-flight на параллельные 401 и guard
  по токену упавшего запроса перенесены вместе с тестами. Эндпоинт — `proposed`, писать код по нему можно (D36).
- DI: `CoreDiModule` получает `apiBaseUrl`/`isLoggingEnabled` параметрами и тестируется на моках. Контейнер вызывается
  только в `app_bootstrap.dart`. Цикл `Dio` ↔ `AuthInterceptor` разорван ленивым геттером. Зависимости
  идут строго вниз: `network`, `common_base` → `core_contracts`; `tokens` → все три; `common_base` без фич.
- Локализация: ARB — только ru и три общих ключа с `description`; `AppLocale` резолвит любую локаль в ru (есть тест
  на `en_US` в приложении); `Accept-Language` всегда `ru`.
- Расхождение с CLAUDE.md по `APP_MODE` (Q18) оформлено согласованно: пометка в «Режимах запуска», `install.md`,
  техдолг в `followups.md` §3. Нарушения запрета 1 по факту нет: вызова модели и ключа в коде ещё нет.
- Нативная часть: `IPHONEOS_DEPLOYMENT_TARGET = 15.0` во всех трёх местах; `compileSdk = 37` стоит с обоснованием,
  `minSdk`/`targetSdk` не менялись.
- Docs: D34 дополнен, записаны D37 и D38, `followups.md` §1 закрыт со ссылкой на §3.

## Тестировщику
- Запуск на Android-эмуляторе и устройстве: по dev-notes APK только собран, но не запускался. Пустой `MaterialApp`,
  локаль ru, строка старта в консоли.
- Release-сборка без `FLAVOR` → `prod`, в консоли нет логов `DebugConsoleLogger`. Отдельно — `FLAVOR=prod` в debug.
- В консоли при старте и в любых предупреждениях нет токенов (сейчас их неоткуда взять — проверить, что строка старта
  содержит только flavor и baseUrl).
- `compileSdk = 37`: на машинах разработчиков и в CI должна стоять платформа Android SDK 37, иначе сборка упадёт.
- iOS: запуск на реальном устройстве с iOS 15.x, если есть, — нижняя граница deployment target.

## Вне scope (на будущее)
- В bootstrap нет обработчиков ошибок (`FlutterError.onError`, `PlatformDispatcher.onError`). Если `initDi` упадёт,
  приложение зависнет на нативном сплеше без сообщения. Уже записано в `followups.md` §3 — вернётся с `debug_service`.
- На iOS Keychain переживает удаление приложения: после переустановки останутся старые токены. Станет актуально со входом (Q10).
- Android toolchain (Gradle 8.14, AGP 8.11.1, Kotlin 2.2.20) скоро перестанет поддерживаться Flutter — отдельная
  задача, в dev-notes отмечено.
