# План реализации — AG-0055

> План ведётся по частям (task.md): **часть 1 «Опора»** (закрыта, в `staging` — PR #47), **часть 2 «Фундамент»**
> (ниже, решения обсуждения 10.12). Часть 3 (оркестрация) дописывается, когда закрыта часть 2. Решения обсуждения 30.11: проверка живых моков — эпиком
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

# Часть 2 — «Фундамент»

> Решения обсуждения 10.12 (пользователь — «как предлагаешь»): все `domain/*` пишутся в части 2, в порядке эпиков
> роадмапа; ответ на вопрос бэкенда, который меняет контракт, — решение + задача «стыковки», контракт и фронт
> меняются вместе в ней; после переезда в репозиторий спеки `docs/backend/` ссылается на `decisions.md`
> и `open-questions.md` этого репозитория абсолютными ссылками; роли `.workflow` под бэкенд — эпик B0 роадмапа;
> часть 1 выпущена в `staging` отдельно (PR #47).

## Подход
- **Только документы и решения**, кода нет. Источник поведения — решения `Dn` и `openapi.yaml` + `contract/`;
  мок — пример, не поведение (`docs/backend/README.md` §4). Юридическую логику клиента не пересказываем —
  ссылки на `rules/`, `question_bank/`, каталог; нет правила — ⏳ вопрос клиенту.
- **Два шага с ревью после каждого:**
  - **2a — каркас:** сверка брифа, роадмап, подготовка репозитория спеки (Q96, заголовок D87), процесс
    `confirmation.md`, `nfr.md`, `mocks.md`, followups §6. После 2a владелец может заводить первые эпики, не
    дожидаясь всех `domain/*`.
  - **2b — поведение:** `domain/*` в порядке эпиков (`auth` → `reference` → `cases` → `submissions` → `turns` →
    `plan` → `history` → `documents`), затем `data-model.md` (выводится из `domain/*`) и закрытие вопросов
    в `confirmation.md`. Один документ — один коммит, вопросы ресурса закрываются в нём же.
- **Единый шаблон `domain/<ресурс>.md`** — по образцу `domain/turns.md`: сущности; операции (вход, проверки,
  эффекты, ответы и коды ошибок); машины состояний и инварианты; расчёты; ПДн и логи; расхождения мока; что
  подтвердить; заметки реализации (не контракт). У каждого правила — `Dn` или `⏳ Qn`.
- **Ответы на вопросы бэкенда** (Q52, Q54, Q56, Q57, Q62, Q64, Q66, Q68, Q69, Q97; Q56 — по согласованию 10.12):
  - предложение фронта принимается — правило в `domain/*`, вопрос ✅ со ссылкой;
  - меняется поведение без смены формы — правило в `domain/*` + решение `Dn`;
  - меняется форма (новый код ошибки, поле, флаг) — решение `Dn` + задача «стыковки» в роадмапе, где контракт
    (`contract_version`, D15) и `Remote`-реализация фронта меняются вместе; в части 2 контракт не трогаем;
  - **решение принимает владелец:** разработчик выносит предложение и вопрос, а не выбирает сам.
- **Отвергнуто:** `domain/*` только для первых эпиков (меньше устаревает, но расходится с анализом); правка
  контракта сразу в части 2 с фронтом «следом» (контракт и приложение расходятся на время).

## Шаги

### 2a — каркас

0. **Старт и база.** Начинать после мержа AG-0054 в `staging`: там контракт `0.2` (D89), якоря сроков,
   `addMonths`, вопросы `on_demand`, Q99–Q103 — от них зависят `submissions`, `plan`, `turns`. Ветка
   `tech/AG-0055` заново от `staging` (старая влита PR #47). Перед документами прочитать D89 и Q99–Q103.
1. **Сверка брифа `docs/backend/README.md` с частью 1** (список ревью «Вне scope»):
   - §1, шапка — «контракт ведёт этот (D87)» → репозиторий спеки (шаг 2);
   - §3 `calendar` — не ⏳ Q12: `contract/calendar/`, векторы `contract/vectors/` (D88);
   - §4 иерархия истины — с `contract/` (D88): решения и `domain/*` → `contract/` + `openapi.yaml` → architecture → мок;
   - §5 «Решения D41–D87» → актуальный диапазон; §6 — статусы документов пакета, `spec-repo.md`, `roadmap.md`;
   - §8 — «потом `contract/`» и «пока копия» → `contract/` есть, получение — репозиторий спеки (Q96);
   - упоминание `contract_version` — текущая (`0.2`).
2. **D87 и Q96.** Пометка на D87 «Уточнено (AG-0055, часть 2)»: контракт и общие материалы — отдельный репозиторий
   спеки, подключённый к фронту и бэку сабмодулем (Q96, вариант «в»); до переезда — здесь. Q96 ✅ со ссылкой на
   `spec-repo.md`. Комментарии «переедет в репозиторий спеки» (`contract/README.md`, `contract_paths.dart`,
   `contract_files.dart`) с этим сходятся — проверить.
3. **`docs/backend/spec-repo.md` — подготовка репозитория спеки** (сам переезд — эпик роадмапа):
   - **состав:** `contract/` (с календарём и векторами), `docs/api/openapi.yaml`, `rules/`, `catalog/`,
     `question_bank/`, `docs/client/`, `docs/backend/`; что остаётся здесь — `decisions.md`, `open-questions.md`,
     `followups.md`, доки приложения, `mockoon/`, `tool/contract_test`;
   - **раскладка путей — как сейчас** (`contract/`, `docs/api/`): относительные `$ref` `openapi.yaml` → `contract/`
     переживают переезд без правок;
   - **подключение:** сабмодуль в фронте и бэке (путь, например `spec/`); что меняется на стороне фронта —
     константы `contract_paths.dart`, `contract_files.dart`, ссылка `Dockerfile` Mockoon на `question_bank/`,
     ссылки в `CLAUDE.md`; на стороне бэка — пути кодогена и тестов векторов;
   - **ссылки:** из спеки на `decisions.md` / `open-questions.md` — абсолютные на этот репозиторий; `Dn` и `Qn`
     текстом остаются;
   - **поток изменений:** PR в спеке → обновление сабмодуля во фронте и бэке в той же задаче; тег спеки по
     `contract/VERSION`; кто и где гоняет проверки (`contract_test` фронта — по сабмодулю; тесты соответствия
     и векторы — в CI бэка);
   - **шаги переезда** для эпика: перенос с историей путей (`git filter-repo`), сабмодули, правка путей,
     проверки, удаление старых каталогов; риски: доступ к приватному сабмодулю в CI и сборке Mockoon на Render,
     сабмодули в сессиях Claude Code.
4. **`docs/backend/roadmap.md` — эпики B0…Bn** (номера AG — при `/task:new`):
   - **B0** — роли и шаблоны `.workflow` под задачи бэкенда (Python), репозиторий бэкенда, его CI и тест
     соответствия схеме;
   - **блок «Фундамент» (product-spec §5.2):** вход и аккаунт; справочники и `/meta` с `X-Contract-Version` / `426`;
     дела и `facts`; подачи, треки и `next_action` (календарь и векторы); ход с подменяемым оркестратором (D3,
     D87); версии плана; история; документы и рендер;
   - **блок «Оркестрация»** — по спецификации части 3; **«Документы и трекинг»**, **«Стабилизация»** — по §5.2;
   - **«Стыковка фронта»:** переход с Mockoon на стенд; проверка живых моков по договору (подход — часть 1,
     «Вне scope»), `question_bank` и каталог против схем; `contract_test` в CI; задачи стыковки по решениям,
     меняющим контракт (шаги 2b);
   - **«Переезд в репозиторий спеки»** — по `spec-repo.md`;
   - у эпика: цель, операции из таблицы `confirmation.md` (каждая из 32 — ровно в одном эпике), зависимости,
     разделы спецификации, инфраструктурные ⏳, которые решаются в нём (хостинг под 152-ФЗ, СУБД, хранилище файлов,
     почта), DoD (тест соответствия зелёный → `confirmed`).
5. **`confirmation.md` — процесс:** правило закрытия вопросов (подход выше: принято / поведение + `Dn` / форма →
   задача стыковки); счётчики сверить с `openapi.yaml` (32 операции, 11 схем со своим статусом); колонка
   «Документ» — по мере 2b; «Подтверждено» — пусто до эпиков.
6. **`docs/backend/nfr.md`:** ПДн и 152-ФЗ (локализация, удаление аккаунта и сроки хранения — D71), логи
   (запреты 2 и 8: `compact_facts`, id, метрики), ключ модели (только сервер, хранение секретов), окружения
   (dev / stage / prod, Mockoon, QA-сборки `FLAVOR=dev`), мониторинг и алерты, бэкапы, лимиты (`429 rate_limited`);
   выбор хостинга, СУБД, хранилища и почты — ⏳ с привязкой к эпику и критериями, без выбора.
7. **`docs/backend/mocks.md`:** роль мока (пример, не поведение); запуск — ссылкой на `install.md`, без дубля;
   каталог демо-дел (`case_id` → сценарий) и мок-ходов (`mock-*`) — таблицы собрать скриптом из
   `mockoon/alimentgo_mock.json`, не руками; правила выбора ответа (слова в `message`, номер запроса); известные
   расхождения с контрактом — ссылками на `domain/*`; как мок обновляется при смене контракта.
8. **followups §6** — закрыть: `draft` в `openapi.yaml` не осталось (все 32 операции — `proposed`).
9. **Ревью 2a.**

### 2b — поведение
Каждый документ — по шаблону, с «Что подтвердить» и «Расхождения мока»; вопросы — по правилу подхода; находки
мока — в документ, правка мока — в эпике стыковки.

10. **`domain/auth.md`** — D41–D43, D51, D70, D71: регистрация и код из письма (срок, повтор, `429`), вход, refresh,
    выход (без Authorization, идемпотентный `204`), профиль и `Account.counts`, удаление в два шага (`400
    invalid_password`, `429`); Q66, Q68.
11. **`domain/reference.md`** — каталог и группы (D60), банк вопросов и блоки (D74, D89: `on_demand`, `ask`,
    `show_if`), справочные PDF (D83), `/meta` (D87), версии как ключ кэша (D53, D54), `X-Contract-Version` и
    `426` (D70); Q59 (в части хранения).
12. **`domain/cases.md`** — дела и `facts`: JSON Merge Patch с тремя состояниями поля (D44), отложенное создание
    (D45, D50), гость и перенос (D43, D51), правка готового дела и скрытые поля (D84, `writ_sent`), статусы
    и `409 case_archived`, удаление (D70); `CaseSummary`: `digest`, `next_action` на дату запроса, счётчики
    (D68, D69) — порядок повода считает сервер; Q54, Q56, Q57, Q62, Q64, Q66.
13. **`domain/submissions.md`** — `id` подач (D63), треки и `due_at` (13 рабочих дней D86, календарь и векторы
    `contract/`, правило выбора подачи — architecture §6), состояния и выходы трека, ответы пристава (D67), виды
    отказа (D75), якоря сроков и месяцы (D89, Q103), почта без вручения; Q53 (клиенту — не закрывается), Q54.
14. **`domain/turns.md` — доработка:** Q97 (1)–(6) — предложения владельцу, решения по правилу подхода (новые
    коды и признак повтора — форма → задача стыковки); Q69 по ходу (лимит, TTL текста, `turn_expired`,
    `TurnDigest`, проверка `gist` на ПДн, раунды блока); D89 (ход «по кнопке шага», стирание скрытого `show_if`);
    ссылки на `contract/turn_result` (`ModelTurnResult`, D88) для модельной формы.
15. **`domain/plan.md`** — версии и `stale` (D14), `missing_fields` (D61, Q52 — материал `plan-missing-fields.md`
    вливается сюда, файл — в историю или удалить с пометкой в README §6), блоки и их состояния (D74, D77, D85),
    `warnings` / `notes` / `howto` (D82, D83), `switch_status` (D84), якоря (D89); Q43, Q52, Q62.
16. **`domain/history.md`** — виды событий, склейка подач дня (D79), подготовленные документы (D80, склейка
    повторов), курсоры, лента разборов (D72); Q69.
17. **`domain/documents.md`** — рендер (D6, D19, D20, `documents-spec.md`), `transient_facts` (D61, Q9),
    `missing_fields` и `422 field_messages` (Q52), ссылки на файл с `expires_at`, архив «Скачать все» — на
    устройстве (D56); Q7, Q51, Q52.
18. **`docs/backend/data-model.md`** — логические сущности и инварианты из `domain/*` (аккаунт, токены и коды,
    дело и `facts`, подачи и треки, ход, версия плана и состояния блоков, документ и файл, событие, ключ
    идемпотентности, версии справочников), связи, что вычисляется на запрос, а что хранится; без выбора СУБД.
19. **Закрытие вопросов:** `confirmation.md` — колонка «Документ» по всем 32 операциям; `open-questions.md` —
    Q52, Q54, Q56, Q57, Q62, Q64, Q66, Q68, Q69 и Q97: ✅ со ссылкой на раздел `domain/*` или «решение `Dn` + задача
    стыковки»; новые решения — `D9x` после номеров AG-0054; README §6 — статусы; `CLAUDE.md` — строка
    `docs/backend/` в структуре и списке доков.
20. **Ревью 2b.**

## Затрагиваемые модули и файлы
- Новое: `docs/backend/{roadmap,spec-repo,nfr,mocks,data-model}.md`,
  `docs/backend/domain/{auth,reference,cases,submissions,plan,history,documents}.md`.
- Правки: `docs/backend/README.md`, `docs/backend/confirmation.md`, `docs/backend/domain/turns.md`,
  `docs/backend/plan-missing-fields.md` (вливается в `domain/plan.md`), `docs/decisions.md` (пометка D87, новые
  `D9x`), `docs/open-questions.md` (Q52–Q69 из списка, Q96, Q97), `docs/followups.md` (§6), `CLAUDE.md`.
- Код, `contract/`, `openapi.yaml`, моки — **не меняются** (кроме явной находки-ошибки, согласованной с владельцем).

## Вне scope
- Часть 3: `orchestration.md`, спецификация харнесса на Python, Q22.
- Сам переезд в репозиторий спеки, код бэкенда, выбор инфраструктуры — эпики роадмапа.
- Изменения формы контракта и `Remote`-реализаций по ответам на вопросы — задачи стыковки.
- Роли `.workflow` под бэкенд — эпик B0.
- Проверка живых моков по договору, `contract_test` в CI — эпик «Стыковка фронта».
- Вопросы клиенту (Q53, Q99–Q103 и др.) — не закрываются, только ссылки.

## Риски и запасные варианты
- **AG-0054 не влита** — спецификация писалась бы на контракте `0.1` и конфликтовала бы с D89 и Q99–Q103 по номерам.
  Запасной: начать с шагов 1–4 и 6–8 (от контракта не зависят), `submissions`, `plan`, `turns` — после мержа.
- **Объём** — около 10 документов, 2–3 тыс. строк: ревью после 2a и после 2b; документ — коммит.
- **Спецификация по моку:** логика из фикстур уходит в доки «как в моке». Правило: источник — `Dn`, мок —
  пример; расхождение — в раздел документа.
- **Решения за владельца:** по Q52–Q69, Q97 разработчик готовит предложение и ждёт ответа — без него документ
  не закрывается, вопрос остаётся ⏳ с предложением.
- **Устаревание:** роадмап и `domain/*` отстают от фронта, который продолжает менять API. Правило
  «новый `proposed` → строка в `confirmation.md` и раздел `domain/*`» — в процесс (`confirmation.md`) и в роли
  аналитика / планировщика (эпик B0).
- **Сабмодуль** — неудобство для CI, Render и сессий Claude Code; в `spec-repo.md` — с запасным вариантом
  (копия с проверкой коммита, Q96 «а»).

## Критерии готовности
- Все документы списка есть, `domain/*` — по шаблону; у каждого правила поведения — `Dn` или `⏳ Qn`.
- Каждая из 32 операций `openapi.yaml` — в таблице `confirmation.md` со ссылкой на раздел `domain/*` и ровно
  в одном эпике `roadmap.md` (сверка скриптом в scratch, не в репозитории).
- Q52, Q54, Q56, Q57, Q62, Q64, Q66, Q68, Q69, Q96, Q97 — закрыты или с решением и задачей стыковки; новые `Dn`
  записаны; followups §6 закрыт; D87 с пометкой.
- В `docs/backend/` нет «⏳ Q12», «потом `contract/`», «пока копия», устаревшего диапазона решений.
- Контракт, `openapi.yaml`, код не изменились; `fvm dart run melos run analyze` и `tool/contract_test` зелёные.
- Ревью 2a и 2b пройдены.
