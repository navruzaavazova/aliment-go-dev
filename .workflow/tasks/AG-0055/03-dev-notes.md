# Заметки разработки — AG-0055

> Часть 1 «Опора». Части 2 и 3 — отдельными итерациями плана и разработки, заметки дописываются сюда же.
> Ветка `tech/AG-0055`, шесть коммитов от `staging` (`aa70bea`), не запушена.

## Что сделано
- **Шаг 0.** Ветка `tech/AG-0055`; черновик другой сессии переехал в неё незакоммиченным.
- **Шаги 1–2 — календарь и векторы** (`ddbc7aa`, только код и данные):
  - `contract/calendar/ru/2026.json`, `2027.json` — источник истины: ст. 112 ТК РФ, ПП РФ № 1466 от 24.09.2025
    (2026) и № 1187 от 17.09.2026 (2027); `working_days` 247 в обоих — контрольная сумма;
  - `ruProductionCalendar2027` в ядре, `WorkingDayCalendar.ru()` — 2026 и 2027, экспорт в `alimony_core.dart`;
  - `calendar_json_sync_test` — ядро покрывает ровно годы из JSON, день за днём совпадает с ним, будни/выходные
    в нужных списках, число рабочих дней = `working_days`;
  - `contract/vectors/deadlines.json` — 36 векторов: 15 `working_days`, 16 `deadline`, 5 `writ_initiation`;
    раннер `deadline_vectors_test`, сравнение в JSON-форме вектора (ISO-дата или `null`);
  - путь к `contract/` — одна константа `test/support/contract_paths.dart`.
- **Шаг 3 — черновик другой сессии как есть** (`24b5b5b`): D87, Q16, Q96, Q97, `/meta` → `proposed`, architecture,
  `docs/backend/{README,confirmation,domain/turns}.md`; вместе с ним — `task.md`, `01-analysis.md`, `02-plan.md`.
- **Шаг 4 — `contract/` v0.1** (`34a16fb`): шесть `*.schema.json` (2020-12, подтипы в `$defs`), `VERSION`,
  `README.md`, схемы данных `calendar/calendar.schema.json` и `vectors/deadlines.schema.json`; в `openapi.yaml` —
  11 алиасов, шапка и разделители; тест `appContractVersion == contract/VERSION`.
- **Шаг 5 — `tool/contract_test`** (`b108f6a`): 41 тест — схемы компилируются, все `$ref` и `discriminator.mapping`
  разрешаются, данные проходят свои схемы; пакет в workspace и в `analyze:dcl`.
- **Шаг 6 — доки календаря и контракта** (`2941f06`): D88, правка D87 (календарь, `contract/`), пометка на D54,
  Q12 ✅ с регламентом обновления, followups §13, architecture §6 и §7, `CLAUDE.md`, `testing.md`; `/meta` сверен
  с D87 — правка формулировок.
- **Шаг 7 — чистка предпроекта** (`ff97854`): пометки на D2, D4, D17, D21, D23, D24; Q18 ✅, Q1, Q6, Q15, риск;
  `product-spec`, `CLAUDE.md`, `README`, `install`, `testing`, `documents-spec`, `design-documentation`,
  `code_rules/`, три комментария в коде, роли и шаблоны `.workflow`, `.claude/commands/role/tester.md`;
  followups §7 закрыт.

## Отклонения от плана
| Пункт плана | Что сделано вместо | Почему |
|---|---|---|
| Шаги 1–2: «существующие unit-тесты ядра остаются как есть» | Четыре теста «вне календаря» (`working_day_calendar`, `deadline_resolver` ×2, `writ_initiation_deadline`) сдвинуты на границу 2027 → 2028; случаи 2026 → 2027 теперь дают даты | С 2027 в календаре прежнее ожидание `null` неверно |
| Шаг 4: перенос `turn_result` «без изменения содержимого» | `contract/turn_result` — **форма модели**: у `ready` — `PlanContent`. HTTP-формы `TurnResult`, `ReadyResult` с `Plan` и сам `Plan` остались в `openapi.yaml` без изменений | HTTP `ReadyResult` ссылается на `Plan` с полями бэкенда — для `response_format` модели это неверная схема. Так записано в комментарии `openapi.yaml` к `TurnResult`, architecture §7.5 и `CLAUDE.md`. Подтверждено пользователем 30.11, D88 |
| Шаг 4: владельцы общих типов (`BlockId`, `StepLink`, ответы — не названы) | `AnswerValue`, `FollowUpAnswer`, `MultiFollowUpAnswer` → `facts`; `BlockId`, `StepLink` → `question` | Зависимости файлов без циклов: `StepLink` в `plan` + `BlockId` в `question` давали цикл `plan` ↔ `question` |
| Шаг 4: алиасы — только для имён | Две ссылки вглубь `#/components/schemas/Facts/properties/submissions/items` (`addSubmission`, `updateSubmission`) → `../../contract/facts.schema.json#/properties/submissions/items` | Нашла сверка смысла: после переноса они вели в пустоту. `Submission` в `$defs` не выделяла — это уже перестройка схемы |
| Шаг 4: векторы с `$comment` вверху | Ключ `description` | В файле данных `$comment` — имя свойства, а схема данных закрыта `additionalProperties: false` |
| Шаг 7: product-spec §5.1 и §6 «до строки» | §5.1 — надгробие с сохранённым номером; §6 → «Критерии качества ответа модели» (ожидания харнесса), привязки к предпроекту сняты, номера критериев сохранены | На критерии ссылаются Q2, Q6, `testing.md`, architecture, `documents-spec.md`; свёртка сломала бы их и выбросила критерии клиента, нужные харнессу. Так же — надгробие design-documentation §2 |
| Шаг 7 — не было | `install.md`, «Моки или сервер»: встроенных моков нет, фичи всегда идут на выбранный сервер; переключатель `MockDataPolicy` — заготовка olamiz | Расхождение с кодом: `MockDataPolicy` ни одна фича не спрашивает. Записано и в закрытии Q18 |
| Шаг 7: заголовки разделов `CLAUDE.md` | «Режимы запуска» → «Запуск», «Работа с моделью» → «Модель», «Предпроект — порядок работ» → «Порядок работ» | Содержание разделов сменилось целиком |

## Ключевые решения
- **2027 — первый год с рабочей субботой:** «перенос с субботы 20.02 на понедельник 22.02» делает сб 20.02 рабочей,
  поэтому `working_weekends` непустой. Счёт сходится с официальным: 261 будний − 15 нерабочих + 1 = 247.
- **Ожидания векторов посчитаны независимо от ядра** — скриптом на Python по тем же JSON (scratch, не в репо):
  векторы, снятые с Dart-реализации, проверяли бы сами себя. Вручную сверены, например, 13 рабочих от 02.11.2026 →
  20.11.2026 и от 21.12.2026 → 18.01.2027.
- **Синхронизация календаря — по поведению, а не по константам:** тест сравнивает `isWorkingDay` день за днём,
  константы ядра приватны и могут хранить лишнее без последствий.
- **Сверка переноса схем:** разовый скрипт (scratch) раскрыл все `$ref` в `openapi.yaml` с `HEAD` и в новом наборе
  `openapi.yaml` + `contract/` — 79 сравнений (каждый компонент, `paths`, `responses`, `parameters`), расхождений 0.
  Отрицательная проверка: `maxLength` 80 → 81 в `Gist` дал 11 расхождений.
- **`contract_test`:** проверка ссылок — свой резолвер, от валидатора не зависит; `json_schema` 5.2.2 с явным
  черновиком 2020-12 (по умолчанию draft 7), `format` — аннотация; `yaml` 3.1.4 — та же версия, что уже была
  в lock; YAML 1.2 — `yes`, `no` и даты без кавычек остаются строками. Отрицательная проверка: сломанная ссылка
  в `plan.schema.json` роняет прогон.
- **`appContractVersion` — константа + тест**, а не чтение файла при сборке: генерация ради одной строки дороже.
- **Q12 закрыт регламентом:** постановление выходит обычно в сентябре–октябре — PR с JSON года, Dart-копией
  и векторами на новую границу года.

## Затронутые файлы
- `contract/` (новое): `VERSION`, `README.md`, `{facts,turn_request,turn_result,plan,catalog_item,question}.schema.json`,
  `calendar/calendar.schema.json`, `calendar/ru/2026.json`, `calendar/ru/2027.json`, `vectors/deadlines.json`,
  `vectors/deadlines.schema.json`.
- `modules/alimony_core`: `lib/calendar/ru_production_calendar_2026.dart`, `lib/calendar/ru_production_calendar_2027.dart`
  (новый), `lib/domain/working_day_calendar.dart`, `lib/domain/writ_initiation_deadline.dart`, `lib/alimony_core.dart`;
  `test/support/contract_paths.dart`, `test/calendar/calendar_json_sync_test.dart`,
  `test/vectors/deadline_vectors_test.dart` (новые); `test/domain/{working_day_calendar,deadline_resolver,writ_initiation_deadline}_test.dart`.
- `tool/contract_test/` (новый пакет); `pubspec.yaml` (workspace, `analyze:dcl`), `pubspec.lock` (`json_schema`,
  `quiver`, `rfc_6901`, `uri`).
- `docs/api/openapi.yaml`; `lib/config/contract_config.dart`, `lib/app_bootstrap.dart`; `test/config/contract_version_test.dart` (новый).
- Доки: `CLAUDE.md`, `README.md`, `docs/{decisions,open-questions,followups,product-spec,architecture,testing,install,documents-spec,design-documentation}.md`,
  `docs/code_rules/{architecture,di,golden_tests}.md`; черновик другой сессии — `docs/backend/{README,confirmation}.md`,
  `docs/backend/domain/turns.md`.
- Workflow: `.workflow/roles/{_project,analyst,planner,developer,tester,reviewer,mr-reviewer}.md`,
  `.workflow/templates/dev-notes.md`, `.claude/commands/role/tester.md`.

## Проверка
- analyze: `fvm dart run melos run analyze` → 0 issues (analyzer, dart_code_linter с `tool/contract_test`, bloc_lint,
  l10n, кит — 899 файлов).
- test: `fvm dart run melos run test` →
  - чистый Dart: `core_contracts` 30, `network` 83, `alimony_core` 193, `contract_test` 41 — зелёные;
  - Flutter-пакеты: `intake` 823, `plan` 405, `cases` 243, `case_data` 240, `turn` 240, `navigation` 129,
    `situation` 122, `documents` 120, `common_base` 105, `reference` 84, `debug_service` 76, `history` 71,
    `submissions` 66, `profile` 60, `tokens` 51, `app_update` 15 — зелёные;
  - падают только golden-снимки `auth` (27) и `ui_kit` (19) — дрейф рендера в этом окружении, пакеты задача
    не трогала;
  - приложение (`fvm flutter test` в корне — melos до него не доходит после падения flutter-пакетов): 50, зелёные.
- Формат: `plan_shown_documents.dart` и его тест форматтер переписал бы и до задачи — давний дрейф, из коммита 1
  убран, не тронут.
- **На устройстве: не прогонялось** — устройства в сессии нет. Для тестировщика это блокер по пункту DoD
  «срок в январе 2027»: `FLAVOR=dev` против Mockoon, S8 → документ с шагом 13 рабочих дней → S9 → «Отметить» →
  форма подачи S4.5b, дата вручения 21.12.2026 → подпись срока ответа 18.01.2027 (`dueAfterDelivery`); до задачи
  подписи не было — дата вне календаря. Плюс любой срок плана, уходящий за 31.12.2026, показывается датой.
- Харнесс: не применим — модель и промпт не тронуты; модельная форма `contract/turn_result` — для будущего бэкенда.

## Ревьюверу смотреть особо
- `contract/turn_result` — форма модели, HTTP-итог хода — в `openapi.yaml` (D88): сверить с architecture §7.5
  и комментарием над `TurnResult`.
- Раскладка общих типов и направление зависимостей файлов `contract/` (D88, `contract/README.md`).
- Глубокие ссылки `addSubmission` / `updateSubmission` в `contract/facts.schema.json#/properties/submissions/items`.
- Векторы: несколько ожиданий пересчитать вручную по `contract/calendar/` — они не сняты с Dart.
- product-spec §6 — не свёрнут, переименован (отклонение от анализа).
- `CLAUDE.md` — крупная переработка разделов «Архитектура», «Запреты» 1 и 7, «Запуск», «Модель», «Порядок работ»;
  роли `.workflow` — по ним работают следующие сессии.
- `tool/contract_test/test/support/contract_files.dart` — нормализация корня репозитория (`Uri.resolve`):
  без неё проверка «ссылки только внутрь `contract/`» сравнивала бы `tool/contract_test/../..` с нормализованными путями.

## Известные ограничения / TODO
- **Моки Mockoon с договором не сверяются** — эпик «Стыковка фронта» роадмапа (часть 2); подход — в `02-plan.md`,
  «Вне scope». Туда же — `question_bank/v*.json` и каталог против схем `contract/`.
- CI нет: `.github/workflows/dart.yml` — шаблон GitHub; `contract_test` в CI — эпик роадмапа.
- `Submission` не выделен в `$defs` `facts` — глубокая ссылка; кандидат на следующую версию контракта.
- Заголовок D87 («контракт ведёт этот репозиторий») и Q96 — часть 2; `CLAUDE.md` и `README.md` ссылаются на роадмап
  в `docs/backend/` — файл появится в части 2.
- Календарь 2028 — по регламенту Q12, когда выйдет постановление (осень 2027).
- Если часть 1 не попадёт в `staging` к ~10.12 — коммит `ddbc7aa` (календарь) отдельным PR: с середины декабря
  сроки уходят в 2027.
- Переключатель «Встроенные моки» (`MockDataPolicy`) в дебаг-меню ни на что не влияет — убрать или задействовать
  отдельной задачей (не в scope).
- Части 2 («Фундамент») и 3 (оркестрация) — впереди.
