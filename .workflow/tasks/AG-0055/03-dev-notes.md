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

## Исправления по ревью/тестам (итерация 1)

Ревью части 1 (`04-review.md`): 0 критичных, 2 важных, 7 незначительных — исправлены все. Коммиты `d96d42d`
(`contract:`) и `838ecaf`.

**Важные**
- **Правило выбора подачи в векторах и спецификации.** `contract/vectors/deadlines.json` — 39 векторов (было 36):
  - `dl_latest_submission` — свежая подача в середине списка (проходила бы реализация «первая подходящая»);
  - `dl_latest_tie` — равные `submitted_at`, берётся последняя в списке: ожидание 22.10, «первая» дала бы 20.10;
  - `dl_latest_not_delivered` — свежая почтовая подача не вручена → `null`, реализация «сначала отфильтровать
    врученные» дала бы 22.09;
  - `dl_writ_received_missing` разведён: `dl_writ_received_no_date` (лист направлен, даты нет → `null`), а «не
    направлен, но дата есть» — `wi_not_sent` (у срока возбуждения проверка `writ_sent` есть) + `wi_no_date`.
  - architecture §6: при равных `submitted_at` — последняя в списке `facts.submissions`; у выбранной подачи нет
    нужной даты — срока нет, к более старой не откатываемся. Doc-комментарий `PlanSubmissions.latest` правило уже
    содержал. Ожидания — тем же независимым скриптом, в него добавлено правило ничьей.
  - **Отступление от фикса ревью:** вектора «`writ_sent: false` с датой» для `DeadlineResolver` (`kind: deadline`)
    нет. Резолвер на `writ_sent` не смотрит, а по описанию `enforcement.writ_received_at` в контракте дата бывает
    только при `writ_sent: true` — вектор закрепил бы поведение на заведомо неверных фактах. Причины `null`
    разведены: «нет даты» — `dl_writ_received_no_date`, «не направлен» — `wi_not_sent`.
- **Модельная `turn_result` переименована:** `title` → `ModelTurnResult`, `$defs/ReadyResult` → `ModelReadyResult`,
  поправлены `oneOf` и `discriminator.mapping`; описание корня и `contract/README.md` объясняют связь с HTTP-формой;
  комментарий над `TurnResult` в `openapi.yaml`, D88 (почему — коллизия при кодогене), `CLAUDE.md`, имя теста
  в `schemas_test`. `NeedInfoResult`, `StopResult`, `Gist` не тронуты — в API они алиасы. VERSION — `0.1`.
  Повторная сверка раскрытых схем: HTTP API не изменился (2 намеренных расхождения — описания `/meta` из шага 6).

**Незначительные**
- D87: харнесс в `CLAUDE.md` / `testing.md` — «поправлены в AG-0055»; D4: «Q18 закрыт, ⏳ Q15 — без привязки».
- Ссылки на `openapi.yaml` для уехавших схем → `contract/`: `documents-spec.md` (`CatalogItem`), architecture
  (`Facts.blocks` ×2), комментарии `catalog.dart` (`Addressee`) и `date_only_json.dart`, `description`
  `turn_request.schema.json` без «переезжает в contract/». Сверх списка ревью — Q22 («в `openapi.yaml` … помечены
  `x-pii`» → `contract/facts.schema.json`).
- `CLAUDE.md` п. 2: все эндпоинты — `proposed`, путь нового — `draft` → `proposed` → `confirmed`
  (`docs/backend/confirmation.md`); ассеты — только шрифты кита, PDF клиента `reference` скачивает (`GET /guides`,
  D83); «Q1–Q98».
- `min_app_version` — справка для текста обновления и ссылки на стор, не порог; порог один — `426` по
  `X-Contract-Version`: D87, описание `/meta` и новое `description` у `Meta.min_app_version`.
- Q98 — место критерия 8.1 клиента (вопрос клиенту); оговорка критерия 8 в product-spec §6 — «объём ⏳ Q98».
- Проверка `appContractVersion == contract/VERSION` — `tool/contract_test/test/version_test.dart` (чистый Dart,
  первым в `melos run test`, константу читает регулярным выражением; формат объявления поменяется — тест упадёт
  явно); `test/config/contract_version_test.dart` удалён, ссылки в `contract/README.md` и `contract_config.dart`
  поправлены. Отрицательная проверка: `0.2` в константе → тест падает.
- `02-plan.md`, критерий grep: история — это ещё и формулировки закрытых Q18 и Q20 в `docs/open-questions.md`.

**Проверка:** `fvm dart run melos run analyze` — 0 issues; `alimony_core` 196, `contract_test` 42, `core_contracts`
30, `network` 83, `reference` 84, приложение (корень) 49 — зелёные. Flutter-пакеты, которые правки не задели, не
перепрогонялись (из Dart поменялись только комментарии и тесты). На устройстве по-прежнему не прогонялось —
пункт «Тестировщику» в силе.

## Исправления по ревью/тестам (итерация 2)

Повторное ревью: 8 из 9 подтверждены, 1 возвращён частично, 1 новое незначительное — исправлены оба. Коммиты
`8251179` (`contract:`) и `2c0653b`.

- **Векторы: «`writ_sent: false` с датой» для `DeadlineResolver`** — возврат принят: отступление итерации 1 было
  неверным. При правке готового дела «Да» → «Нет» `FactsPatchMapper.caseEdit` (`_dropHidden`, D84) не отправляет
  скрытое, и `writ_received_at` остаётся на сервере — такие факты штатные. Решение пользователя — вариант A:
  - `DeadlineResolver`: `from: writ_received` — от `writ_received_at` только при `writ_sent == true`, как
    `WritInitiationDeadline`; doc-комментарии резолвера и `DeadlineFrom`;
  - юнит-тест «лист не направлен (`false` и `null`) — `null`, даже если дата осталась»;
  - вектор `dl_writ_received_not_sent` (ожидание — независимым скриптом, в него добавлено то же правило) — при
    прежнем поведении дал бы 10.11; 40 векторов;
  - architecture §6 и описание `Deadline.from` в `contract/plan.schema.json` (только описание, VERSION `0.1`);
  - `plan_sections_test`: фикстура с `status: active` и датой листа без `writSent` — дата там лишь опора сроков
    подписей разделов, добавлен `writSent: true`, смысл тестов прежний.
  - Влияние на экраны: шаг «срок возбуждения» на S8 при ответе «Нет» / «Не знаю» о листе теперь без даты — раньше
    устаревшая дата давала срок.
- **«Набросок / `draft`» про API** — шапка, `info` и `servers` `openapi.yaml` (в `servers` был `API_BASE_URL`
  «в режиме `prod`» — теперь пресет флейвора или дебаг-меню), architecture §7 (вводный абзац). Сверх замечания
  то же поправлено в `README.md`, дереве и списке доков `CLAUDE.md`, `_project.md`. `info.version: 0.1.0-draft`
  не трогала — версия документа, не статус эндпоинтов.

**Проверка:** `fvm dart run melos run analyze` — 0 issues (поймал и исправлен `comment_references` в doc-комментарии
резолвера); `fvm dart run melos run test` — `alimony_core` 198, `contract_test` 42, `core_contracts` 30, `network` 83;
Flutter-пакеты: `intake` 823, `plan` 405, `cases` 243, `case_data` 240, `turn` 240, `navigation` 129, `situation` 122,
`documents` 120, `common_base` 105, `reference` 84, `debug_service` 76, `history` 71, `submissions` 66, `profile` 60,
`tokens` 51, `app_update` 15 — зелёные; `auth` (27) и `ui_kit` (19) — прежний дрейф снимков; приложение — 49.
На устройстве не прогонялось — пункт «Тестировщику» в силе; добавить: «Не возбуждено» + «Нет» о листе в анкете
готового дела → на S8 срок возбуждения без даты.

**IDE:** VS Code показывает `uri_does_not_exist` для `package:json_schema` в `tool/contract_test/test/support/contract_files.dart`.
Это кэш анализатора: контекст пакета создан до `pub get`; CLI `dart analyze` и тесты пакета зелёные. Лечится
«Dart: Restart Analysis Server».
