# Заметки разработки — AG-0033

Ветка `feature/AG-0033` от `staging`, 10 коммитов по блокам плана (список — `git log staging..HEAD`).

## Что сделано
- **Шаг 1 — доки до кода.** D72 (пересмотр D58, `gist`, текст ситуации у бэкенда до итога или TTL, разбор — единица ленты и S10, уточнения в событии, `resumable`, без скачивания в архиве); Q69 бэкенду, Q70 дизайнеру (Д-125…Д-132), Q71 клиенту (152-ФЗ); пометка в Q22, `timeout` в Q34; followups §26.
- **Шаг 2 — контракт** (`docs/api/openapi.yaml`, отдельный коммит `contract:`): `Gist` во всех трёх ветках `TurnResult`; `timeout` в `TurnFailure.code`; `Facts.situation` без `text`; `Turn.input.message` может быть `null`; `409 turn_expired` у `createTurn`; `TurnDigest`, `TurnDigestPage`, `Clarification`, `CaseEvent`, `CaseEventPage`; эндпоинты `GET /turns`, `GET /cases/{id}/events`, `GET /cases/{id}/plans/{version}` в `proposed`, тег `history`; `listTurns` и `TurnList` удалены.
- **Шаг 3 — Mockoon:** журнал дела (все пять видов + незнакомый `fact_edit`, вторая страница, черновик, `gone`), версии плана 1/2 и `404`, лента `/turns` по строке на исход + фильтр + вторая страница + пусто; `gist` у итогов, `input.message: null` у `ready`/`stop`, `mock-stop-scope` с `gist: null`; новые ходы `mock-timeout` (слово `timeout`) и `mock-failed-expired` (слово `expired`); из `getCase` убран `situation.text`. Сценарии — в `docs/install.md`.
- **Шаг 4 — без текста ситуации:** удалены `Situation` и `Facts.situation` из `alimony_core`; `previousText` / `situationText` убраны из `situation`, `plan`, `cases`, `navigation`; `TurnFailureCode.timeout`.
- **Шаг 5 — стёртый ввод хода:** `ErasedMessageTurnInput` (`message: null` в `Turn.input`), запуск с ним — `ArgumentError`; «Повторить» на S6 с ним ведёт к делу (см. отклонения).
- **Шаг 6 — данные (`case_data`):** `CaseHistoryRepository.getHistory` → `CaseHistoryPage` с `HistoryCaseCreated`, `HistoryTurn` (`TurnDigest` + `Clarification`), `HistoryPlanVersion`, `HistorySubmission`, `HistoryResponse`; `PlanRepository.getPlanVersion`; разбор `AnswerValue` вынесен в общий `answer_value_mapper.dart`.
- **Шаг 7 — кит:** `HistoryEventRow` (`.dot` / `.icon`, `HistoryEventTone`, хвост `HistoryEventChevron` / `HistoryEventToggle` / `HistoryEventStatus`), `HistoryEventGroup`, `ClarificationList`; секция «История» в галерее, снимок `history.png`.
- **Шаг 8 — `modules/history`, S10:** лента по дням, раскрытие хода с уточнениями из банка вопросов, автодогрузка страниц, ошибки (`offline` / `server` / `notFound`), подпись черновика; ARB `history*`.
- **Шаг 9 — S8 в архиве (`plan`):** `PlanTarget` — sealed (`PlanTarget(...)` → ход, `PlanTarget.version(...)` → версия); `LoadPlanUseCase` по версии (версия плана + дело параллельно); `PlanVersionArchive` в `PlanScreenData`, `PlanDocumentStatus.archived`; шапка, баннер, «К текущему плану», без действий, меняющих дело; ARB `planArchive*`.
- **Шаг 10 — навигация и S3:** роуты `/case/history` и `/plan/archive` с гвардом, `CaseHistoryRouterImpl`, `PlanRouterImpl.back` / `openCurrentPlan`; S3 — секция «ИСТОРИЯ» со строкой «Вся история», у завершённого — четвёртая строка (Д-110 снят).
- **Шаг 11 — сверка доков:** `CLAUDE.md` (запрет 3 + `gist`, строка AG-0033, структура), `architecture.md` §4, §7.2, §7.5, §7.7, §7.8, §7.9, `design-documentation.md` (S3, S5, S6, S8, S10), `design.md` (кит).

## Отклонения от плана
| Пункт плана | Что сделано вместо | Почему |
|---|---|---|
| Контракт 0.2, `appContractVersion = '0.2'` | без `contract_version`, на месте по D44, отдельный коммит `contract:` | D44: отсчёт версии — с появления `contract/`; так сделаны D54–D71. Согласовано в чате |
| `TurnDigest` из плана | + `index` (номер разбора), `first` решает бэкенд | кадр «ход 2»; `index == 1` неверен, если первый разбор упал |
| `case_created: {intake_steps_done, total}` | без полей, подпись — дата и время | шагов анкеты сервер не знает — она на устройстве (Д-129) |
| `response` события | + `submission_id`, без `none` | «нет ответа» событием не бывает |
| `409 turn_expired` | в контракте, обработка на S7 — followups §26 | на моках не воспроизвести без отдельного сценария. Согласовано в чате |
| «Повторить» со стёртым текстом → S5 через `TurnRouter.editSituation(caseTitle)` | → к делу S3 (`TurnOpenCaseCommand`) | у S6 нет названия дела, а S5 его требует. Согласовано в чате; D72 поправлен |
| `turn_input_mapper` — разбор `message: null` | в `turn_mapper.dart` (`_input`) | разбор ввода живёт там, `turn_input_mapper` — только обратное направление |
| Доменные события `CaseEvent` | `CaseHistoryItem` + `History*` | `SubmissionItem` занят модулем `submissions` — конфликт имён |
| S3: `LinkRow` по макету «02 Дела» | секция «ИСТОРИЯ» только со строкой «Вся история», без двух последних событий | превью требует грузить журнал на S3 — вне плана (Д-130, followups §26) |
| — | «Мои подачи» с S10 открываются с ходом текущей версии | иначе выходы — только «из каталога» |
| Q22 закрыть по `situation.text` | только пометка | текст в модель на время хода уходит по-прежнему; снято лишь хранение |

## Ключевые решения
- **`gist` — `x-pii: true`, отдельная схема `Gist`.** По правилу имён нет, гарантии нет (Q22) → в модель и prod-логи не уходит. В логах репозитория журнала — только `id` и `kind` события.
- **`Clarification.assumed` ставит бэкенд.** У ответа `fields` `answer` всегда `null` (ПДн) — «не знаю» от заполненного по значению не отличить.
- **События журнала разбираются по одному** (`CaseEventPageResponse.items` — сырые map): незнакомый вид или событие не по схеме пропускается, страница остаётся (D15).
- **`LoadCaseHistoryUseCase` — `Future.wait`, не `.wait` у record:** тот бросает `ParallelWaitError`, и `UseCase` не отдал бы `AppFailure`. Банк вопросов — один раз на экран; банк или каталог не загрузились — ошибка страницы (без банка уточнения не показать).
- **Догрузка S10** — запрос уходит, когда `ListView` строит подвал (конец ленты подъехал к экрану); `didUpdateWidget` добирает следующую, если подвал всё ещё виден.
- **Год в дне ленты** — если он не год самого свежего события (от данных, не от часов: снимки не поплывут в 2027).
- **Суть хода — в подписи, заголовок — название события, как в макете;** без кавычек (Д-126). Ход без уточнений не раскрывается.
- **`PlanTarget` — sealed с фабричным конструктором по умолчанию:** старые `PlanTarget(caseId:, turnId:)` не менялись.
- **`PlanRouterImpl.back` — `pop`, не `maybePop`:** у S8 `PopScope(canPop: false)`, `maybePop` уходил в петлю (поймано тестом навигации).
- **S8 в архиве без `archivedAt`:** баннер у архива свой; срок шага считается по текущим фактам дела, как у текущего плана.

## Затронутые файлы
- Доки: `docs/decisions.md`, `docs/open-questions.md`, `docs/followups.md`, `docs/api/openapi.yaml`, `docs/architecture.md`, `docs/design-documentation.md`, `docs/design.md`, `docs/install.md`, `CLAUDE.md`
- `mockoon/alimentgo_mock.json`
- `modules/alimony_core` — `models/facts.dart` (+ `.g.dart`), удалены `models/situation*.dart`, барель
- `modules/case_data` — `turn_input.dart`, `turn_failure_code.dart`, `turn_mapper.dart`, `turn_input_mapper.dart`, `answer_value_mapper.dart`, `case_event_mapper.dart`, DTO `case_event_*_response.dart`, `history_remote_data_source.dart`, `history_urls.dart`, `case_history_repository(_impl).dart`, `plan_*` (версия), сущности `turn_digest`, `clarification`, `case_history_item`, `case_history_page`, DI, барель
- `modules/ui_kit` — `lists/history_event_row.dart`, `lists/clarification_list.dart`, `gallery/sections/history_section.dart`, галерея, барель
- `modules/history` — новый модуль целиком
- `modules/plan` — `plan_target`, `plan_screen_data`, `plan_grouping`, `download_bundle`, `load_plan_use_case`, `plan_bloc`/`event`/`command`, `plan_view`, `plan_router`, DI
- `modules/situation`, `modules/turn`, `modules/cases` (S3), `modules/navigation` (роуты, врапперы, роутеры, `app_router.gr.dart`)
- `packages/common_base` — ARB (`history*`, `planArchive*`, `casesHubHistoryCaps`, `casesHubAllHistory`) и генерация
- `pubspec.yaml` (workspace + `modules/history`)

## Проверка
- `fvm dart run melos run analyze` — чисто (`dart analyze --fatal-infos`, dcl, bloc_lint, l10n, кит).
- `fvm dart run melos run test` (последний полный прогон): core_contracts 30, network 83, alimony_core 97, case_data 213, app_update 15, history 51, debug_service 76, common_base 97, cases 225, documents 119, reference 47, profile 60, tokens 51, plan 152, situation 115, submissions 66, turn 177, intake 696 — зелёные; navigation упал на 2 теста `app_router_test` (новые пути и гварды) — поправлено, после — 121 зелёный; auth +283 −27 и ui_kit +390 −19 — известный дрейф golden-снимков (без изменений от задачи, новые тесты кита зелёные).
- Golden-снимки: новые — `ui_kit/test/lists/goldens/history.png`, `history/test/presentation/goldens/s10_list|s10_turn_open|s10_draft|s10_offline.png`, `plan/test/presentation/goldens/plan_archive.png`; пересняты осознанно — `cases/.../s3_closed.png`, `s3_menu.png` (новая строка «Вся история» / секция «ИСТОРИЯ»). `situation` `correction` не пересъёмывался — текст тот же (черновик + «Неверно»).
- Mockoon локально (`@mockoon/cli@9.9.0`, как в `Dockerfile`) — curl по всем новым и изменённым сценариям.
- **На устройстве не прогонялось** ни в каком режиме (`FLAVOR=dev` против Mockoon) — блокер для тестировщика: S3 → «Вся история» → «План · версия 1» → S8 в архиве → «К текущему плану»; S5 из S3 и S8 — пустое поле; «Повторить» на `mock-failed-expired` → S3.
- **Харнесс не запускался** — нет ключа модели (⏳ Q1); `gist` в ответе модели и строка [ФОРМАТ] не проверены. Блокер для тестировщика.

## Ревьюверу смотреть особо
- Контракт: `Turn.input` как `oneOf` из `TurnRequest` и `{message: null}`; `required` у `gist` в ветках `TurnResult` (модельная версия `contract/turn_result` тоже обязана его возвращать).
- `ErasedMessageTurnInput` в `TurnBloc._restart` — раньше проверки `UnsupportedTurnInput`; S6 остаётся в ошибке `failed` и уводит к делу.
- `LoadPlanUseCase._loadVersion` — копия `_load` по шаблону ошибок (`PlanNotFoundFailure` / `CaseNotFoundFailure` важнее сети).
- `_Footer` в `case_history_view.dart` — запрос следующей страницы через `scheduleMicrotask` в `initState`/`didUpdateWidget`.
- `PlanRouterImpl(turnId: null)` у архива — S9 и «Мои подачи» оттуда не открываются (их кнопок в архиве нет).
- Mockoon: `getPlan` по умолчанию — версия 1, а журнал говорит «текущая — 2» (иначе архив не проверить); строка ленты `archived-1` без названия в основном варианте `GET cases`.
- Коммит `abdccd7` в одиночку не собирается: ARB `planArchive*` — в следующем `30a3d10` (squash при мерже).

## Известные ограничения / TODO
- Лента запросов по всем делам — только API и моки, Dart-кода нет (кадры `hist-*`, ⏳ Д-130, followups §26); кэш ленты в `SecureStorage` и его `LocalDataReset` — там же.
- `409 turn_expired` на S7 не обрабатывается отдельно (followups §26).
- Превью последних событий на S3, раскрытый ход при входе из ленты (`hist-open`), фильтр событий S10, кэш S10 офлайн, события `intake_edit` / `fact_edit`, скачивание из архива — followups §26.
- Черновые тексты (⏳ в описаниях ARB): исходы хода в подписи (Д-130), «Указано» и «—» у ответов (Д-127), офлайн/ошибка/догрузка S10 и баннер архива без текущей версии (Д-128).
- Ответы-число, дата и период в уточнениях показываются «—»: клиент таких форм не отправляет.
- Бэкенд: TTL текста, лимит таймаута, проверка `gist` на ПДн, сборка разборов, журнал, хранение редакций — ⏳ Q69; сверка с политикой ПДн — ⏳ Q71.

## Исправления по ревью/тестам (итерация 1)

Коммит `71ac222`. Все пять замечаний `04-review.md` исправлены, варианты по двум важным выбраны в чате.

- **Важное 1 — «назад» с текущей S8, открытой из S10, терял журнал.** `PlanRoute` получил `overHistory` (`PlanScreenWrapper`), `PlanRouterImpl(overHistory: true)`: «назад» и «к делу» (`openCase`) — `pop`, а не `replaceAll([Cases, CaseHub])`. Флаг ставят пилюля ТЕКУЩАЯ (`CaseHistoryRouterImpl.openCurrentPlan`), «К текущему плану» и «Открыть» из архива (`PlanRouterImpl.openCurrentPlan`) и сама S8 в архиве. S8 с S6 и S3 — как было. Тесты в `plan_flow_test`: ТЕКУЩАЯ → «назад» и «К текущему плану» → «назад» — `[Cases, CaseHistory]`.
- **Важное 2 — сроки архива по текущему делу.** В `PlanGrouping` при `archive` дата срока не считается: срок относительный, без бейджа «ОТВЕТ ДО» и ближайшего срока. Решение — в D72 и `design-documentation.md` (S8 в архиве). Тест в `plan_grouping_test`; снимок `plan_archive` не изменился (в фикстуре дат нет).
- **Незначительное 1 — не-объект в `items` ронял страницу.** `CaseEventPageResponse.items` — `List<Object?>`, `CaseHistoryRepositoryImpl._item` пропускает не-`Map` с записью в лог (D15). Тест «элемент не объект — пропуск».
- **Незначительное 2 — «N уточнений» и «Уточнения · M» расходились.** В `_TurnRow` одно число: строки, разобранные по банку; банка нет — `clarificationsCount`. Тест экрана с вопросом не из банка.
- **Незначительное 3 — «Повторить» со стёртым текстом уводит на S3.** Кода не трогал: вопрос дизайнеру Д-133 в Q70, ссылки в D72 и в S6 `design-documentation.md`.

Проверка: `fvm dart run melos run analyze` — чисто; `navigation` `plan_flow_test` 14, `plan` 153, `case_data` 214, `history` 52 — зелёные. Полный `melos run test` после исправлений не перезапускался. На устройстве — по-прежнему не прогонялось (блокер для тестировщика, см. «Проверка» выше).
