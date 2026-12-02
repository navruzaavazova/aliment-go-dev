# План реализации — AG-0055

> План ведётся по частям (task.md): здесь **часть 1 «Опора»**. Части 2 («Фундамент») и 3 (оркестрация)
> дописываются в этот файл, когда закрыта часть 1. Решения обсуждения 30.11: проверка живых моков — эпиком
> роадмапа, а не в части 1; календарь в Dart — руками под тестом синхронизации, без кодогена; роли
> `.workflow/roles/*` чистятся в этой задаче.

# Часть 1 — опора

## Подход
- **Источник истины — данные в `contract/`, Dart — копия под тестом.** Календарь — JSON по годам; Dart-константы
  в `alimony_core` пишутся руками, тест синхронизации ловит расхождение. Кодоген не нужен: 15 дат раз в год.
  Отвергнуто: загрузка JSON ассетом в рантайме — асинхронная инициализация ядра ради одного файла в год,
  `alimony_core` — чистый Dart без ассетов.
- **Эталонные векторы сроков** — JSON во входных формах контракта (`Deadline`, `Facts`): их прогоняет `dart test`
  в ядре, потом тесты бэкенда (D87); схему векторов проверяет `contract_test`.
- **`contract/`** — шесть схем JSON Schema 2020-12 в JSON, не в YAML: в YAML 1.1 (PyYAML) `yes` / `no` —
  булевы, а это значения `YesNoUnknown`. Содержимое переносится без изменений, `VERSION` остаётся `0.1`.
  Общие типы — у владельца, седьмого файла `common` нет. В `openapi.yaml` перенесённые компоненты остаются
  однострочными алиасами `$ref`: имена для кодогена Python не меняются, `paths` не трогаются.
- **`contract_test`** — статический слой: схемы компилируются, `$ref` разрешаются, календарь и векторы проходят свои
  схемы. Живые моки Mockoon — эпик роадмапа (вне scope): 375 из 495 ответов — шаблоны Handlebars
  (~2 800 `{{#if}}`, глобальные переменные, `request_number`), статически не проверяются.

## Шаги
0. **Ветка.** `git switch -c tech/AG-0055` от `staging`; черновик другой сессии переезжает незакоммиченным.
   Коммит 1 — только файлы календаря и векторов, `git add` по путям (интерактивный `-p` недоступен).

1. **Календарь (коммит 1 — код и данные, без доков).**
   - `contract/calendar/ru/2026.json`, `contract/calendar/ru/2027.json`:
     `{year, source, working_days, non_working_weekdays[], working_weekends[]}`, даты — ISO `YYYY-MM-DD`.
     Модель — «исключения из пн–пт», как у `ProductionCalendarYear`.
     - 2026 — из `ru_production_calendar_2026.dart`; `source` — постановление о переносе выходных на 2026 год;
       `working_days` — 247.
     - 2027 — ст. 112 ТК РФ и ПП РФ от 17.09.2026 № 1187 (перенос: сб 2.01 → пт 5.11, вс 3.01 → пт 31.12,
       сб 20.02 → пн 22.02; праздник на выходном — перенос на следующий рабочий день, кроме январских).
       `working_days` — сверить с официальным производственным календарём 2027.
   - `modules/alimony_core/lib/calendar/ru_production_calendar_2027.dart` (`ruProductionCalendar2027`); экспорт
     в `alimony_core.dart`; `WorkingDayCalendar.ru()` — `[2026, 2027]`. Комментарии обоих файлов: источник —
     `contract/calendar/ru/<год>.json`, Dart — копия под тестом синхронизации.
   - `test/support/contract_paths.dart` — одна константа пути к `contract/` (`../../contract`): при переезде
     в репозиторий спеки меняется одна строка.
   - `test/calendar/calendar_json_sync_test.dart`:
     - каждый год из `contract/calendar/ru/*.json` есть в `WorkingDayCalendar.ru()` и наоборот;
     - множества дат совпадают (ISO → `месяц * 100 + день`);
     - `non_working_weekdays` — только будни, `working_weekends` — только сб и вс;
     - число рабочих дней года по `WorkingDayCalendar.ru()` равно `working_days`.

2. **Векторы сроков (коммит 1).**
   - `contract/vectors/deadlines.json` — список `{id, note, kind, input, expected}`; `facts` во входе — валидный
     `Facts` (`schema_version` + нужные ветки). Три вида:
     - `working_days`: `{from, days}` → дата | `null` (`WorkingDayCalendar.addWorkingDays`). Покрытие: обычная
       неделя; через выходные; переносы 2026 (9.01, 31.12); из декабря 2026 в январь 2027; каникулы 2027 (1–8.01);
       переносы 2027 (22.02, 5.11, 31.12); выход за 2027 → `null`; `days < 1` → `null`.
     - `deadline`: `{deadline, facts, last_reply_at?}` → дата | `null` (`DeadlineResolver.resolve`). Покрытие:
       `working_days` 13 от `delivered_at` (D86); `refusal` при `response: refusal` — от `response_at`,
       при другом ответе — `null`; несколько подач с одним `template_id` — самая свежая по `submitted_at`; подачи
       нет — `null`; `calendar_days` 10 (5.35.1 КоАП, Q75) через выходные без переноса и через границу 2027 → 2028
       (дата: календарь не нужен); `writ_received` — 6 рабочих дней от `enforcement.writ_received_at`;
       `last_reply` с датой и без (`null`).
     - `writ_initiation`: `{facts, today}` → `{due_at, expired}` | `null` (`WritInitiationDeadline.of`). Покрытие:
       в день срока не истёк; на следующий день истёк; лист не направлен — `null`; срок через границу 2026 → 2027.
   - `test/vectors/deadline_vectors_test.dart` — раннер: один `test()` на вектор с именем по `id`; разбор —
     `Deadline.fromJson`, `Facts.fromJson`, `DateTime.parse`; расчёт — `WorkingDayCalendar.ru()`, `DeadlineResolver`,
     `WritInitiationDeadline.of`. Существующие unit-тесты ядра остаются как есть.
   - Коммит: `[AG-0055] Производственный календарь 2026–2027 в JSON и эталонные векторы сроков`.

3. **Черновик другой сессии — отдельным коммитом как есть:** D87, Q16, Q96, Q97, `/meta` → `proposed`, правки
   architecture, `CLAUDE.md`, followups, `docs/backend/{README,confirmation,domain/turns}.md`. Дальнейшие правки —
   поверх, происхождение видно в истории. Коммит: `[AG-0055] docs: черновик D87 и docs/backend (другая сессия)`.

4. **`contract/` (коммит `[AG-0055] contract: v0.1 — шесть схем из openapi.yaml`, D28).**
   - `contract/VERSION` — `0.1`.
   - `contract/README.md`: состав; `VERSION` покрывает только схемы — календарь и векторы — данные, новый год
     версию не поднимает; правило `$ref` (относительные пути между файлами); изменение схемы — новая версия,
     запись в `decisions.md`, `contract_test`.
   - Шесть файлов `contract/<имя>.schema.json`: корневая схема + подтипы в `$defs`, `$schema` 2020-12, без
     абсолютных `$id`:
     - `facts` — `Facts` и вложенное, `YesNoUnknown`, `Period`, `YearPeriod`, `MonthPeriod`;
     - `turn_request` — `TurnRequest`, `BlockId`, `Answer`, `AnswerValue`, `FollowUpAnswer`, `MultiFollowUpAnswer`;
     - `turn_result` — `TurnResult`, `Gist`, `NeedInfoResult`, `ReadyResult`, `StopResult`;
     - `plan` — `PlanContent`, `PlanBlock`, `PlanWarning`, `PlanStep`, `StepAlternative`, `StepLink`,
       `StepCondition`, `Deadline`, `PlanDocument`;
     - `catalog_item` — `CatalogItem`, `Catalog`, `CatalogGroup`, `Addressee`, `TemplateId`;
     - `question` — `Question`, `QuestionOption`, `QuestionField`, `QuestionFollowUp`, `QuestionShowIf`,
       `QuestionBank`, `QuestionBlock`, `BlockInstruction`, `BlockNote`, `QuestionId`.
     Правило раскладки: схема, достижимая только из HTTP-ресурсов, остаётся в `openapi.yaml` (`Plan`, `Case`,
     `FactsPatch`, `CaseDigest`…); достижимая из нескольких корней — у владельца по списку выше. Итоговую
     раскладку (в том числе `BailiffReaction`, `Clarification`) разработчик определяет по графу `$ref` и фиксирует
     в dev-notes.
   - Формат: 20 `#`-комментариев из схем → `$comment`; `x-pii`, прочие `x-*` и `example` — как были.
   - Схемы данных: `contract/calendar/calendar.schema.json`; `contract/vectors/deadlines.schema.json`
     (ссылается на `../plan.schema.json#/$defs/Deadline` и `../facts.schema.json`).
   - `docs/api/openapi.yaml`: перенесённые компоненты → алиасы `Facts: {$ref: '../../contract/facts.schema.json'}`
     и т. п. для всего, на что ссылаются HTTP-схемы; абзац шапки о схемах дела и хода — «живут в `contract/`
     (AG-0055, D88)».
   - Сверка смысла — разовый Dart-скрипт в scratch, не коммитится: раскрывает все `$ref` у перенесённых
     компонентов в `openapi.yaml` с `HEAD` и в новом наборе, сравнивает канонический JSON без `$comment`.
     Итог — в `03-dev-notes.md`. Расхождение — правится перенос, не схема.
   - `test/config/contract_version_test.dart` (приложение): `File('contract/VERSION')` == `appContractVersion`.
     Комментарий в `lib/config/contract_config.dart`: копия `contract/VERSION`, совпадение держит тест.

5. **`contract_test` (коммит `[AG-0055] contract_test: статическая проверка контракта и данных`).**
   - Новый чистый Dart-пакет `tool/contract_test/`: `pubspec.yaml` (`resolution: workspace`; dev — `test` 1.31.1,
     `json_schema` точный пин 5.2.x, `yaml` точный пин той версии, что уже в `pubspec.lock`); совместимость —
     `fvm dart pub get` и прогоном, не по changelog. `analysis_options.yaml` — как у `alimony_core`.
   - Корневой `pubspec.yaml`: пакет в `workspace:`; `tool/contract_test` — в пути `analyze:dcl`. `test:dart`
     подхватывает пакет сам (`flutter: false`, есть `test/`).
   - Тесты:
     - `schemas_test` — восемь схем (`contract/*.schema.json`, календарь, векторы) компилируются с явным
       черновиком 2020-12; `$ref` между файлами — через провайдер по пути файла; `format` — только аннотация.
     - `refs_test` — каждый `$ref` в `docs/api/openapi.yaml` и `contract/**` ведёт в существующий файл
       и существующий JSON-указатель. Свой резолвер, от валидатора не зависит.
     - `data_test` — каждый `contract/calendar/ru/*.json` проходит `calendar.schema.json`, `year` совпадает
       с именем файла; `contract/vectors/deadlines.json` проходит `deadlines.schema.json`.

6. **Доки календаря и контракта (коммит `[AG-0055] docs: календарь и contract/ — D87, D88, Q12`).**
   - D87: пункт о сроках — календарь `contract/calendar/`, векторы `contract/vectors/` (AG-0055); убрать «до
     переноса календарь остаётся константой, перенос — отдельной задачей». Заголовок D87 и «пока копия» (Q96) —
     в части 2.
   - Новое **D88**: `contract/` — шесть схем JSON Schema 2020-12 в JSON (почему не YAML), общие типы у владельца,
     алиасы в `openapi.yaml`, календарь и векторы — данные вне `VERSION`, Dart-календарь — копия под тестом.
     Шапка реестра — D1–D88.
   - Пометка на D54 «Уточнено D87, D88: календарь — данные, Dart — копия».
   - architecture §6 (календарь — JSON и копия в ядре, векторы) и §7 (ссылка на `contract/`).
   - open-questions: Q12 ✅ — регламент: источник — постановление о переносе и ст. 112 ТК; обновление — PR
     в сентябре–октябре (JSON, Dart, векторы на границу года). followups §13 — пункт о календаре закрыт.
   - `CLAUDE.md`: «Источник истины» п. 1 (`contract/` есть, `$ref` из `openapi.yaml`); структура
     (`contract/calendar`, `contract/vectors`, `tool/contract_test`); строка Q12 таблицы — убрать.
   - `docs/testing.md` — `contract_test` и векторы сроков: что проверяют, как запускать.
   - `/meta`: сверить `Meta` в `openapi.yaml` с D87 (поля, `min_app_version` как порог `426`, без авторизации).

7. **Чистка предпроекта (коммит `[AG-0055] docs: чистка предпроекта (followups §7)`).**
   - `product-spec.md`: §5.1 и §6 — строкой «отменён — D41»; §5.3 без «фикстур из предпроекта»; глоссарий.
   - `decisions.md` (реестр не переписываем, только пометки «Отменено D41 / D87» или «Пересмотрено»): D2, D21, D23,
     D24; D4 — ключ модели только на бэкенде, режима `preproject` нет; D17 — `InProcess` и `preproject` отменены,
     остаются `Mock` / `Remote` и `FLAVOR`.
   - `open-questions.md`: Q18 ✅ — `FLAVOR=dev|prod`, `APP_MODE` нет; Q6 → «шаблоны по каталогу»; Q15 — без
     привязки к предпроекту; Q1 — ключ нужен бэкенду, блокирует только оркестрацию; риск «Расползание
     предпроекта» — закрыт.
   - `CLAUDE.md` целиком: вводный абзац; «Архитектура — минимум» (`Mock` / `Remote`); запрет 1 (ключ — только
     на бэкенде) и запрет 7 (рендер — на бэкенде); «Режимы запуска» → `FLAVOR` и команды melos; «Работа
     с моделью» → «на бэкенде», ссылка на `docs/backend/` (оркестрация — часть 3); «Предпроект — порядок работ» →
     ссылка на `docs/backend/roadmap.md` (файл — в части 2); таблица открытых решений — без Q12, Q18, Q9
     переформулирован (реквизиты — только в `transient_facts`, D61); «Когда сомневаешься»; список доков.
   - Доки: `testing.md` (харнесс и golden-кейсы модели — в репозитории бэкенда, D87), `install.md`, `README.md`,
     `architecture.md`, `documents-spec.md`, `design-documentation.md` §2, `design.md`,
     `code_rules/architecture.md`, `code_rules/di.md`, `code_rules/golden_tests.md`.
   - Комментарии в коде: `tool/check_ui_kit.dart`, `modules/ui_kit/lib/theme/alg_theme.dart`,
     `lib/alimentgo_app.dart`, `lib/app_bootstrap.dart` (Q18 закрыт).
   - Роли (в git): `.workflow/roles/_project.md`, `planner.md`, `developer.md`, `tester.md`, `reviewer.md`,
     `mr-reviewer.md`, `analyst.md` — без `InProcess`, предпроекта и харнесса на Dart; харнесс и модель —
     в репозитории бэкенда.
   - followups §7 → «Сделано в AG-0055».

## Затрагиваемые модули и файлы
- `contract/` (новое): `VERSION`, `README.md`, `facts|turn_request|turn_result|plan|catalog_item|question.schema.json`,
  `calendar/calendar.schema.json`, `calendar/ru/2026.json`, `calendar/ru/2027.json`, `vectors/deadlines.json`,
  `vectors/deadlines.schema.json`.
- `modules/alimony_core`: `lib/calendar/ru_production_calendar_2026.dart` (комментарий),
  `lib/calendar/ru_production_calendar_2027.dart` (новый), `lib/domain/working_day_calendar.dart`,
  `lib/alimony_core.dart`; `test/support/contract_paths.dart`, `test/calendar/calendar_json_sync_test.dart`,
  `test/vectors/deadline_vectors_test.dart`.
- `tool/contract_test/` (новый пакет); корневой `pubspec.yaml` (`workspace:`, `analyze:dcl`).
- `docs/api/openapi.yaml`; `lib/config/contract_config.dart`; `test/config/contract_version_test.dart`.
- Доки: `CLAUDE.md`, `README.md`, `docs/decisions.md`, `docs/open-questions.md`, `docs/followups.md`,
  `docs/product-spec.md`, `docs/architecture.md`, `docs/testing.md`, `docs/install.md`, `docs/documents-spec.md`,
  `docs/design-documentation.md`, `docs/design.md`, `docs/code_rules/{architecture,di,golden_tests}.md`.
- Комментарии: `tool/check_ui_kit.dart`, `modules/ui_kit/lib/theme/alg_theme.dart`, `lib/alimentgo_app.dart`,
  `lib/app_bootstrap.dart`. Роли: `.workflow/roles/*.md`.

## Вне scope
- **Проверка живых моков Mockoon по договору** — эпик «Стыковка фронта» роадмапа (часть 2). Подход для эпика:
  «развёрнутое» окружение — каждый ответ отдельным роутом без правил; образ `mockoon/cli:9.9.0` (как
  в `mockoon/Dockerfile`); тело — по `openapi.yaml` (метод, путь, статус); каждый ответ либо проверен, либо
  в явном списке пропусков с причиной; ветки на глобальных переменных — в начальном состоянии. Отдельный melos-
  скрипт, нужен Docker. Отвергнуто: синтез запросов по правилам, рендер шаблонов на Dart, Prism.
- Проверка `question_bank/v*.json` и каталога по схемам `contract/` — в тот же эпик.
- CI: `.github/workflows/dart.yml` — шаблон GitHub на чистом Dart; `contract_test` в CI — эпик роадмапа.
- Календарь с сервера, `Remote` и моки `/meta`, кэш справочников по версиям (followups §13).
- Изменение содержимого схем. Найденное противоречие → ⏳ в `open-questions.md` или запись решения, не молча.
- Заголовок D87 и Q96 (репозиторий спеки) — часть 2. Части 2 и 3 целиком.

## Риски и запасные варианты
- **Срок календаря.** С середины декабря сроки уходят в 2027 и пропадают с S8; в `staging` — squash-мерж.
  Если часть 1 не готова к ~10.12 — коммит 1 отдельным PR (cherry-pick на свою ветку).
- **`json_schema` и 2020-12:** кросс-файловые `$ref`, неизвестные ключевые слова (`x-*`, `example`). Запасной
  валидатор — `json_schema_builder`; `refs_test` на своём резолвере от валидатора не зависит.
- **Смысл схем при переносе** (nullable против необязательного, D44): сверка раскрытых схем до и после, отчёт
  в dev-notes.
- **Ошибка ввода 2027:** контрольная сумма `working_days` из официального календаря и проверка дней недели в тесте
  синхронизации.
- **Моки не сторожатся до эпика:** расхождение мока с договором пока ловится только руками; подход для эпика
  зафиксирован выше.
- **Черновик на `staging`:** вторая сессия не пишет в те же файлы до коммита 3.
- **Объём чистки:** итог проверяется grep-ом (критерии ниже), а не просмотром диффа.
- **Пути `../../contract`** сломаются при переезде в репозиторий спеки — одна константа на тестовый пакет.

## Критерии готовности
- `WorkingDayCalendar.ru()` покрывает 2026 и 2027; тест синхронизации с JSON и все векторы трёх видов зелёные.
- `contract/` — шесть схем, `VERSION` `0.1`, схемы данных, `README.md`; `openapi.yaml` ссылается на них через
  `$ref`; сверка раскрытых схем без смысловых расхождений (отчёт в `03-dev-notes.md`).
- `fvm dart run melos run analyze` чист (включая `tool/contract_test`); `fvm dart run melos run test` зелёный —
  `contract_test`, векторы, синхронизация календаря, тест версии контракта.
- D87 поправлен, D88 записано; Q12 и Q18 закрыты, Q1, Q6, Q15 обновлены; followups §7 и §13 — сделано.
- `grep -rni предпроект` вне `.workflow/tasks/` находит только историю: `docs/decisions.md`, `docs/followups.md`,
  `docs/client/` и формулировки закрытых вопросов в `docs/open-questions.md` (Q18, Q20);
  `grep -rn 'InProcess\|APP_MODE\|preproject'` вне той же истории — пусто (уточнено по ревью).
- На устройстве против Mockoon: подача с вручением в конце декабря 2026 → на S8 «ОТВЕТ ДО» с датой в январе 2027,
  а не относительный срок.
