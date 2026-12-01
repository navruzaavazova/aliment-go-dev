# Ревью — AG-0055

> Часть 1 «Опора», коммиты `aa70bea..9931a5e` ветки `tech/AG-0055`. Части 2 и 3 не ревьюились. Черновик другой
> сессии (`24b5b5b`: D87, `docs/backend/*`) проверен только на противоречия с частью 1.

## Вердикт
Нужны исправления. Блокирующих нет. Календарь 2026 и 2027 верен, векторы пересчитаны вручную, перенос схем смысла
не поменял (независимая сверка раскрытых `$ref`), проверки `contract_test` содержательные. Два важных пункта:
- векторы не закрепляют правило выбора подачи — вторая реализация на Python разойдётся молча;
- модельная `contract/turn_result` носит те же имена, что HTTP-формы в `openapi.yaml`, — при кодогене бэкенда будет
  коллизия.

Календарь нужно довезти до `staging` к ~10.12: если правки или части 2–3 задержатся, `ddbc7aa` уходит отдельным PR
(коммит самодостаточен).

## Замечания
### Критичные (блокируют)
- нет

### Важные
- [x] `contract/vectors/deadlines.json:236` (`dl_latest_submission`), `:484` (`dl_writ_received_missing`),
  `docs/architecture.md:99` — векторы и спецификация не закрепляют правило выбора подачи, а векторы заведены ровно
  затем, чтобы две реализации сроков не разошлись (D87).
  - Ничья по `submitted_at`: Dart (`PlanSubmissions.latest`) берёт последнюю в списке; в architecture §6 правила нет,
    вектора нет. Питоновский `max(..., key=submitted_at)` вернёт первую — срок на S8 и срок трека разойдутся, тесты
    обеих сторон зелёные.
  - В `dl_latest_submission` свежая подача стоит первой — вектор проходит и реализация «первая подходящая по
    `template_id`».
  - «Свежая не вручена»: свежая подача почтой без `delivered_at`, старая вручена — Dart даёт `null`, реализация
    «сначала отфильтровать врученные» — дату старой. Вектора нет.
  - `dl_writ_received_missing`: одновременно `writ_sent: false` и нет даты — не ясно, что даёт `null`.
    `DeadlineResolver` на `writ_sent` не смотрит, `WritInitiationDeadline` смотрит.
  - Фикс (решение пользователя — в части 1): свежую подачу в `dl_latest_submission` — второй в списке; векторы
    «ничья по `submitted_at`» и «свежая не вручена»; `dl_writ_received_missing` развести на два вектора (нет даты
    при `writ_sent: true`; `writ_sent: false` с датой); правило ничьей — в architecture §6. Ожидания — независимо
    от ядра, как остальные.
  - **Итерация 1 — возвращено частично.** Сделано и подтверждено: `dl_latest_submission` (свежая — в середине
    списка), `dl_latest_tie`, `dl_latest_not_delivered`, `dl_writ_received_no_date`, `wi_not_sent`, `wi_no_date`,
    правило ничьей и «к старой не откатываемся» в architecture §6. Не сделано: вектор «`writ_sent: false` с датой»
    для `DeadlineResolver`. Обоснование dev-notes («дата бывает только при `writ_sent: true`, факты заведомо
    неверные») не выдерживает D84: анкета готового дела (`FactsPatchMapper.caseEdit` → `_dropHidden`,
    `modules/intake/lib/data/mapper/facts_patch_mapper.dart:173–184`) при смене ответа «Да» → «Нет» способ и дату
    подачи листа **не шлёт**, на сервере остаётся старый `writ_received_at`. Такие факты в системе — штатные.
    - Где стреляет: после правки «Нет» S8 показывает устаревший план (плашка «план устарел»), и шаг
      `from: writ_received` получает дату от `DeadlineResolver`. `WritInitiationDeadline` и compact бэкенда
      (`writ_initiation_due_at`) на тех же фактах дают `null`. Как посчитает бэкенд свою реализацию резолвера,
      векторы не определяют.
    - Фикс (на выбор пользователя): (а) лучше — `DeadlineResolver` для `from: writ_received` требует
      `writ_sent == true`, как `WritInitiationDeadline` и описание поля в контракте; unit-тест и вектор
      `dl_writ_received_not_sent` → `null`; (б) минимум — записать в architecture §6 и описании
      `writ_received_at`, что после правки дела дата может пережить «Нет», и закрепить выбранное поведение вектором.
- [x] `contract/turn_result.schema.json:3, 10, 20, 81` — модельная форма называется `TurnResult` и держит
  `$defs/ReadyResult`, а в `openapi.yaml` HTTP-формы с теми же именами и другим содержимым (у `ready` — `Plan`).
  - Где стреляет: бэкенд генерирует модели из `contract/` и `openapi.yaml` (D87) — два разных `TurnResult` /
    `ReadyResult`, коллизия имён или молчаливое `ReadyResult1`.
  - Фикс (решение пользователя — сейчас, пока контракт никто не использует): `title` → `ModelTurnResult`,
    `$defs/ReadyResult` → `ModelReadyResult` с поправкой `oneOf` и `discriminator.mapping`; записать в D88
    (почему — коллизия с HTTP-формами при кодогене); проверить ссылки на имя в `contract/README.md`, комментарии
    `openapi.yaml` к `TurnResult`, `CLAUDE.md` и `schemas_test`. `NeedInfoResult` и `StopResult` общие с HTTP через
    алиасы — их не трогаем. VERSION остаётся `0.1`: `contract/` ещё не выпущен.

### Незначительные
- [x] `docs/decisions.md:2411` (D87) — «команды и правила харнесса в `CLAUDE.md` и `docs/testing.md` правит задача
  харнесса (followups §7)» устарело: часть 1 их уже поправила, followups §7 закрыт. `docs/decisions.md:50` (D4) —
  «⏳ Q18» у закрытого вопроса.
- [x] Ссылки на `openapi.yaml` для схем, которые уехали в `contract/` (часть уже ведёт в пустоту):
  `docs/documents-spec.md:178` — «`CatalogItem` (`docs/api/openapi.yaml`)», такого компонента там больше нет;
  `docs/architecture.md:311, 326` — `Facts.blocks` в `openapi.yaml`; `modules/reference/lib/domain/entities/catalog.dart:125`
  — `Addressee`; `modules/alimony_core/lib/json/date_only_json.dart:4` — поля `facts`;
  `contract/turn_request.schema.json:4` — в `description` осталось «(переезжает в contract/turn_request)».
- [x] `CLAUDE.md:16` (п. 2) — «Сейчас в файле набросок (эндпоинты `x-status: draft`…; `auth` — `proposed`)»
  расходится с файлом: в `openapi.yaml` все 43 `x-status` — `proposed`, `draft` нет. `CLAUDE.md:91` — «справочные
  файлы клиента — в `reference` (D83)» в абзаце об ассетах, но у `reference` ассетов нет: PDF скачивается через
  `GET /guides` в каталог поддержки. По анализу `CLAUDE.md` переписывался целиком.
- [x] `docs/api/openapi.yaml:489` и D87 (`docs/decisions.md:2418`) — «`min_app_version` — тот же порог, что у `426`»
  смешивает два порога: `426` — по `X-Contract-Version` (минимальная версия контракта), `min_app_version` — semver
  приложения, которую клиент не шлёт. Решение пользователя: `min_app_version` — справка для текста обновления
  и ссылки на стор, не порог; порог — только `426` по `X-Contract-Version`. Поправить формулировки в D87 и `/meta`,
  нового поля не вводить.
- [x] `docs/product-spec.md:92` (§6, критерий 8) — оговорка «8.1 — основной проект» заменена на «сверх этих
  критериев»: формулировка неверна, пропало, где живёт 8.1 (анализ причин отказа по нормативной базе); в блоках §5.2
  её нет. Решение пользователя: место 8.1 за клиента не формулируем — завести ⏳-вопрос клиенту в
  `docs/open-questions.md` и сослаться на него из оговорки критерия 8. Правки критериев 3 и 4 (привязки к «4 планам»
  и «10 шаблонам») приняты.
- [x] `test/config/contract_version_test.dart` — проверка `appContractVersion == contract/VERSION` лежит в корневом
  `flutter test`, а `melos run test` в этом окружении до него не доходит: `&&` рвётся на снимках `auth` / `ui_kit`.
  Без CI проверку фактически никто не гоняет. Вариант: продублировать в `tool/contract_test` (идёт первым)
  регекспом по `lib/config/contract_config.dart`.
- [x] `02-plan.md`, «Критерии готовности» — «`grep -rni предпроект` находит только decisions / followups / client»
  буквально не выполнено: `docs/open-questions.md:34` (Q20) и строка Q18 (`APP_MODE` / `preproject` в тексте вопроса).
  Это история закрытых вопросов, допустимо — поправить формулировку критерия или отметить исключение в dev-notes.
- [x] (итерация 1) `docs/api/openapi.yaml:3–6` и `docs/architecture.md:108–109` — тот же класс расхождения, что
  исправленный `CLAUDE.md:16`. Шапка `openapi.yaml`: «ЭТО НАБРОСОК, А НЕ КОНТРАКТ… все эндпоинты и схемы — черновик,
  они не обсуждались». architecture §7: «эндпоинты §7.9 в статусе `draft`». При этом в файле 43 × `proposed`
  и ни одного `draft`, а схемы — в `contract/`.
  - Где стреляет: бэкенд по брифу (`docs/backend/README.md` §5) читает сначала шапку `openapi.yaml`, видит «не
    контракт» и расходится с `CLAUDE.md` п. 2 и `confirmation.md`.
  - Фикс: шапка и architecture §7 — все эндпоинты `proposed`, путь нового — `draft` → `proposed` → `confirmed`,
    схемы — `contract/` (как в `CLAUDE.md` п. 2). Можно вместе с частью 2 (`confirmation.md`), но до мержа.

## Что проверено и ок
- **Календарь против постановлений** (веб-поиск): 2026 — ПП № 1466 от 24.09.2025 (3.01→9.01, 4.01→31.12; 9.03,
  11.05 — ст. 112); 2027 — ПП № 1187 от 17.09.2026 (2.01→5.11, 3.01→31.12, сб 20.02→пн 22.02, 20.02 рабочая;
  3.05, 10.05, 14.06 — ст. 112). 247 рабочих в обоих годах (2027: 261 будний − 15 + 1). JSON и Dart-копии совпадают;
  тест синхронизации — день за днём, «ровно те же годы», дни недели, контрольная сумма.
- **Векторы пересчитаны вручную** (18): `dl_delivery_13` (20.11), `dl_delivery_13_new_year` и `wd_13_across_new_year`
  (18.01.2027), `dl_refusal` (02.10), `dl_latest_submission` (22.10), `dl_writ_received` (10.11), `dl_last_reply` (20.11),
  `dl_last_reply_holiday` (09.11), `dl_calendar_days_*` (26.09, 07.01.2028), `wi_due_day` / `wi_after_due` (12.10),
  `wi_new_year` (14.01.2027), `wi_out_of_years`, `wd_into_2027`, `wd_2027_*`, `wd_out_of_years`, `wd_plain_weeks`,
  `wd_start_outside_years` — все сходятся.
- **Перенос схем** — свой скрипт на Dart раскрыл все `$ref` в `openapi.yaml@aa70bea` и в новом `openapi.yaml` +
  `contract/`: 78 сравнений (компоненты, `paths`, `responses`, `parameters`), 2 расхождения — оба намеренные
  (описания `Meta.contract_version` и `/meta`). Из `components/schemas` ушли 28 имён, алиасов 11; глубокие ссылки
  `addSubmission` / `updateSubmission` разрешаются.
- **Граф файлов `contract/`** без циклов, как в D88: `catalog_item`, `question` ← `facts`, `plan` ← `turn_request`,
  `turn_result`; наружу ссылок нет. Модельная форма `turn_result` (у `ready` — `PlanContent`) была записана ещё
  в старом комментарии `openapi.yaml` — не новое решение.
- **`x-pii`** — обход `contract/facts.schema.json`: листовых полей и массивов без пометки — 0.
- **`contract_test` не «вечно зелёный»:** положительные проверки кросс-файловых ссылок со смысловым отказом
  (`TemplateId` с `'Не id'`; `Deadline.kind: weeks` в векторе); `refs_test` разрешает 202 ссылки `openapi.yaml`,
  53 в `facts` и т. д., `discriminator.mapping` учитывается; «ссылки только внутрь `contract/`» — с нормализацией корня.
- **analyze:** `fvm dart run melos run analyze` — exit 0: analyzer 0 issues, dcl — только прежние метрики-предупреждения
  (не фатальные), bloc 0, l10n ок, кит 899 файлов. `dart format` по 18 изменённым Dart-файлам — 0 изменений.
- **test:** `alimony_core` 193 ✓, `contract_test` 41 ✓, `core_contracts` 30 ✓, `network` 83 ✓; Flutter-пакеты — все
  зелёные, кроме `auth` (+283 −27) и `ui_kit` (+452 −19): все 46 падений — пиксельный дрейф снимков (известное
  окружение); приложение (`fvm flutter test` в корне) 50 ✓. Совпадает с dev-notes.
- **Запреты:** ключа и вызова модели в коде нет, `.env*` в `.gitignore`, материалы клиента не тронуты; схемы — отдельным
  коммитом `[AG-0055] contract: v0.1` (D28); `ddbc7aa` самодостаточен для cherry-pick.
- **Чистка предпроекта:** `InProcess`, `APP_MODE`, `preproject`, `harness:run`, `Mock*` вне истории не встречаются;
  утверждение о неиспользуемом `MockDataPolicy` подтверждено по коду; сведения о модели (температура, повтор)
  из `CLAUDE.md` не потеряны — они в architecture §4, §7.7. Правки ролей `.workflow` согласованы с D87, D88.
- Источники календаря: [ПП № 1187 (ppt.ru)](https://ppt.ru/obzory/vstupaet-v-silu/postanovlenie-pravitelstva-rf-17-09-2026-1187),
  [ПП № 1187 (Контур-Экстерн)](https://www.kontur-extern.ru/info/normativ/document/1/508389-postanovlenie-pravitelstva-rf-ot-17-09-2026-n-1187),
  [перенос 2027 (buh.ru)](https://buh.ru/news/utverzhden-poryadok-perenosa-vykhodnykh-dney-v-2027-godu.html),
  [ПП № 1466 (ppt.ru)](https://ppt.ru/obzory/vstupaet-v-silu/postanovlenie-pravitelstva-rf-24-09-2025-1466),
  [календарь 2027 (Т—Ж)](https://t-j.ru/proizvodstvennyy-kalendar-2027/).

## Тестировщику
- На устройстве, `FLAVOR=dev` против Mockoon: S9 → «Отметить» → S4.5b, дата вручения 21.12.2026 → подпись срока
  18.01.2027; любой срок плана за 31.12.2026 — датой («ОТВЕТ ДО»), а не относительным. Пункт DoD, не прогонялся.
- Граница 2027 → 2028: вручение 20.12.2027 — срок относительный, экран не падает.
- Харнесс не нужен: промпт и валидатор не тронуты.

## Вне scope (на будущее)
- **Часть 2 — расхождения черновика другой сессии с частью 1:** `docs/backend/README.md:50` («calendar … ⏳ Q12»)
  и `:104` (Q12 в таблице submissions) — Q12 закрыт D88; `:56` — модели генерируются «из `openapi.yaml`», `contract/`
  в иерархии истины нет (D88); `:120` — «Контракт — `openapi.yaml` (потом `contract/`)», `contract/` уже есть;
  `:74` — «Решения D41–D87», есть D88. Q96 и D87 («пока (а) копия») расходятся с `contract/README.md:51`,
  `modules/alimony_core/test/support/contract_paths.dart:5` и `tool/contract_test/test/support/contract_files.dart:8`
  («переедет в репозиторий спеки») — закрывается вместе с Q96.
- Бэкенду при первом кодогене из `contract/` + `openapi.yaml`: имена классов (D88 обещает прежние, но 28 компонентов
  теперь из `$defs` и `title`); разрешение `{"$ref": "#"}` внутри `$defs` (`catalog_item.schema.json:141`,
  `question.schema.json:237`) — часть резолверов считает `#` от ссылающегося документа.
- `contract_test`: проверка «каждый лист `Facts` с `x-pii`» — сейчас пропусков 0, правило запрета 2 «без `x-pii`
  не мержится» станет автоматическим.
- Векторы `last_reply` берут дату готовым входом `last_reply_at`; правило «дата из `facts.blocks.admin_claim.last_reply`
  при `status: yes`» общими векторами не покрыто — эпик стыковки.
- Модельная схема `turn_result` содержит `discriminator` (ключ OpenAPI) и `x-pii` — проверить, примет ли их
  `response_format` Yandex (часть 3).
- Mockoon, `question_bank/` и каталог против схем `contract/` — эпик роадмапа (как в плане).

## Повторное ревью (итерация 1)

Коммиты `9931a5e..12e661a`: `d96d42d` (`contract:` — `ModelTurnResult`, векторы), `838ecaf` (остальные правки),
`12e661a` (workflow).

### Вердикт
Нужны исправления, мелкие. Из 9 пунктов 8 подтверждены по коду и докам. Один пункт возвращён частично: векторы
сделаны, кроме случая «`writ_sent: false` с датой» для `DeadlineResolver`. Обоснование отступления опровергает D84:
такие факты в системе бывают. Одно новое незначительное замечание: шапка `openapi.yaml` и architecture §7 всё ещё
говорят «набросок / `draft`». Блокирующих нет, переименование модельной формы HTTP API не задело.

### По пунктам
- **Векторы и правило выбора подачи** — возвращено частично, подробности в самом пункте. Независимо пересчитаны
  (Python по `contract/calendar/`, без кода ядра) все 39 векторов, расхождений 0. Отдельно:
  - `dl_latest_submission` → 22.10. Свежая подача теперь в середине списка: «первая подходящая» дала бы 22.09,
    «последняя в списке» — 20.08.
  - `dl_latest_tie` → 22.10. `max()` Python, который берёт первую, дал бы 20.10.
  - `dl_latest_not_delivered` → `null`. «Сначала отфильтровать врученные» дало бы 22.09.
  - `dl_writ_received_no_date`, `wi_not_sent` (`writ_sent: false` с датой), `wi_no_date` → `null`.
  - Правило ничьей и «к старой не откатываемся» — в architecture §6 (`:99`).
  - Не сделан вектор «`writ_sent: false` с датой» для `DeadlineResolver`.
- **`ModelTurnResult` / `ModelReadyResult`** — подтверждено. Поправлены `title`, `$defs`, `oneOf`,
  `discriminator.mapping`; D88, `contract/README.md`, комментарий над `TurnResult` в `openapi.yaml`, `CLAUDE.md`,
  имя теста в `schemas_test`. Ссылок на старое `#/$defs/ReadyResult` в `contract/`, `docs/`, `tool/` нет.
  Сверка раскрытых `$ref` против `openapi.yaml@aa70bea`: 78 сравнений, 7 расхождений, все — текст описаний
  (`/meta`, `Meta`, `TurnRequest.description` без «переезжает»). Без `description` и `x-status` — 0 расхождений.
- **D87 и D4** — подтверждено.
- **Ссылки на `openapi.yaml` для уехавших схем** — подтверждено: `documents-spec.md:178`, architecture `:311`
  и `:326`, `catalog.dart:125`, `date_only_json.dart:4`, `turn_request.schema.json:4`. Сверх списка — Q22.
- **`CLAUDE.md` п. 2 и ассеты** — подтверждено. Те же формулировки в шапке `openapi.yaml` и architecture §7
  остались — новое замечание.
- **`min_app_version`** — подтверждено: справка, порог только `426` по `X-Contract-Version`. Поправлены D87,
  описание `/meta`, `Meta.min_app_version.description`; нового поля нет.
- **Критерий 8.1** — подтверждено: Q98 заведён (вопрос клиенту, ⏳), оговорка критерия 8 — «объём ⏳ Q98»,
  `CLAUDE.md` — «Q1–Q98».
- **Проверка версии контракта** — подтверждено.
  - `tool/contract_test/test/version_test.dart` читает константу регулярным выражением и падает явно, если формат
    объявления сменится. Идёт первым в `melos run test`.
  - Корневой `test/config/contract_version_test.dart` удалён — вместо дубля, допустимо: проверка одна, и она
    запускается. Ссылки в `contract/README.md` и `contract_config.dart` поправлены, упоминаний удалённого файла
    вне `.workflow/tasks` нет.
- **Критерий grep в плане** — подтверждено: исключение Q18 и Q20 записано.

### Новые замечания
- `docs/api/openapi.yaml:3–6`, `docs/architecture.md:108–109` — «набросок / все эндпоинты и схемы — черновик /
  `draft`» при 43 × `proposed` и схемах в `contract/`. Подробности — в «Незначительных».

### Что проверено
- `fvm dart run melos run analyze` — exit 0: analyzer 0 issues, dcl — прежние метрики-предупреждения (не фатальные),
  bloc 0 issues, l10n ок, кит 899 файлов. `dart format` по изменённым Dart-файлам (5) — 0 изменений.
- `modules/alimony_core` — 196 ✓ (было 193, +3 вектора). `tool/contract_test` — 42 ✓ (+`version_test`). Корневой
  `fvm flutter test` — 49 ✓ (−1 удалённый тест). Совпадает с dev-notes.
- Flutter-пакеты не перепрогонялись: из Dart в них поменялись только комментарии (`catalog.dart`).
- Отступление разработчика (вектор «`writ_sent: false` с датой») сверено с D84 и `FactsPatchMapper.caseEdit`:
  `_dropHidden` при «не да» убирает `writ_channel` и `writ_received_at` из патча — на сервере остаётся прежняя дата.
