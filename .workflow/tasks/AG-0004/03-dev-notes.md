# Заметки разработки — AG-0004

Ветка `tech/AG-0004` от `main` (`3b4fc2c` — базовый коммит состояния после AG-0003).
Коммиты: `10ebaf4` модуль → `2641190` network → `1e2dc62` обвязка в приложении → `6d895e1` доки.
Diff для ревью: `git diff main..tech/AG-0004`.

## Что сделано
- **Шаг 1.** `modules/debug_service` перенесён из olamiz 1:1, без `build/`, `*.iml` и `failures/`. Модуль добавлен в `workspace:` и `dependencies` корневого `pubspec.yaml`. Резолв новых пакетов в `pubspec.lock` совпадает с olamiz: `talker*` 5.1.20, `flutter_alice` 2.0.1, транзитивные `group_button` 5.3.4, `overlay_support` 2.1.0, `rxdart` 0.28.0. Тесты модуля прошли как есть (75/75), после этого адреса `*.olamiz.uz` в тестах заменены на `*.alimentgo.example`, `'Olamiz'` — на `'Alimentgo'`.
- **Шаг 2.** `analysis_options.yaml`: исключение `no-empty-block` для `noop_http_inspector.dart`.
- **Шаг 3.** `network`: `NetworkConfig.isDebug` и `LogInterceptor` (через `developer.log`) — 1:1 из olamiz, `dio_factory_test` тоже 1:1. Кейс «без `isDebug` логгера нет» в нём есть.
- **Шаг 4.** `lib/config/server_presets.dart` (заглушки `.example`, `TODO(AG-0004)`), `lib/core/app_restarter_impl.dart` — из olamiz.
- **Шаг 5.** `CoreDiModule`: конструктор `talker / isDebugAvailable / restartApp`, `DebugDiModule` в `dependencies`, `GlobalKey<NavigatorState>`, `AppRestarter`, `NetworkConfig` от `ServerEnvironmentResolver`, `?HttpInspector.dioInterceptor` в Dio. `AcceptLanguageInterceptor` оставлен как в alimentgo (всегда `ru`, D34).
- **Шаг 6.** `API_BASE_URL` убран из bootstrap, адрес берётся из пресета или из дебаг-меню. Правки в CLAUDE.md и install.md. Целевые упоминания `APP_MODE=prod --dart-define=API_BASE_URL` в CLAUDE.md, install.md и openapi.yaml (D17) не трогал.
- **Шаг 7.** `AppBootstrap` по olamiz: `DebugAvailability`, Talker, обработчики ошибок, `Bloc.observer`, `restart()`, прокси, `_logStartup`, `DebugOverlay` через `builder` без `entries`.
- **Шаг 8.** В `AlimentgoApp` добавлены параметры `navigatorKey` и `builder`, `debugShowCheckedModeBanner: false`. `AppRoot` и `_StartupFailedScreen` — на стандартных `Colors`/`TextStyle`.
- **Шаг 9.** `DebugConsoleLogger` удалён вместе с тестом. Доккоммент `Logger` в `core_contracts` вернул к формулировке olamiz.
- **Шаг 10.** Тесты приложения: `app_restarter_impl_test` (из olamiz), `core_di_module_test` (регистрации, дебаг-гейт в Dio, сохранённый конфиг в dev, prod его игнорирует), `widget_test` (+ `navigatorKey`, `builder`, `AppRoot`: успех и сбой).
- **Шаг 11.** Доки:
  - записано D39, D38 помечен «пересмотрено D39», шапка реестра D1–D39;
  - Q21 ✅ D39, в Q18 дописано про `MockDataPolicy`;
  - followups: §1 и §3 закрыты, в §5 — пункт про галерею кита в дебаг-меню;
  - CLAUDE.md: запреты 2 и 8, структура, режимы запуска, таблица Q;
  - install.md — раздел «Flavors и дебаг-инструменты»; navigation.md — ссылка на D39 вместо Q21.
- **Шаг 12.** Прогон и сборки — см. «Проверка».

## Отклонения от плана
| Пункт плана | Что сделано вместо | Почему |
|---|---|---|
| Git: ветка и коммиты по шагам | Сначала `git init`, базовый коммит на `main`, потом `tech/AG-0004` | Репозитория не было, так согласовали с владельцем. Удалённого репозитория нет |
| — (нет в плане) | В `.gitignore` добавлены `build/` и `**/test/**/failures/` из olamiz | Без них в базовый коммит попадали `packages/*/build` и `modules/*/build` |
| Шаг 1: снимки «как есть» | Golden-снимки `debug_view_*` перегенерированы | Адреса `.example` длиннее и переносятся на вторую строку; старые и новые снимки сверил глазами, другой разницы нет |
| Шаг 9 | Удалён и `test/core/debug_console_logger_test.dart` | В плане не был указан, а без удалённого класса тест не компилируется |
| — (нет в плане) | Доккоммент `NetworkErrorHandlerImpl._logged` переписан | Старый ссылался на запреты 2 и 8 («тела и заголовки не пишем никогда»), после D39 это неверно. Поведение не менялось: тел нет, query отрезается |

## Ключевые решения
- **Запреты 2 и 8 в CLAUDE.md.** Теперь они про модель, внешние приёмники логов, журнал ходов и prod. Дебаг-инструменты на устройстве за гейтом показывают всё без маскирования, маскирование — по желанию позже (решение владельца, D39).
- **Пунктов меню нет.** `DebugOverlay` вызывается без `entries`, поэтому секции «ИНСТРУМЕНТЫ» нет. Первый пункт — галерея кита (followups §5).
- **`TalkerBlocObserver`** настроен как в olamiz: полные данные событий и стейтов выключены ради читаемости ленты. Это не маскирование.
- **`navigatorKey` пока в `CoreDiModule`.** С модулем навигации (followups §2) переедет в конфиг роутера.

## Затронутые файлы
- новое:
  - `modules/debug_service/**`
  - `lib/config/server_presets.dart`
  - `lib/core/app_restarter_impl.dart`
  - `test/core/app_restarter_impl_test.dart`
- правка:
  - корень: `.gitignore`, `pubspec.yaml`, `pubspec.lock`, `analysis_options.yaml`
  - приложение: `lib/app_bootstrap.dart`, `lib/alimentgo_app.dart`, `lib/di/core_di_module.dart`, `test/widget_test.dart`, `test/di/core_di_module_test.dart`
  - `packages/network`: `lib/src/{network_config,dio_factory,network_error_handler_impl}.dart`, `test/dio_factory_test.dart`
  - `packages/core_contracts/lib/src/logging/logger.dart`
- удалено: `lib/core/debug_console_logger.dart`, `test/core/debug_console_logger_test.dart`
- доки:
  - `CLAUDE.md`
  - `docs/decisions.md`, `docs/open-questions.md`, `docs/followups.md`, `docs/install.md`
  - `docs/code_rules/navigation.md`

## Проверка
- analyze / test:
  - `fvm dart run melos run analyze` — без замечаний, exit 0;
  - `fvm dart run melos run test` — все тесты проходят, по пакетам:

    | Пакет | Тестов |
    |---|---|
    | core_contracts | 30 |
    | network | 61 |
    | tokens | 35 |
    | common_base | 54 |
    | debug_service | 75 |
    | приложение | 15 |
  - в stderr `melos test` есть предупреждение Flutter про `uses-material-design` у `tokens` и `debug_service` — на результат не влияет, у `tokens` оно было и раньше.
- Сборки собираются:
  - `fvm flutter build apk --debug`;
  - `apk --release --dart-define=FLAVOR=dev`;
  - `apk --release` без define (prod);
  - `fvm flutter build ios --no-codesign`.
- **На устройстве: не прогонялось** — это блокер для тестировщика. Нужно проверить:
  - debug и release `FLAVOR=dev`: кнопка оверлея, лента, Alice (запросы на `.example` падают сетевой ошибкой — это ожидаемо), смена сервера на custom, прокси, «Применить и перезапустить», строка «Старт: …» в ленте после рестарта;
  - release prod: кнопки нет.
  `APP_MODE` не введён (Q18), режим — `FLAVOR`.
- Харнесс: не нужен — задача не трогает модель, промпт, валидатор и контракт.

## Ревьюверу смотреть особо
- Формулировки запретов 2 и 8 в `CLAUDE.md` и текст D39 — это смягчение продуктового запрета, сверить с решением владельца.
- `AppBootstrap.restart()` и `AppRoot` — логика рестарта. На устройстве не проверена, в тестах покрыта только часть с `AppRoot`.
- `CoreDiModule`: порядок интерцепторов (`Auth` → `AcceptLanguage` → инспектор → `LogInterceptor` последним из `createDio`).
- Golden-снимки `modules/debug_service/test/presentation/screen/goldens/*` перегенерированы (см. «Отклонения»).

## Известные ограничения / TODO
- Пресеты серверов — заглушки `.example` (`TODO(AG-0004)` в `server_presets.dart`). Заменить, когда появится бэкенд.
- В QA-сборке `dev` ПДн и `YC_API_KEY` видны в Alice и Talker и уходят через share — риск принят (D39).
- Q18 открыт: `APP_MODE`, тест «`preproject` в release падает», сведение секции «Данные» (`useMocks = true` по умолчанию в dev) с `APP_MODE=mock`. Потребителей `MockDataPolicy` пока нет.
- Строки дебаг-экрана — хардкод, как в olamiz и `code_rules/codestyle_and_instruments.md`, решение плана. Встроенный UI Talker и Alice — на английском.
- `.workflow/roles/_project.md` всё ещё говорит «репозиторий — голый `flutter create`». Устарело, но к задаче не относится, не правил.

## Исправления по ревью/тестам (итерация 1)

Коммит `2ea16c1`. Все 6 замечаний `04-review.md` исправлены.

- **Важное, ключ модели и запрет 1.** Решение владельца: запрет 1 не ослабляется. Ключ бывает только в debug-сборке `preproject`, в release-сборке его нет ни в каком флейворе, в QA (release `dev`) тоже. В D39 добавлен пункт об этом. Риск D39 сужен до ПДн. В `install.md` та же формулировка. Там же, в D39, записано: внешний приёмник подключается только с фильтрацией ПДн.
  `01-analysis.md` («Риски») не правил: это артефакт стадии аналитика. Актуальная формулировка — в D39.
- **Важное, `app_talker.dart`.** Доккомментарий к `observer` переписан. Вместо «крэш-провайдер (AppMetrica) поверх ленты» теперь сказано, что внешний приёмник подключается только с фильтрацией ПДн (запрет 2, D39). В `lib` модуля больше нет упоминаний olamiz и AppMetrica.
- **Важное, `dio_factory_test`.** Сравнение индексов заменено на `containsAllInOrder([marker, isA<LogInterceptor>()])`. Это отступление от «1:1 из olamiz», проверка строже. Проверено мутацией: без `...interceptors` в `createDio` тест падает, после отката зелёный.
- **Незначительное, `followups.md` §3.** Блок «Что» помечен как исходная постановка (история): условие про ПДн пересмотрено D39.
- **Незначительное, D39 и стейты.** Формулировка приведена к коду: маскирования нет, а полные данные событий и стейтов в `TalkerBlocObserver` выключены ради читаемости ленты.
- **Незначительное, ссылки.** В `CLAUDE.md` («Режимы запуска») и в `install.md` («Целевое состояние: `APP_MODE`») ссылка на `followups.md` §3 заменена на ⏳ Q18.

Проверка:
- `fvm dart run melos run analyze` — exit 0;
- `fvm dart run melos run test` — все тесты проходят, счётчики те же: core_contracts 30, network 61, tokens 35, common_base 54, debug_service 75, приложение 15.

На устройстве по-прежнему не прогонялось — блокер для тестировщика остаётся, список проверок — в «Тестировщику» в `04-review.md`.
