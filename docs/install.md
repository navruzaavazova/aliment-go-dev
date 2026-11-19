# Инструкция по установке проекта

> **Целевое состояние.** FVM, melos и пакеты ядра на месте (AG-0002, AG-0003); `contract/`,
> `alimony_core`, фичи и харнесс появятся следующими задачами. Режим запуска до ⏳ Q18 —
> `FLAVOR`, а не `APP_MODE` (см. «Запуск приложения»).

## Что понадобится

- macOS или Linux, [Homebrew](https://brew.sh) (для macOS)
- [FVM](https://fvm.app) — менеджер версий Flutter
- IDE: Android Studio / IntelliJ IDEA или VS Code с плагинами Flutter и Dart
- Xcode (для сборок под iOS) и Android SDK (для сборок под Android)
- Для режима `preproject` и харнесса — ключ модели (`YC_FOLDER_ID`, `YC_API_KEY`) от владельца
  проекта (⏳ Q1). В файлах репозитория ключа нет и не будет — см. «Ключ модели» ниже.

## Установка Flutter через FVM

Версия Flutter зафиксирована в `.fvmrc` в корне репозитория — **системный Flutter на проекте
не используем**, все команды идут через `fvm`.

1. Установить FVM:

```
brew tap leoafarias/fvm
brew install fvm
```

Альтернативный способ, без Homebrew:

```
dart pub global activate fvm
```

2. Клонировать репозиторий и в его корне выполнить:

```
fvm install
```

Команда прочитает `.fvmrc` и поставит нужную версию Flutter SDK в `.fvm/`.

3. Указать в IDE путь до Flutter SDK, установленного FVM, — `<репозиторий>/.fvm/flutter_sdk`.
   Иначе IDE будет анализировать проект другой версией SDK, и подсказки разойдутся со сборкой.

4. Проверить, что всё встало:

```
fvm flutter --version
fvm flutter doctor
```

Дальше все флаттеровские команды выполняются с префиксом `fvm`: `fvm flutter pub get`,
`fvm flutter test`, `fvm flutter run`, `fvm dart test`.

## Раскладка репозитория: пакеты и модули

Приложение лежит в корне, код разложен по пакетам с зависимостями строго в одну сторону (D27):

```
alimentgo/
├── lib/                    # приложение: main.dart, app_bootstrap.dart, config/, di/
├── packages/               # инфраструктура — НЕ знает про домен
│   ├── core_contracts/     # чистый Dart: Result, иерархия AppFailure, UseCase, extensions, Logger
│   ├── network/            # чистый Dart: dio, RestClientService, парсеры, маппинг ошибок в AppFailure
│   └── common_base/        # Flutter: DI, base bloc, storage, сервисы, локализация (ARB)
├── modules/                # знают про домен: ядро, кит, навигация, фичи
│   ├── alimony_core/       # чистый Dart: модели контракта, Pseudonymizer, TurnValidator, ...
│   ├── navigation/         # граф маршрутов auto_route, врапперы, роутеры
│   └── <feature>/          # cases, intake, situation, turn, plan, documents, history
├── contract/               # JSON Schema + VERSION
├── rules/ catalog/ question_bank/   # материалы клиента по версиям
└── harness/                # Dart CLI: golden-кейсы против модели
```

`modules/*` → `common_base` и `network` → `core_contracts`; `common_base` от `network` не зависит.
Обратных зависимостей нет.
Критерий, куда класть пакет, — **знание о домене**, а не размер; правило **«`common_base`
не содержит фич»** — см. [architecture.md](code_rules/architecture.md).

## pub workspaces + melos

Зависимости резолвятся через **pub workspaces** (единый `pubspec.lock` и общий резолв версий
на весь репозиторий), а **melos** даёт скрипты и выполнение команд по всем пакетам сразу.
Это два слоя: workspaces — резолв зависимостей, melos — оркестрация.

Конфигурация melos живёт в секции `melos:` корневого `pubspec.yaml`; отдельного `melos.yaml`
нет. Там же `sdkPath: .fvm/flutter_sdk` — melos использует Flutter из FVM, а не из `PATH`.

melos объявлен в `dev_dependencies` корня, отдельно ставить его не обязательно:

```
fvm dart run melos <команда>
```

Для короткой формы `melos <команда>` поставить глобально (`dart pub global activate melos`,
`~/.pub-cache/bin` в `PATH`). Версия глобального melos должна совпадать с версией в `pubspec.yaml`.

### Bootstrap

После клонирования и после каждой смены ветки, затрагивающей зависимости:

```
fvm dart run melos bootstrap
```

Короткий алиас — `melos bs`. Запасной вариант без melos — `fvm flutter pub get` в корне:
workspaces резолвятся и без melos, он нужен только для скриптов.

### Структура workspace

Корневой `pubspec.yaml` объявляет участников workspace и подключает их как `path`-зависимости:

```yaml
name: alimentgo

workspace:
  - packages/core_contracts
  - packages/network
  - packages/common_base
  - modules/<module_name>
  - harness

dependencies:
  common_base:
    path: packages/common_base
```

Каждый пакет указывает, что резолвится в составе workspace, и подключает общий
`analysis_options.yaml` — своих правил анализа пакеты не заводят:

```yaml
# packages/<name>/pubspec.yaml
name: <name>

resolution: workspace
```

```yaml
# packages/<name>/analysis_options.yaml
include: ../../analysis_options.yaml
```

Версии зависимостей — **точные пины без `^`**: lock один на репозиторий, и у всех пакетов
одинаковые версии. `pub upgrade` не запускаем; бамп версии — осознанная правка pubspec.

### Новый модуль

Руками по образцу соседних пакетов (mason не используем — D32):

1. Папка в `modules/<name>` с `pubspec.yaml` (`resolution: workspace`) и `analysis_options.yaml`
   (`include: ../../analysis_options.yaml`).
2. Добавить путь в `workspace:` корневого `pubspec.yaml`.
3. Добавить `path:`-зависимость туда, где модуль используется (обычно — в корневое приложение
   и в `modules/navigation`, если у модуля есть экраны).
4. `fvm dart run melos bootstrap`.

### Скрипты melos

| Команда | Что делает |
|---|---|
| `melos run analyze` | статический анализ целиком: `analyze:dart` + `analyze:dcl` + `analyze:bloc` + `analyze:l10n` + `analyze:ui`; падает на любом info/warning |
| `melos run analyze:dart` | `fvm dart analyze --fatal-infos .` — analyzer + flutter_lints + правила dart_code_linter через плагин |
| `melos run analyze:dcl` | `dart_code_linter` CLI — метрики и правила |
| `melos run analyze:bloc` | `bloc lint .` — правила BLoC, запрет Cubit |
| `melos run analyze:l10n` | `tool/check_l10n.dart` — сгенерированная локализация совпадает с ARB (не забыт `melos run l10n`) |
| `melos run analyze:ui` | `tool/check_ui_kit.dart` — правило кита (D40): вне `ui_kit` и `debug_service` ни цвета, ни шрифта числом; `// alg-ignore: причина` |
| `melos run format` | `fvm dart format .` — весь workspace |
| `melos run test` | все тесты: чистые Dart-пакеты, Flutter-пакеты, приложение |
| `melos run test:dart` | `fvm dart test` только в пакетах без Flutter |
| `melos run test:flutter` | `fvm flutter test` только во Flutter-пакетах |
| `melos run gen` | `build_runner build` в пакетах, где `build_runner` в зависимостях |
| `melos run l10n` | `flutter gen-l10n` в пакетах с `l10n.yaml` — генерация ARB → Dart |

Проверка полноты словарей из olamiz (сверка ru/uz) здесь заменена проверкой свежести генерации:
язык один (D34). Правило кита — `analyze:ui` (`tool/check_ui_kit.dart`, D40): цвет и шрифт числом вне кита.

Корневое приложение не является пакетом workspace с точки зрения melos, поэтому в `test`
оно вызывается явно (`fvm flutter test` в корне).

Инструменты анализа (`dart_code_linter`, `bloc_lint`, `bloc_tools`) — dev-зависимости корня, ставятся
`melos bootstrap`, глобально ничего активировать не нужно. Первый `analyze:dart` после bootstrap
идёт заметно дольше — компилируется плагин анализатора. `flutter analyze` плагины не запускает —
пользуемся скриптами melos. После смены `analysis_options.yaml` в IDE перезапустить Dart Analysis
Server. Что за инструменты, severity и как подавлять — [codestyle_and_instruments.md](code_rules/codestyle_and_instruments.md#статический-анализ).

## Кодогенерация

`build_runner` (json_serializable, auto_route) подключается в пакетах по мере надобности;
`melos run gen` запускает генерацию только там, где он подключён. Под капотом:

```
fvm dart run build_runner build
```

Без `--delete-conflicting-outputs`: в `build_runner` 2.16 флаг удалён, старые выходы
чистятся сами, а лишний флаг красит зелёный прогон предупреждением.

Результат генерации коммитится в git (`app_router.gr.dart`, `*.g.dart` у DTO): сборка
на чистой машине не должна требовать прогона генератора.

Запускать после клонирования, смены ветки и правок моделей и роутера.
`toJson`/`fromJson` у DTO пишет только генератор — правило и параметры аннотации
в [codestyle_and_instruments.md](code_rules/codestyle_and_instruments.md#генераторы-кода).

Локализация генерируется отдельным скриптом — `build_runner` тут ни при чём:

```
fvm dart run melos run l10n
```

Ходит по пакетам с `l10n.yaml` (это `packages/common_base`) и обновляет
`lib/src/localization/generated/`. Результат **коммитится в git**, поэтому после клонирования
генерацию гнать не обязательно — только после правок ARB. Правила работы со словарём —
[codestyle_and_instruments.md](code_rules/codestyle_and_instruments.md#локализация).

## Запуск приложения

**Сейчас, до решения ⏳ Q18,** режим задаётся флейвором, как в olamiz.

### Flavors и дебаг-инструменты

Flavor задаётся через `--dart-define`, отдельных entry point'ов пока нет:

```
fvm flutter run --dart-define=FLAVOR=dev
fvm flutter build apk --release --dart-define=FLAVOR=dev    # сборка для QA
fvm flutter build apk --release                              # сборка для магазина
```

Без define флейвор берётся из режима сборки: release → `prod`, debug → `dev`
(`FlavorConfig.resolve` в `packages/common_base`).

**Адрес сервера** — пресет флейвора из `lib/config/server_presets.dart`; `API_BASE_URL` не нужен.
Бэкенда пока нет, пресеты — заглушки на зарезервированном домене `.example`: запросы на них
падают сетевой ошибкой, это ожидаемо. Свой адрес — в дебаг-меню, сервер `custom`.

**Дебаг-инструменты** (плавающая кнопка → логи, HTTP-инспектор, смена сервера,
встроенные моки, прокси) доступны при `kDebugMode || FLAVOR == dev` — гейт
`DebugAvailability.resolve`. В prod-сборке кнопки нет, `HttpOverrides.global` не ставится,
а сохранённые окружение и прокси игнорируются: адрес сервера всегда берётся из пресета
флейвора. Дебаг живёт в `modules/debug_service`, подключается в `lib/app_bootstrap.dart`.

Инспектор и лента показывают запросы, ответы и ошибки **без маскирования**, персональные данные
тоже (D39). Данные остаются на устройстве, пока их не отправили через share; QA-сборку `dev`
с реальными данными кейсов не раздавать шире команды. Ключ модели бывает только в debug-сборке
`preproject` (запрет 1), в QA-сборке его нет.

**Моки или сервер.** В dev фичи по умолчанию берут данные из встроенных моков
(фикстуры модуля) и в сеть не ходят. Переключатель «Встроенные моки» в секции
«ДАННЫЕ» дебаг-меню выключает их — фичи идут на сервер, выбранный выше. В prod встроенных
моков нет вовсе. Фичи спрашивают о моках интерфейс `MockDataPolicy` из `common_base`
и про дебаг-меню не знают. Как это сводится с `APP_MODE=mock` — ⏳ Q18.

Прокси на устройстве: включить в дебаг-меню, ввести `host:port` Charles, нажать
«Применить и перезапустить». Приложение перезапустится с чистой сессией — токены
чистятся, потому что смена сервера меняет и базу пользователей.

### Mockoon: вход без бэкенда

Бэкенда нет, поэтому вход (S0–S1, `modules/auth`) проверяется против Mockoon. Встроенных
моков у входа нет (D41): переключатель «Встроенные моки» на него не влияет, запросы всегда
идут на выбранный сервер. Окружение — `mockoon/alimentgo_mock.json`, порт **5054**
(5053 — у olamiz); в нём только эндпоинты `proposed` и `confirmed` из `docs/api/openapi.yaml` (D36).

1. Mockoon → Open environment → `mockoon/alimentgo_mock.json` → Start.
2. Телефон или эмулятор и мак — в одной сети. Приложение — debug-сборка `FLAVOR=dev`.
3. Дебаг-меню → сервер `custom` → `http://<IP мака>:5054` (эмулятор Android — `http://10.0.2.2:5054`)
   → «Применить и перезапустить».
4. «Сбросить сессию» в дебаг-меню (раздел «Инструменты») стирает согласие S0, черновик
   регистрации и токены и перезапускает приложение — снова S0.

HTTP без TLS Android пускает только в debug- и profile-сборках
(`android/app/src/{debug,profile}/res/xml/network_security_config.xml`). Release, в том числе
QA-сборка `dev`, к локальному Mockoon по HTTP не ходит — это осознанно; для неё то же окружение
поднято на Render по HTTPS (ниже, D57).
iOS: запрос на IP в локальной сети без исключений ATS на устройстве не проверен; не пройдёт —
`NSAllowsLocalNetworking` в `ios/Runner/Info.plist`.

**Сценарии — магическими значениями** (всё остальное — успех):

| Эндпоинт | Что ввести | Ответ |
|---|---|---|
| `register` (S1.2) | почта содержит `taken` | 409 `email_taken` |
| `register` (S1.2) | почта содержит `mailfail` | 503 `mail_unavailable` — письмо с кодом не ушло |
| `login` (S1.1) | пароль `wrong` | 400 `invalid_credentials` (S1.1-e) |
| `login` (S1.1) | почта содержит `unverified` | 403 `email_not_verified` → S1.3 |
| `login` (S1.1) | почта содержит `unverified` **и** `mailfail` | 503 `mail_unavailable` — код неподтверждённому не ушёл |
| `email/verify` (S1.3) | код `000000` / `111111` / `999999` | 400 `code_invalid` / 400 `code_expired` / 429 `code_locked` |
| `email/resend` (S1.3) | почта содержит `limit` | 429 `rate_limited` |
| `email/resend` (S1.3) | почта содержит `mailfail` | 503 `mail_unavailable` |
| `password/reset` (S1.5) | почта содержит `mailfail` / `limit` | 503 `mail_unavailable` (S1.5-err) / 429 `rate_limited` |
| `refresh` | — | 200; 401 `refresh_invalid` — флажок «по умолчанию» на этом ответе |
| `POST cases` (S4.1) | — | 201 с фактами из запроса; `case_id` всегда `0aa00009-0000-4000-8000-000000000001` |
| `PATCH cases/{case_id}/facts` (S4.1–S4.6) | `case_id` = `gone` | 404 `case_not_found` — дело удалено с другого устройства |
| `PATCH cases/{case_id}/facts` (S4.1–S4.6) | `case_id` = `invalid` | 422 `validation_error` |
| `POST cases/{case_id}/turns` (S5) | — | 202, `turn_id` всегда `0aa00011-0000-4000-8000-000000000001` |
| `POST cases/{case_id}/turns` (S5) | текст ситуации содержит `busy` | 409 `turn_in_progress` — у дела уже идёт ход `…0002`, S5 уходит на его поллинг |
| `POST cases/{case_id}/turns` (S5) | текст ситуации содержит `invalid` | 422 — общая ошибка на S5 |
| `POST cases/{case_id}/turns` (S5) | текст ситуации содержит `need_info` | ход `mock-need-info`: S6 → S7, раунд 1 (`q5_1`, `q7_2`, `q7_3`) |
| `POST cases/{case_id}/turns` (S7) | ответы на раунд 1 (первый — `q5_1`) | ход `mock-need-info-2`: S6 → S7, раунд 2 — `single` и три типа без поля |
| `POST cases/{case_id}/turns` (S7) | ответы на раунд 2 | ход `mock-ready` → план S8 |
| `POST cases/{case_id}/turns` (S5, AG-0027) | текст ситуации содержит `group2` | ход `mock-need-info-g2`: S6 → S7 группы 2 (D66) — работодатель (`q5_7`, поля), больничные и вычеты (`q5_9`, `q5_10`, «Да» раскрывает период годами), исключения правила 10 (`q5_13`, «Ничего из этого») |
| `POST cases/{case_id}/turns` (S7, AG-0027) | ответы на раунд 1 группы 2 (первый — `q5_7`) | ход `mock-need-info-g2-2`: S6 → S7, раунд 2 — вид пенсии, аренда, имущество в другом регионе; ответы на него — `mock-ready` |
| `POST cases/{case_id}/turns` (S5) | — (любой другой текст) | ход `mock-ready` → S8: план с документами, шаги «Шаг 1…N» подряд (D73), ветка «Пришла отписка или срок истёк» с «Пришёл ответ» по документу шага 1, строка «Нужны данные» и документ без шаблона |
| `POST cases/{case_id}/turns` (S5, AG-0034) | текст ситуации содержит `ready_steps` | ход `mock-ready-steps` → S8 шагами по порядку: заявление → ожидание «Ответ до» → ветка «Если пришла отписка…» (жалоба начальнику ОСП, «Пришёл ответ» — правка подачи `req_ip_status_info`, если она в деле, иначе S9) → ветка «Если начальник ОСП не ответил…» (ГУФССП, `depends_on_step: 3`) |
| `POST cases/{case_id}/turns` (S5, AG-0034, Э1 — AG-0039) | текст содержит `not_opened_not_sent` / `not_opened_wait` / `not_opened_expired` | три ветки «Не возбуждено» (Э1): ход `mock-not-opened-not-sent` → лист не направляли: «Найдите ОСП» с «Открыть сайт» ФССП, заявление о возбуждении (шаблон готовится) со справкой «до 18 лет и ещё 3 года» / ход `mock-not-opened-wait` → S8-wait: ожидание 6 р.д. `from: writ_received` — с датой, если в деле есть `writ_received_at` (`GET cases/not-opened`), иначе «6 раб. дней с получения листа» / ход `mock-not-opened-expired` → срок истёк: жалобы начальнику ОСП и в ГУФССП, ожидание «ОТВЕТ ДО» 16 р.д., жалобы прокурору и уполномоченному без срока, «Проверьте дело в базе ФССП» с «Открыть сайт», «или» — повторить жалобы или адм. иск с плашкой юриста. Слова пишутся раньше `wait`: сценарий с `wait` их не перехватит |
| `POST cases/{case_id}/turns` (S5, AG-0034, AG-0039) | текст содержит `closed_plan` / `closed_paid` / `closed_lost` | «Окончено»: ход `mock-closed` → с долгом: заявление о возобновлении (шаблон готовится), ожидание, ветка с жалобой / ход `mock-no-action` → долг погашен: «Действий не требуется» / ход `mock-closed-lost` → лист потерян приставами: справка об утере, дубликат в суде, заявление о возбуждении по дубликату |
| `POST cases/{case_id}/turns` (S7 блока, AG-0036; «Пришёл ответ» — AG-0039) | `block_id` = `koap_5_35_1` и `answers: []` | ход `mock-block-need-info` → S7 «5.35.1 КоАП · вопросы»: `need_info` с `block_id`, `q15_1`, `q15_2`. Так же отвечает ход после «Пришёл ответ» у шага 5.35.1 (П8): ответы → `mock-block-koap`, где «ПОДАТЬ ДО» у «Обжалуйте определение» — датой, если в подаче `req_koap_5_35_1` записан отказ |
| `POST cases/{case_id}/turns` (D76, AG-0042, часть 2) | `case_id` = `blk-koap`, `block_id` = `koap_5_35_1` и `answers: []` / `block_id` = `koap_5_35_1` и ответ `q17_1` = `yes` / `q17_1` = `no` | ход после ответа по шагу 5.35.1 на `blk-koap` → `mock-block-koap-works-need-info`: S7 «5.35.1 КоАП · вопросы» с `q17_1` блока «Контроль» (узкое исключение D76) / `mock-block-koap-works` — шаг 1 и «Должник привлечен к ответственности» с «Перейти к блоку «Контроль адм. наказания»» / `mock-block-koap-no-works` — только шаг 1, раздел «Все шаги выполнены». **Ограничение мока:** он не видит вид ответа — на `blk-koap` любой отмеченный ответ (и отказ, и отписка) ведёт к `q17_1`; у остальных дел `answers: []` — прежний `mock-block-need-info`. `q17_1` = `unknown` — правила нет (⏳ Q78), мок отдаёт `mock-block-koap` — исход мока |
| `POST cases/{case_id}/turns` (AG-0042, часть 2) | `block_id` = `uk_157` и `q16_6` = `yes`, `q16_2` = `yes` / `q16_6` = `yes`, `q16_2` = `no` / `q16_5` — `forced_labor` или `correctional_labor` / остальное | развилка 157 УК по ответам (JSONPath по `question_id`): `mock-block-uk157-cycle` — «Подать новое заявление по 157 УК РФ» / `mock-block-uk157-restart` — «Цикл начинается заново» с переходом в «5.35.1 КоАП» / `mock-block-uk157-control` — «Подайте ходатайство приставу о контроле уголовного наказания» с плашкой К-32 (код `ufsin_direct`, нейтральная) / прежний `mock-block-uk157`. **Упрощение мока:** «контроль + цикл» в одном плане не мокается — при `q16_6` = `yes` побеждает цикл |
| `POST cases/{case_id}/turns` (Д-12, AG-0042, часть 2) | `case_id` = `blk-arrest`, `block_id` = `arrest_sale` и `answers: []` / `arrest_sale` и `q12_5` = `no` / `q12_5` = `yes` | ход после ответа по шагу Ареста на `blk-arrest` → `mock-block-arrest-appraisal-need-info`: S7 с `q12_5` «Согласны ли вы с оценкой?» (`on_reply`) / `mock-block-arrest-reply` — «Оспорьте оценку», 10 рабочих дней / `mock-block-arrest-agreed` — версия 2 без шага оспаривания. Мок не видит вид ответа: на `blk-arrest` любой ответ по шагу ведёт к `q12_5`. `q12_6` (ответ Росимущества) и вход в блок на этапе торгов (⏳ Q79) не мокаются |
| `POST cases/{case_id}/turns` (S7 блока, AG-0039, П8) | `block_id` = `arrest_sale` и `answers: []` / `block_id` = `arrest_sale` и первый ответ — `q12_3` | ход `mock-block-arrest-need-info` → S7 «Арест и реализация · вопросы»: `need_info` с `block_id`, `q12_3`, `q12_4` (по `show_if`) / ход `mock-block-arrest-reply` → Э3 после ответов, версия 2 (AG-0042): три заявления → «Оспорьте оценку» с «ПОДАТЬ ДО» 10 рабочих дней (Q75) от отказа по `pet_arrest_mock_01` и справкой о независимой оценке → «Проверьте, объявлены ли торги» с двумя сайтами и плашкой К-14 → «Согласие взыскателя на оставление имущества за собой» — условие, 5 рабочих дней без даты, плашка правила 7. **Заглушка:** `q12_3` и `q12_4` — вопросы входа в блок, при входе с S8 они уже отвечены (`blocks.arrest_sale.*`), и настоящий валидатор вопрос по заполненному полю отбросит (architecture §7.7) — на живом бэкенде такого раунда не будет. Вопросы «по ответу» в банке v3 есть — `q12_5`, `q12_6` (`ask_when: on_reply`, AG-0043, D75); ход мока на `q12_5` — строкой выше (AG-0042, часть 2), `q12_6` не мокается. Мок не отличает ход после ответа от входа с S8, где всё отвечено: оба — `answers: []`; вход с S8 с ответами, где первый — `q12_3` (q12_1 и q12_2 уже в анкете блока), тоже получит Э3 после ответов |
| `POST cases/{case_id}/turns` (S7 блока, AG-0036, AG-0042) | `block_id` = `koap_5_35_1` / `uk_157` / `arrest_sale` | **Базовых шагов («Розыск имущества», «Дождитесь ответа») в ходах блоков нет (AG-0042, К-1):** план — только шаги блока с «Шаг 1», версия 1. Э2: ход `mock-block-koap` — шаги блока с `block_id`, ветки ответа, «ПОДАТЬ ДО» 10 суток от отказа, «Перейти к блоку «157 УК»»; `Plan.blocks`: 5.35.1 в плане, Розыск закрыт, остальные не начаты / Э2: `mock-block-uk157` — шаг с вариантами «или», без перехода в «Контроль адм. наказания» (У-2) / Э3: `mock-block-arrest` — три заявления одним шагом → «Оспорьте оценку» (10 рабочих дней, Q75) → «Проверьте имущество на торгах» с двумя «Открыть сайт» и плашкой К-14 «как найти лот» → «Согласие взыскателя на оставление имущества за собой» (условие «Если повторные торги не состоялись и пришло уведомление», 5 рабочих дней, плашка — предупреждение правила 7 дословно, код `keep_consent`, SPEC AG-0042 §6.3); шага ожидания нет. **Плашка К-14 — временно** текстом клиента в `warnings[].text` с незнакомым кодом `lot_search` (нейтральный тон), до фиксированных инструкций клиента (AG-0047) |
| `POST cases/{case_id}/turns` (S7 блока, AG-0036, AG-0042) | `block_id` = `debt_calc` / `admin_claim` | `mock-block-debt-calc` (Д-8, К-17, «переехали») — 7 шагов: «Проверьте расчёт пристава самостоятельно» с сайтами индексации и Росстата, «Сравните свой расчёт…», жалобы по уровням (начальник ОСП → УФССП и прокуратура → ФССП России и Минюст, К-19), «Перерасчёт по новому ПМ» с чек-листом `relocation_docs`, «Судебное обжалование» — «или» (админ. иск с «Перейти к блоку «Административный иск»» на уровне шага, иск в твёрдой сумме) и плашка `lawyer_required`; вид Д-5 и плашка «Математика сложная?» — AG-0047 / `mock-block-admin-claim` — «Оплатите госпошлину» отдельным шагом (К-11) и «Подайте административный иск» (`claim_admin_mock`, шаблон готовится, 10 рабочих дней) с чек-листом и плашкой `lawyer_required` |
| `POST cases/{case_id}/turns` (S7 блока «Розыск», AG-0042) | `block_id` = `search` и ответ `q4_1` = `yes` / ответ `q4_2` — любой, кроме `no` / остальное (в том числе `answers: []`) | развилка по ответам (правила по телу — JSONPath по `question_id`, порядок ответов не важен): ход `mock-block-search-wanted` — должник в розыске: четыре документа одним шагом (привод — «если не является по вызову», К-22) / ход `mock-block-search-hiding` — скрывается: заявление об объявлении розыска (`req_search_declare`, шаблон готовится) и спец. ходатайства одним шагом с «Открыть сайт» `fssp_ip_database`; дальше у обоих (Д-9, AG-0042, часть 2) — ожидание 16 р.д., жалобы трёх уровней (условие уровня 1 — «Если пристав бездействует или отказал», К-23) и «Административный иск в суд» с переходом в блок (К-25) / ход `mock-block-search-closed` — должник на месте: `algorithm: no_action`, шагов и документов нет, Розыск закрыт `not_hiding` — «Действий не требуется» (у любого дела: базовых шагов в моках блоков нет). **`value: null`** на В2 (`q4_2`) — ход hiding, на В1 (`q4_1`) — closed (`q4_2` скрыт по `show_if`): из приложения такой ответ не уходит — у вопросов блока на S7 нет «Не знаю», а `null` — «не отвечен» (AG-0043, D75). Исход мока, не правило клиента; вопроса клиенту нет |
| `POST cases/{case_id}/turns` (S7 блока, AG-0036) | остальные `block_id` банка / `block_id` вне банка | `mock-block-any-{block_id}` — один шаг-заглушка блока без документов (AG-0042) / 422 `validation_error` |
| `GET cases` (S2, AG-0039, AG-0042) | флажок «по умолчанию» на варианте «Спецблоки (AG-0039, AG-0042)»; или переменная `MOCKOON_BLK_CASES=yes` — те же дела после дел ответа по умолчанию (на Render включена) | 14 дел `blk-*` — план спецблока сразу, S2 → S3 → S8, без захода в блок, только шаги блока: `blk-koap` — ход `mock-block-koap` (Э2: «ПОДАТЬ ДО», «Пришёл ответ» → ход блока, «Перейти к блоку «157 УК»»), `blk-uk157` — `mock-block-uk157` («или», без «Контроля»), `blk-arrest` — `mock-block-arrest` (Э3: заявления → оценка → торги с плашкой К-14 → согласие, «Пришёл ответ» у «Оспорьте оценку»), `blk-debt-calc` — `mock-block-debt-calc` (чек-лист `relocation_docs`, «или», плашка юриста), `blk-admin-claim` — `mock-block-admin-claim` (госпошлина шагом, иск, `lawyer_required`), `blk-search-wanted` — `mock-block-search-wanted` (должник в розыске), `blk-search-hiding` — `mock-block-search-hiding` (скрывается), `blk-search` — `mock-block-search-closed` («Спецблок: розыск не требуется», `no_action`: «Действий не требуется», закрытый блок). Часть 2 (Д-10, Д-11): `blk-koap-motivated` — определение по КоАП, «Жалоба в районный суд на определение об отказе», «ПОДАТЬ ДО» 27.11 (10 суток от ответа 17.11); `blk-koap-ruling` — постановление по ФЗ-229, «Оспорьте постановление об отказе» — два пути, «ПОДАТЬ ДО» и переход в иск на уровне шага; `blk-koap-works` — требование выполнено, `q17_1` = «Да», переход в «Контроль»; `blk-uk157-control` — ходатайство о контроле наказания с плашкой К-32; `blk-uk157-cycle` — новое заявление по 157 УК; `blk-uk157-restart` — «Цикл начинается заново», переход в 5.35.1. `next_action` — старший повод по `NextAction`: у `blk-koap-motivated` и `-ruling` — `appeal_running` (выход с идущим сроком жалобы), у дел без документов к подаче (`blk-search`, `blk-koap-works`, `blk-uk157-restart`) — `null` и без пилюли, у остальных — `ready_to_submit` по документам невыполненных шагов. `updated_at` — у каждого свой, через час (`blk-koap` — сейчас, `blk-uk157-restart` — 13 ч назад). «Сейчас» — `blk-koap-motivated`: «выход» старше «К подаче» (`CaseOrder`), при равном сроке — по `id`. В строках списка — те же `digest.plan_version`, `digest.documents`, `custom_title`, `status` и `archived_at`, что в `GET cases/{case_id}` (переименование и завершение — по глобальным переменным `PATCH`). **Осознанный компромисс:** «К подаче N» на S2 — все документы плана, а на S3 «готовы» — 0: у всех документов блоков шаблон готовится (`has_template: false`), S3 их не считает. Если обнулить счётчики, у демо-дел пропадут пилюля и «Сейчас» |
| `GET cases/{case_id}`, `…/plan`, `POST`, `PUT`, `DELETE …/submissions` (S3, S8, AG-0039, AG-0042) | `case_id` = `blk-*` | дело «Спецблок: …»: «Возбуждено» — S8 с «Что ещё можно сделать», `last_turn` — ход блока из строки выше (`ready`), версия плана 1, план не устарел, подач «Иванова» нет. У демо-дел с подачами (AG-0042, часть 2) — свои подачи шага 1 и треки: `blk-search-wanted` — 4 подачи 16.11, ждём ответ до 08.12; `blk-koap-motivated` / `-ruling` — подача 22.10, отказ 17.11 (вид — `motivated` / `unmotivated`), трек `appeal` до 27.11; `blk-koap-works` — «Требование выполнено» 12.11; `blk-uk157-*` — подача 02.09, выполнено 12.09; в фактах — ответы блока (`facts.blocks`, у 157 УК — ещё `liability.administrative.status`), S7 их не переспросит. Правка и удаление этих подач — по тем же глобальным переменным `subs_edit_` / `subs_del_`, что у дела по умолчанию; сроки треков — статичные, на 19.11. `created_at` плана этих дел — день подачи шага 1: иначе подача раньше дня плана и S8 не свяжет её с планом (`PlanSubmissions`). Отметка, правка и удаление подачи — по глобальным переменным мока, как у дела по умолчанию: подача, отмеченная с S9, — одна на дело (`…aa`), ответ пристава в ней даёт ход блока после возврата на S8; ответ в `PUT` ставит «план устарел», как у дела по умолчанию. В ответах подач — то же дело `blk-*` с его `last_turn`. `…/plan` — план из итога хода (сводка S3). Ходы `mock-block-*` для `blk-*` отдают итог сразу, без трёх `processing`, — S8 открывается и сразу после перезапуска Mockoon; запросы `blk-*` двигают счётчик роута, поэтому S6 с тем же ходом по другому делу после них может сразу показать итог |
| `POST cases/{case_id}/turns` (S5, AG-0036) | текст содержит `no_action` | ход `mock-no-action` → `algorithm: no_action`, `steps: []` — «Действий не требуется» (экран — AG-0038) |
| `GET question-bank` (S7, AG-0036, AG-0043) | — | файл `question_bank/v3.json`: базовые вопросы, вопросы спецблоков (с `on_reply` — q12_5, q12_6) и справочник `blocks` |
| `POST cases/{case_id}/turns` (S5) | текст ситуации содержит `wait` | ход `mock-ready-wait` → S8-wait: документов нет, «ОТВЕТ ДО 12 ОКТЯБРЯ» от подачи в деле |
| `POST cases/{case_id}/turns` (S5) | текст содержит `stop` / `stop_scope` / `stop_appeal` | S8-stop: `abroad` / `out_of_scope` / `appeal_cassation` |
| `POST cases/{case_id}/turns` (S5) | текст содержит `Неверно:` — «Это не так» на S8 (D58) | ход `mock-ready-v2` → S8 новой версии: `version: 2`, другое резюме, допущения «должник не работает официально» нет. Слова сценариев выше (`wait`, `stop`…) важнее — в тексте их быть не должно |
| `GET cases/{case_id}` (S8, «Мои подачи») | — | дело «Иванов И. И.» (текста ситуации в `facts` нет, D72) и 11 подачами со всеми состояниями `submission_tracks` (AG-0023): `waiting` (`req_ip_status_info`, вручена 18.09.2026, ответ до 12.10), `check`, `overdue` с жалобой в плане, `in_transit`, `appeal` (определение по 5.35.1, сутки), `closed` (отписка — жалоба в плане; отказ с истёкшим сроком жалобы; справка `pet_base_mock_01` — выход `complaint_osp_head`, AG-0028), `fulfilled`, `sent` и незнакомое `extended`; отмеченная, изменённая и удалённая подача — по состоянию мока (ниже). Статус производства «Возбуждено» (`active`) — S8 с «Что ещё можно сделать» (AG-0039); то же у дела в ответах `POST`, `PUT` и `DELETE …/submissions`. 404 `case_not_found` — `case_id` = `gone` или флажок «по умолчанию» на этом ответе |
| `GET cases/{case_id}` (S9, AG-0026) | — / `case_id` = `noregion` | `enforcement.region` = `54` — «Открыть сайт» в плашке ГУФССП / региона нет |
| `GET cases/{case_id}` («Мои подачи») | `case_id` = `subs-sent` / `subs-none` | только «Направлено» (вкладки «Активные» и «С ответом» пусты) / подач нет; у обоих «Возбуждено» — S8 с «Что ещё можно сделать». На устройстве `case_id` всегда `…0001` — флажок «по умолчанию» на этом ответе |
| `GET cases` (S2, AG-0034) | — | по умолчанию: дело, созданное анкетой в этом сеансе мока (`POST cases`), — «черновик» с именем должника из анкеты, после первого принятого хода — «в работе»; переименование, завершение и удаление его меняют, новое `POST cases` начинает его заново; плюс одно дело-пример «Ждём ответа пристава» (`waiting`). Анкета без дела — своей карточкой с устройства. Сброс — перезапуск Mockoon |
| `GET cases` (S2, AG-0029, AG-0030) | флажок «по умолчанию» на варианте «Все состояния карточки» | 18 дел — все состояния карточки (D69), у каждого `next_action` и `digest`: `case-overdue` (срок вышел, счётчики «1 жалоба · 2 ждут данных»), `case-appeal` (отказ со сроком, жалоба не в плане), `case-ruling` (определение, сутки), `case-reply` (отписка в плане), `case-reply-out` (справка, жалобы нет в плане), `case-uk157` (отказ по 157 УК без срока), `case-expired` (срок жалобы истёк), `stop`, `stop-hidden` (жалоба, за ней stop), `case-missing` (3 документа ждут данных, 2 готовы), `case-ready`, `plan-stale`, `waiting` (ждём ответ), `transit` (все письма в пути), `busy` (идёт разбор → S6 `mock-slow`), `busy-overdue` (разбор при вышедшем сроке), `draft` (черновик с другого устройства) и `future` — незнакомый `kind`. Сроки жалоб и ответов — от сегодня. `id` настоящие: карточка ведёт на S3 этого дела |
| `GET cases` (S2) | — | флажок «по умолчанию»: 5 дел `s2-sorted` (AG-0030: «Сейчас» — срок вышел, «Ещё 2 дела») / 1 дело «ждём ответ» — полная карточка с прогрессом / 3 дела (`start-2b`) / 1 дело (`start-2a`) / 0 дел — S2 пусто / 500 — «Нет связи» / 401 |
| `GET cases/{case_id}/plan` (S3, AG-0029) | — / `case_id` = `plan-stale` / `draft`, `stop`, `stop-hidden`, `subs-none` / `gone` | план хода `mock-ready` / `stale: true`, версия 2 / 404 `plan_not_found` — S3 черновика и stop / 404 `case_not_found`; 500 — флажок «по умолчанию» |
| `GET cases/{case_id}` (S3, AG-0029) | `case_id` = `draft` / `stop` / `plan-stale` | черновик без плана / `next_action: stop` по ходу `mock-stop` — «Что делать дальше» на S8 stop / `plan_status: stale`, «Возбуждено» — S8 с «Что ещё можно сделать» |
| `GET cases/{case_id}` (S3, S8, AG-0034) | `case_id` = `not-opened` / `closed`; на устройстве — флажок «по умолчанию» на этом ответе | «Не возбуждено»: лист направлен под штамп, `writ_received_at` — 2 дня назад (срок на S8-wait — датой) / «Окончено»: невозможность взыскания, лист не терялся, постановление на руках. У обоих S5 открывается без чипс, «Прошлых подач» на S3 нет |
| S8 «план устарел» (AG-0034) | `PUT …/submissions/{submission_id}` с ответом `formal_reply` по «Пришёл ответ» или дело `plan-stale` | после сохранения S8 перечитывает план — плашка «Факты изменились …» с «Обновить план» → S5 |
| `GET cases/{case_id}` (S3, ревью AG-0029) | `case_id` = `stop-hidden` / остальные | `next_action` — жалоба (срок вышел), `last_turn` — stop `mock-stop`: S3 всё равно показывает stop / `last_turn` — ход `mock-ready`, `ready`; у `draft` — `null` |
| `POST cases/{case_id}/turns` (S5, AG-0033) | текст ситуации содержит `timeout` / `expired` | ход `mock-timeout`: S6-err, `failure.code: timeout`, текст жив — «Повторить» тем же вводом / ход `mock-failed-expired`: `internal_error`, `input.message: null` — «Повторить» ведёт на S5 с пустым полем (D72) |
| `GET cases/{case_id}/turns/{turn_id}` (S6–S8, AG-0033) | — | у итогов есть `gist`; у `ready` и `stop` — `input.message: null` (текст стёрт после итога), у `need_info` текст жив; у `mock-stop-scope` — `gist: null` (суть не прошла проверку на ПДн) |
| `GET cases/{case_id}/events` (S10, AG-0033) | — / `cursor=page2` / `case_id` = `draft` / `gone` | первая страница: ход 3 упал по таймауту, ответ пристава «отказ» с жалобой до +8 дней, незнакомое событие `fact_edit` (пропуск), версия 2 — текущая (`mock-ready-v2`), ход 2 с тремя уточнениями (q5_1 «не знаю» → допущение), подача 5 документов, версия 1 (`mock-ready`) / вторая: ход 1 «Ситуация описана» (ответ q5_7 `fields` без значения) и «Дело создано» / только «Дело создано» — подпись черновика / 404; 500 — флажок «по умолчанию» |
| `GET cases/{case_id}/events` (S10, AG-0042) | `case_id` = `blk-*` | своя лента демо-дела, без таймаута (у демо-дел части 2 — ещё «Подача» и «Ответ пристава» по сидированным подачам): «План · версия 1» — текущая (вход ведёт на текущий план хода блока), ход входа в блок (`first`, суть хода, уточнения — ответы блока из `input` хода, у `blk-search` — `q4_1` и `q4_2` «нет») и «Дело создано» накануне; `next_cursor: null`. Лента статична: новый ход блока, подача или ответ в ней не появятся |
| `GET cases/{case_id}/plans/{version}` (S8 в архиве, AG-0033) | `version` = `1` / `2` / другая; `case_id` = `draft`, `stop` / `gone` | план хода `mock-ready` / план хода `mock-ready-v2` / 404 `plan_not_found` / 404 `plan_not_found` / 404 `case_not_found`; 500 — флажок «по умолчанию» |
| `GET turns` (лента, AG-0033) | — / `cursor=page2` / `case_id=…` | по строке на исход: идёт разбор (`busy`), ждёт ответов (`resumable` и нет), таймаут, план готов, stop, ошибка, отменён, план без `gist`, завершённое дело `archived-1`, незнакомый статус / ещё одна строка / три разбора одного дела. Пустая лента — флажок «по умолчанию». Экрана ленты пока нет |
| `POST cases/{case_id}/submissions` (S9 «Отметить», «Мои подачи») | — | 201, дело с подачей `…00aa` в конце; почтой без `delivered_at` — трек `in_transit`, с ним — `waiting`. Отмеченная подача одна: следующая отметка её заменяет |
| `POST cases/{case_id}/submissions` | `delivered_at` / `submitted_at` = `2000-01-01`; `case_id` = `gone` | 422 с `field_messages` / без него; 404 `case_not_found` |
| `PUT cases/{case_id}/submissions/{submission_id}` (S4.5b-edit) | — | 200, дело с изменённой подачей; трек — по ответу: `formal_reply`, `certificate`, `notice` → `closed` (выход `complaint_osp_head`), `refusal` → `appeal`, `fulfilled`; без ответа — `waiting` или `in_transit` по дате вручения. `formal_reply`, `refusal`, `certificate` и `notice` делают план `stale` (D67). Реквизиты ответа (идентификатор, вид, номер, суть) возвращаются как присланы. Выход у изменённой — «не в плане» |
| `PUT …/submissions/{submission_id}` | `delivered_at` / `response_at` = `2000-01-01`; `submission_id` = `gone` | 422 с `field_messages` / без него; 404 — подачи нет |
| `DELETE cases/{case_id}/submissions/{submission_id}` (S4.5b-edit) | — / `submission_id` = `gone` | 200, дело без подачи; удаление `overdue` или отписки с жалобой в плане (`…0003`, `…0006`) делает план `stale` / 404 — подачи нет |
| `PUT`, `DELETE …/submissions/{submission_id}` | — | 500 — флажок «по умолчанию» на запасном ответе: тосты «Не удалось сохранить подачу» / «Не удалось удалить подачу» |
| `GET catalog` (S8) | — | каталог-заглушка; `complaint_osp_head` без шаблона; ошибка S8 — флажок «по умолчанию» на запасном 500 и очистка данных приложения (каталог в кэше) |
| `GET catalog` (S9) | — | каталог `v4`: паспорт документа (`purpose`, `how_to_submit`, `response_term`, `when_to_submit`) — заглушки вместо текстов клиента; `req_open_enforcement` с шаблоном |
| `GET catalog` (S8, S9, AG-0026) | — | `complaint_ufssp_head_mock`, `complaint_service_check_mock` и `complaint_base_mock_01` — с шаблоном, в плане `mock-ready` в шаге «если» |
| `GET catalog` (S8, S9, AG-0042) | — | документы планов `blk-*` (19 позиций): названия без «(мок)», «Зачем» (`purpose`) и «Когда подавать» (`when_to_submit`) — дословно из материалов клиента (`rules/v1/special_blocks.md`, «Правила для ИИ к блоку ходатайств»; у `req_koap_5_35_1` — правила 5.35.1 из `rules/v2/`, AG-0043); нет текста — `purpose` пустая строка, `when_to_submit` `null`, S9 раздел не показывает. Новые `req_search_declare` (группа «Розыск») и `claim_admin_mock` «Административный иск» (без группы: группы — разделы клиента, на S4.5a иск не виден, как `req_outside_groups_mock`) — шаблон готовится. Часть 2 (AG-0042): жалобы уровней для Расчёта и Розыска — `complaint_ufssp_mock` «Жалоба в УФССП», `complaint_prosecutor_mock` «Жалоба в прокуратуру», `complaint_fssp_russia_mock` «Жалоба в ФССП России», `complaint_minjust_mock` «Жалоба в Минюст» (названия — примеры пакета, «Когда подавать» — «правила для ИИ к блоку жалоб»), `complaint_koap_ruling_court_mock` «Жалоба в районный суд на постановление об отказе» (суд) и `pet_uk157_control_mock` «Ходатайство в УФСИН / приставу о контроле исполнения уголовного наказания» — шаблон готовится, без групп; `complaint_search_mock_01` — «Жалоба начальнику ОСП по линии розыска»; у `complaint_koap_refusal_ruling` адресат — суд. Каталог кэшируется приложением на 24 ч: чтобы увидеть новые тексты сразу — очистить данные приложения |
| `POST cases/{case_id}/documents/{template_id}` (S8, S9) | — | `ready` со ссылкой на заглушку .docx |
| `POST …/documents/pet_arrest_accounts_property` (S9) | — | `missing_fields`: обязательное «Известное имущество» и необязательное «Место работы» с условным абзацем; после `PATCH facts` с `debtor_profile.known_property` по этому делу — `ready`, и план `mock-ready` снимает с него «Нужны данные». Сброс — перезапуск Mockoon |
| `POST …/documents/req_open_enforcement` (S9-pii) | без `transient_facts` / с ними | `missing_fields` — 4 реквизита в двух группах / `ready`; СНИЛС `000-000-000 00` — 422 с `field_messages` |
| `POST …/documents/complaint_osp_head` | — | 409 `template_unavailable` (на S9 не вызывается: в каталоге без шаблона) |
| `POST …/documents/complaint_ufssp_head_mock` (S9, AG-0026) | — | `missing_fields`: группа «ГУФССП вашего региона» (адрес, ФИО руководителя) с плашкой-инструкцией и «Открыть сайт» (регион дела `54` → r54.fssp.gov.ru) и группа «Если есть что добавить» — два многострочных «новые обстоятельства» с плашкой «Попадёт только в этот документ.» (`transient`, лимит 1000); после `PATCH facts` с `enforcement.ufssp.address` по делу — `ready` |
| `POST …/documents/complaint_ufssp_head_mock` | `case_id` = `noregion`; на устройстве — флажок «по умолчанию» на этом ответе | регион не выбран: ещё поле «Название ГУФССП», кнопки «Открыть сайт» нет (`GET cases/noregion` отдаёт `region: null`; с флажком на устройстве регион дела остаётся `54` — кнопка видна, это ограничение мока) |
| `POST …/documents/complaint_service_check_mock` (S9, AG-0026) | — | `missing_fields`: только поля ГУФССП с плашкой; `ready` — как у жалобы 2-го уровня |
| `POST …/documents/complaint_base_mock_01` (S9, AG-0026) | без `transient_facts` / с ними | `missing_fields`: только «новые обстоятельства» с плашкой lock / `ready` |
| `PATCH cases/{case_id}/facts` (S9) | `debtor_profile.known_property` / `debtor_profile.income_sources` = `0000` | 422 с `field_messages` / без него |
| `GET documents/{document_id}/file` (S9) | `document_id` = `gone` / `not-ready` | новая ссылка; 404 `document_not_found` / 409 `document_not_ready` |
| `GET files/{name}` | — | заглушка .docx; 403 протухшей ссылки — флажок «по умолчанию» |
| `POST …/documents/…` | — | частичный сбой «Скачать все» (`pet_property_financial_check` — `missing_fields`) и 500 — флажок «по умолчанию» |
| `GET question-bank` (S7) | — | банк-заглушка `mock-3` по architecture §7.4, с вопросами группы 2 q5_7…q5_13 (AG-0027; q5_13 без «долг < 10 тыс.» и «не управляет ТС» — AG-0028); «не удалось показать вопросы» — флажок «по умолчанию» на запасном 500 и очистка данных приложения (банк в кэше) |
| `GET cases` (S2, AG-0031) | — | флажок «по умолчанию» на варианте «AG-0031»: в работе — `case-missing`, `busy`, `race-409`; завершены — `archived-1`, `archived-2` (раздел «Завершённые», S3 только для чтения). Переименование, завершение, возврат и удаление видны в следующем `GET` / флажок на варианте 426 — блок обязательного обновления |
| `PATCH cases/{case_id}` (S2, S3, AG-0031) | — / `case_id` = `busy` и завершение / `race-409` / `gone` | 200 — своё название, `status: archived` / `active`, состояние в глобальных переменных мока / 409 `turn_in_progress` / 409 `case_archived` / 404; 500 — флажок «по умолчанию»: тосты «Не удалось сохранить название · завершить · вернуть» |
| `DELETE cases/{case_id}` (AG-0031) | — | 204, дело пропадает из варианта «AG-0031»; 500 — флажок «по умолчанию»: «Не удалось удалить дело · Повторить» |
| `PATCH …/facts`, `POST`/`PUT`/`DELETE …/submissions`, `POST …/turns` (AG-0031) | `case_id` = `race-409` | 409 `case_archived` — «Дело завершили на другом устройстве» (Д-112). `GET` этого дела отвечает «в работе» — после перечитывания экран не станет «только для чтения», это ограничение мока |
| `POST cases`, `PATCH …/facts`, `POST …/turns` | — | 401 `unauthorized` — флажок «по умолчанию» на этом ответе |
| `GET me` (S11, AG-0032) | — | 200 — «Аккаунт с 18 сентября 2026 · 2 дела», шаг 1 удаления: 3 дела, 23 документа, 9 подач / флажок «по умолчанию» на «Дел в работе нет» — подпись без «· N дел»; на 500 — карточка без подписи и тост «Нет сети» по «Удалить аккаунт» |
| `POST me/delete` (шаг 2 удаления, AG-0032) | пароль `wrong` / `rate` / `fail` / любой другой | 400 `invalid_password` / 429 `rate_limited`, «через 14 минут» / 500 — тост «Повторить» / 204 — гостевой S2 и тост «Аккаунт и данные удалены». Удаление в моке ничего не стирает: следующий вход — тот же аккаунт |
| `POST auth/logout` (S11, AG-0032) | — | всегда 204; клиент ответа не ждёт, без сети выход тоже работает |
| любой | — | 500 — флажок «по умолчанию» на запасном ответе роута; нет сети — остановить Mockoon |

Ходы `mock-need-info`, `mock-need-info-2`, `mock-need-info-g2`, `mock-need-info-g2-2`, `mock-ready`, `mock-ready-v2`, `mock-ready-wait`, `mock-ready-steps`, `mock-not-opened-wait`, `mock-not-opened-expired`, `mock-closed` и `mock-stop*`
отвечают по номеру запроса: 1–3 — `processing` по стадиям, дальше всегда итог — S7 и S8
перечитывают тот же ход. Стадии на S6 видны только
в первом прогоне; заново — перезапуск окружения Mockoon.

Роуты `cases` (AG-0009) отвечают фактами из запроса — мок не хранит состояние и не мержит патч
с прошлым, он показывает, что именно прислал клиент; `id` подачам анкеты он не ставит и треков
не отдаёт (`submission_tracks: []`). Подачи дела в `GET`, `POST`, `PUT` и `DELETE`
`…/submissions` (AG-0023) — наоборот, с состоянием по `case_id`: отметка, правка и удаление
видны в следующем `GET`, план после них может стать `stale`. Сброс — перезапуск Mockoon.
Дела AG-0031 — тоже с состоянием: `PATCH cases/{case_id}` пишет своё название и завершение
в глобальные переменные мока (`title_<id>`, `archived_<id>`, `archived_at_<id>`), `DELETE` —
`deleted_<id>`; их читают `GET cases/{case_id}` и вариант «AG-0031» списка. `case_id`
с префиксом `archived-` завершён изначально. Без сети и 5xx на S2 со списком из кэша: открыть
список один раз, затем остановить Mockoon (нет сети) или поставить флажок на запасном 500.
Проверить руками:

```bash
curl -s -X POST http://localhost:5054/api/v1/cases \
  -H 'Content-Type: application/json' -d '{"facts":{"schema_version":1}}'
curl -s -X PATCH http://localhost:5054/api/v1/cases/0aa00009-0000-4000-8000-000000000001/facts \
  -H 'Content-Type: application/merge-patch+json' -d '{"alimony":{"share":"1/4"}}'
curl -s -X PUT http://localhost:5054/api/v1/cases/0aa00009-0000-4000-8000-000000000001/submissions/5b0c0023-0000-4000-8000-000000000001 \
  -H 'Content-Type: application/json' \
  -d '{"template_id":"req_ip_status_info","submitted_at":"2026-09-18","channel":"in_person","delivered_at":"2026-09-18","response":"formal_reply","response_at":"2026-10-08"}'
```

Почту приложение приводит к нижнему регистру, поэтому `TAKEN@mail.ru` тоже сработает.
Слова комбинируются: `unverified.mailfail@mail.ru` — вход в неподтверждённый аккаунт, которому
не ушло письмо. На входе `mailfail` без `unverified` ничего не ломает: письмо там уходит только
неподтверждённому аккаунту.

### Mockoon на Render: APK для тестеров и заказчика

То же окружение `mockoon/alimentgo_mock.json` крутится на Render (free) по HTTPS, чтобы QA-сборка
`dev` работала у кого угодно без мака и локальной сети (D57). Сборка — `mockoon/Dockerfile`,
сервис — `render.yaml` в корне. Правка json и push в ветку сервиса — мок обновляется сам
(пересобирается только при изменениях в `mockoon/` и `question_bank/`). Контекст сборки — корень репозитория:
банк вопросов `question_bank/v3.json` Mockoon читает файлом (AG-0036, AG-0043); что попадает в образ — `.dockerignore`.

Подключение (один раз):

1. render.com → вход через GitHub → New → Blueprint → репозиторий `aliment-go-private`,
   ветка — `staging` (до мержа — ветка задачи) → Apply.
2. Сборка ~3–5 минут. Проверка: `https://<сервис>.onrender.com/api/v1/catalog` отдаёт JSON.
3. Пинг, чтобы сервис не засыпал: cron-job.org или UptimeRobot, GET на тот же
   `/api/v1/catalog` каждые 10 минут. Без пинга free-сервис засыпает после ~15 минут
   без запросов, первый запрос ждёт ~30–50 секунд — S6 успеет показать «дольше обычного».

APK:

```bash
fvm flutter build apk --release --dart-define=FLAVOR=dev
# → build/app/outputs/flutter-apk/app-release.apk
```

Адрес Render — пресет `dev` в `lib/config/server_presets.dart`; другой сервер — в дебаг-меню,
оно в QA-сборке есть (D39).

Что отличается от локального Mockoon:

- **Окружение одно на всех.** Счётчик последовательных ответов у ходов `mock-*` общий: стадии S6
  видны только первому, кто прогнал сценарий после деплоя; сбросить — Manual Deploy → Restart
  в Render. Флажки «по умолчанию» на Render не переключить — сценарии ошибок проверяются локально.
- **Дела со спецблоками.** На Render в `GET cases` по умолчанию после дела из анкеты и «Ждём ответа»
  идут 14 дел `blk-*` (AG-0039, AG-0042): `render.yaml` задаёт `MOCKOON_BLK_CASES=yes`. Убрать — переменная
  в Environment сервиса. Локально — флажок на «Спецблоки (AG-0039, AG-0042)» или
  `MOCKOON_BLK_CASES=yes` перед `mockoon-cli start` (`-e MOCKOON_BLK_CASES=yes` у `docker run`).
- **Ссылка на .docx** берёт схему из `X-Forwarded-Proto` (на Render — `https`, локально — `http`).
- **Данные.** В QA-сборке дебаг-меню показывает запросы целиком (D39), мок видит всё, что
  прислали: реальные паспортные данные и реквизиты не вводить.
- **Доступ из РФ.** Домены `*.onrender.com` из РФ открываются не всегда стабильно — перед показом
  проверить с мобильного интернета без VPN. Не открывается — тот же `Dockerfile` на Yandex
  Serverless Containers.

### Целевое состояние: `APP_MODE`

`APP_MODE` и проверка «release с `preproject` падает на старте» ещё не реализованы
(⏳ Q18). Ниже — целевое состояние.

Режим задаётся `APP_MODE` через `--dart-define` и читается один раз при старте (D17):

```
# UI против фикстур — режим по умолчанию для разработки экранов
fvm flutter run --dart-define=APP_MODE=mock

# Предпроект: прямой вызов модели, только debug
fvm flutter run --dart-define=APP_MODE=preproject \
  --dart-define=YC_FOLDER_ID=$YC_FOLDER_ID --dart-define=YC_API_KEY=$YC_API_KEY

# Основной проект: бэкенд
fvm flutter run --dart-define=APP_MODE=prod --dart-define=API_BASE_URL=https://...
```

Release-сборка с `APP_MODE=preproject` падает на старте — это проверка запрета, а не баг.
Как `APP_MODE` сводится с флейворами и дебаг-гейтом из olamiz — ⏳ Q18.

### Ключ модели

- Ключ передаётся **только** через `--dart-define` и только в debug-сборку `preproject` (D4).
  В код, assets, `.env`-файлы и git он не попадает; `.env*` в `.gitignore`.
- **Не кладите ключ в run-конфигурации IDE**, которые лежат в репозитории: `.vscode/` в этом
  проекте не игнорируется, и `launch.json` с ключом уедет в git. Передавайте его из переменных
  окружения, как в примере выше.
- Сборка с ключом уходит только владельцу ключа: Android — apk, iPhone — TestFlight internal
  (⏳ Q15). Дальше она не распространяется.

## Харнесс

Golden-кейсы клиента против живой модели (D24, D25):

```
fvm dart run harness:run --rules rules/v1.md --catalog catalog/v1.json \
  --cases harness/cases --repeat 5 --out harness/out/$(date +%F)
```

- `base_url`, `modelUri` и температура — в `harness/config.yaml`, не в коде приложения; ключа
  в конфиге нет.
- Каждый прогон тратит токены: кейсы × повторы × раунды оплачивает клиент — лишних прогонов не делаем.
- Результат — `harness/out/<дата>/`: диф с ожиданием по каждому кейсу и метрики
  ([testing.md](testing.md), «Метрики живой модели»). Ответы модели по golden-кейсам копируются
  в фикстуры модуля — заглушка режима `mock` кормится живой моделью.

## Тесты

```
fvm dart run melos run test
```

Отдельно: `fvm dart test` в чистом Dart-пакете (в том числе `modules/alimony_core`), `fvm flutter test` —
во Flutter-пакете или в корне. Подход, golden-снимки и golden-кейсы — в [документе по тестированию](testing.md).

## Частые проблемы

- **`command not found: fvm` / `melos`** — не добавлен `~/.pub-cache/bin` (или путь brew) в `PATH`;
  melos можно не ставить глобально: `fvm dart run melos …`.
- **`Your current directory does not appear to be within a Melos workspace`** — команда запущена
  не из корня репозитория, либо melos пропал из `dev_dependencies` корневого `pubspec.yaml`.
- **IDE подчёркивает корректный код красным** — в настройках IDE указан не тот Flutter SDK;
  путь должен вести в `.fvm/flutter_sdk`.
- **Ошибки резолва версий после смены ветки** — выполнить `melos bootstrap` заново.
- **Ошибки вида `part 'x.g.dart' not found`** — не выполнена кодогенерация, запустить `melos run gen`.
- **IDE не подсвечивает правила dart_code_linter** (например, `avoid-dynamic`) — перезапустить
  Dart Analysis Server (VS Code: `Dart: Restart Analysis Server`); первый запуск после bootstrap
  компилирует плагин и занимает до минуты.
- **`flutter analyze` зелёный, а `melos run analyze` падает** — `flutter analyze` не запускает плагины
  анализатора, DCL и bloc_lint; источник истины — `fvm dart run melos run analyze`.
- **Приложение в `preproject` падает на старте** — это release-сборка: режим с прямым вызовом
  модели работает только в debug (D4).
