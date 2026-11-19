# Заметки разработки — AG-0046

Только **часть 1** по `02-plan.md` (шаги 1–9). Часть 2 («Подготовлен документ «…»») не делалась — от неё только `docs/followups.md` §32. Контракт (схемы) не тронут, `contract_version` прежняя.

## Что сделано
- **Шаг 1 — `case_data`.** `HistorySubmission.channel` → `channels: Set<SubmissionChannel>`; маппер кладёт один канал (`Set.unmodifiable`). DTO и контракт без изменений. Тест — в `case_history_repository_impl_test.dart` (отдельного теста маппера `CaseEventMapper` в модуле нет, его покрывает тест репозитория).
- **Шаг 2 — `HistoryTimeline.days`.** Ходы отбрасываются до группировки (день из одних ходов исчезает); подачи дня склеиваются в одну: сумма `count`, объединение `channels`, `id` и `at` — самой поздней подачи дня (её место в дне). `isDraft` и `currentPlan` не тронуты — смотрят на все события, с ходами.
- **Шаг 3 — мёртвый код ходов.** Удалены `_TurnRow`, `ClarificationResolver` (+ тест), `ClarificationLine`, событие `CaseHistoryTurnToggled`, `expanded` в состоянии, банк вопросов (`QuestionBankRepository` из use case и DI, `CaseHistoryChunk.bank`, `state.bank`). `ClarificationList`, `HistoryEventToggle`, `HistoryEventStatus` в ките и галерее — на месте.
- **Шаг 4 — строки событий** (`history_item_row.dart`): «План составлен» / «План обновлён» с шевроном у всех, без пилюли; подачи — «Поданы документы (N шт.)» / «Подан 1 документ», подпись «Лично» / «Почтой» / «Лично и почтой», `unknown` в подпись не идёт; ответы — «Получен …» по виду, тоны и подпись прежние. Докстринг — таблица SPEC §2.
- **Шаг 5 — `currentVersion` убран по цепочке:** `CaseHistoryOpenPlanVersionCommand`, `CaseHistoryBloc._openPlan`, `CaseHistoryRouter.openPlanVersion`, `case_history_view.dart`, `CaseHistoryRouterImpl`, `PlanArchiveScreenWrapper` (роуты перегенерированы), `PlanTarget.version` / `PlanVersionTarget`, `PlanVersionArchive`, `LoadPlanUseCase`. Плашка S8 в архиве: `currentTurnId != null` — `planArchiveBanner` с «Открыть», иначе `planArchiveBannerNoCurrent` без него; шапка — `planArchiveTitle` без параметра.
- **Шаг 6 — ARB** по SPEC §5 дословно: `historyPlanCreated`, `historyPlanUpdated`, `historySubmissionBoth` — новые; `historySubmissionTitle` (`=1` / `other`), `historyResponseTitle`, `historyResponseUnknown`, `historyDraftNote`, `planArchiveTitle` (без параметра), `planArchiveBanner` (без `current`), `planArchiveBannerNoCurrent` — изменены; `historyPlanTitle`, `historyPlanCurrent`, `historyTurn*`, `historyClarificationsTitle`, `historyAnswer*`, `historyAssumptionNote` — удалены (grep: вне `history` не использовались). Локализация — `melos run l10n`. В описаниях «нашего текста» — ссылка на ⏳ Q81.
- **Шаг 7 — Mockoon.** В «Первую страницу» `GET …/events` добавлена подача `ev-submission-2` — 2 документа почтой, день −16 (на 20 минут раньше личной). На S10: «Поданы документы (7 шт.)» · «Лично и почтой». `draft` и `blk-*` не тронуты.
- **Шаг 8 — тесты.** `history`: тест ленты (фильтр ходов, день из одних ходов, склейка — сумма, каналы, `id` / `at` поздней, порядок по `at`, `unknown`, разные дни; `isDraft` с ходом `stop` без плана), use case без банка (ошибка каталога — ошибка страницы), блок без раскрытия и банка, `openPlanVersion` без `currentVersion` + случай «текущей нет в журнале»; виджет-тесты: ходов нет, «План составлен / обновлён» с шевроном и без `StatusPill`, склейка с «Лично и почтой», подписи по каналам (лично, почтой, `unknown` — без подписи, оба), «Подан 1 документ», все виды ответа и неизвестный, тоны error / muted, 360 × 640 и шрифт ×2 на длинных названиях. `plan`: тесты `load_plan_use_case`, `plan_bloc`, `plan_view` (шапка «Прежний план», обе плашки, нет слова «версия»), `plan_step_details_view` («Прежний план» у «Действий не требуется» в архиве). `navigation`: тестов с `currentVersion` нет.
- **Снимки** (переснятые осознанно, глазами проверены):
  - `modules/history/test/presentation/goldens/s10_list.png` — переснят (без ходов, новые заголовки, склеенная подача);
  - `modules/history/test/presentation/goldens/s10_draft.png` — переснят (новая подпись черновика);
  - `modules/history/test/presentation/goldens/s10_responses.png` — **новый** (кадр `#d3` «длинные значения»: все виды ответа, «Подан 1 документ», «План составлен»);
  - `modules/history/test/presentation/goldens/s10_turn_open.png` — **удалён**;
  - `modules/plan/test/presentation/goldens/plan_archive.png`, `plan_sections_archive.png` — пересняты (шапка «Прежний план», плашка без номера версии).
- **Шаг 9 — документация.** D79 (пересмотр D72, обратная ссылка в D72), `design-documentation.md` (S10, S8 в архиве), `design.md` (строка `HistoryEventRow` — что S10 берёт из кита), `open-questions.md` (Q69 — пометка о склейке на клиенте; Q70 — Д-125…Д-127 и Д-130 по S10 сняты, Д-128 ✅, Д-131 ✅; новая Q81 — «наш текст»), `openapi.yaml` (только описание `listCaseEvents`), `followups.md` §32 (часть 2), `install.md` (сценарий моков S10), `CLAUDE.md` (строка AG-0046, `modules/history` в структуре, D1–D79, Q1–Q81). Пакет дизайна — побайтно в `docs/design/history/` (`SPEC.md`, `screens.html` ← `AG-0046 Экраны.dc.html`, `support.js`) и строка в `docs/design/README.md`.

## Отклонения от плана
| Пункт плана | Что сделано вместо | Почему |
|---|---|---|
| Шаг 1: «Тест маппера» | Обновлён тест `case_history_repository_impl_test.dart` (канал → набор, `unknown` → `{unknown}`) | Отдельного теста `CaseEventMapper` в модуле нет — маппер покрыт тестом репозитория; новый файл ради одной строки не заводил |
| Шаг 4: `HistoryTurn` в строке | В `switch` строки осталась ветка `HistoryTurn() => SizedBox.shrink()` | `CaseHistoryItem` — sealed, `switch` должен быть исчерпывающим; в ленту ход не попадает — его убирает `HistoryTimeline.days` |
| Шаг 8: фикстура для `s10_responses` | Новая `HistoryFixture.responsesPage` со скрытым ходом под версией 1 и двумя длинными названиями в каталоге фикстуры | Без хода дело считалось бы черновиком (`isDraft`) и под лентой появилась бы подпись черновика — с планом так не бывает |
| Шаг 9: `followups.md` §32 — черновик API | Черновик планировщика записан, но с пометкой, что имена и формат решает аналитик, и ссылкой на `01-analysis.md` | Пока шла разработка, в рабочем дереве появился анализ части 2 (`01-analysis.md`) и незакоммиченные правки `openapi.yaml` / `open-questions.md` с другими именами (`document_prepared`, `markDocumentsPrepared`, `POST …/prepared-documents`). Их не трогал и не коммитил (см. «Ограничения») |
| Шаг 9: Q70 | Текст статуса Q70 взят дословно из незакоммиченной правки аналитика в рабочем дереве | Он совпадает с планом (Д-125…Д-127 и Д-130 по S10 сняты, Д-128, Д-131 ✅); одинаковый текст — без конфликта с его правкой |
| Шаг 9: `task.md` — пометка «часть 2 вернули на анализ» | Не добавлял; в `task.md` закоммичена только строка статуса «03 Разработка» (и 01b/02 — они были отмечены до начала) | Остальные правки `task.md` (анализ части 2, ссылки на API) — незакоммиченная работа аналитика, её не коммитил |
| Шаг 8: «`navigation`: правим тесты роутера, если там есть `currentVersion`» | `currentVersion` в тестах навигации не было, но `plan_flow_test.dart` (группа «S10 и S8 в архиве») искал строки «План · версия 1/2» — переведён на «План составлен / обновлён», добавлена проверка шапки «Прежний план» | Тесты падали по текстам, а не по параметру; отдельный коммит |
| — (вне плана) | Строка `HistoryEventRow` в `docs/design.md` и сценарий моков S10 в `docs/install.md` | Описывали старый вид S10 («ТЕКУЩАЯ», ходы) — расхождение docs ↔ код |

## Ключевые решения
- **Склейка подач — в `HistoryTimeline.days`, по местному дню:** первая подача дня в отсортированном списке — самая поздняя, её `id`, `at` и место в дне сохраняются; остальные подачи дня вливаются в неё. Отсортировано заранее, поэтому порядок входа неважен (есть тест).
- **`state.items` хранит ходы**, `state.days` их не показывает — `isDraft` смотрит на `items`. Дело со `stop` без плана в ленте выглядит как «Дело создано» без подписи черновика (риск из плана; по SPEC верно).
- **Плашка S8 в архиве решается по `currentTurnId`**, а не по номеру версии: нет хода текущей — короткая плашка без «Открыть» и без «К текущему плану», как и раньше.
- **ARB `historySubmissionTitle`** — `=1{Подан 1 документ} other{Поданы документы ({count} шт.)}`: «шт.» снимает склонение, поэтому форм `few` / `many` нет.
- **Mockoon:** вторая подача — `hours=-2 minutes=-20` от «сейчас минус 16 дней», рядом с личной; около полуночи (00:00–02:20) мок может развести их по разным дням — для мока приемлемо.

## Затронутые файлы
- `modules/case_data/lib/domain/entities/case_history_item.dart`, `lib/data/mapper/case_event_mapper.dart`, `test/data/repository/case_history_repository_impl_test.dart`
- `modules/history/`: `lib/domain/history_timeline.dart`, `lib/domain/usecases/load_case_history_use_case.dart`, `lib/di/case_history_di_module.dart`, `lib/presentation/bloc/case_history_{bloc,command,event,state}.dart`, `lib/presentation/case_history_view.dart`, `lib/presentation/widgets/history_item_row.dart`, `lib/router/case_history_router.dart`, `lib/history.dart`, `pubspec.yaml` (описание и комментарии); удалены `lib/domain/clarification_resolver.dart`, `lib/domain/entities/clarification_line.dart`, `test/domain/clarification_resolver_test.dart`, `test/presentation/goldens/s10_turn_open.png`; тесты `test/domain/*`, `test/presentation/*`, `test/support/*`; снимки `s10_list`, `s10_draft`, `s10_responses`
- `modules/plan/`: `lib/domain/entities/plan_target.dart`, `lib/domain/entities/plan_screen_data.dart`, `lib/domain/usecases/load_plan_use_case.dart`, `lib/presentation/plan_view.dart`; тесты `load_plan_use_case_test`, `plan_bloc_test`, `plan_view_test`, `plan_step_details_view_test`, `support/plan_harness.dart`; снимки `plan_archive`, `plan_sections_archive`
- `modules/navigation/`: `lib/router_impls/case_history_router_impl.dart`, `lib/screen_wrappers/plan_archive_screen_wrapper.dart`, `lib/routes/app_router.gr.dart` (генерация), `test/routes/plan_flow_test.dart`
- `packages/common_base/lib/localization/app_ru.arb`, `lib/src/localization/generated/app_localizations{,_ru}.dart` (генерация)
- `mockoon/alimentgo_mock.json`
- Документация: `CLAUDE.md`, `docs/decisions.md`, `docs/design-documentation.md`, `docs/design.md`, `docs/open-questions.md`, `docs/api/openapi.yaml`, `docs/followups.md`, `docs/install.md`, `docs/design/README.md`, `docs/design/history/{SPEC.md,screens.html,support.js}`

## Проверка
- analyze: `fvm dart run melos run analyze` → exit 0 (analyzer — No issues found; dart_code_linter, bloc_lint — 0 issues; l10n — генерация совпадает с ARB; кит — хардкода нет).
- test: `fvm dart run melos run test` → падает только на известных снимках `auth` и `ui_kit` (дрейф рендеринга, не эта задача, не трогал); из-за них melos не доходит до тестов приложения — они прогнаны отдельно. Счётчики:
  - чистый Dart: `core_contracts` +30, `network` +83, `alimony_core` +126 — зелёные;
  - Flutter: `history` +49, `plan` +307, `navigation` +123 (после правки `plan_flow_test`, см. отклонения), `case_data` +230, `cases` +231, `intake` +744, `documents` +119, `turn` +240, `situation` +122, `submissions` +66, `profile` +60, `tokens` +51, `reference` +63, `common_base` +97, `debug_service` +76, `app_update` +15 — зелёные;
  - приложение (`fvm flutter test` в корне): +49 — зелёное;
  - **ранее падавшие, известные:** `auth` +283 −27 (снимки: `account_created`, `login`, `password_reset`, `register`, `verify_email`), `ui_kit` +426 −19 (снимки `badges`, `blocks`, `buttons`, `feedback`, `lists`, `navigation`, `submission_card`, `fonts_smoke`, `theme_section`) — все 46 падений — `Pixel test failed`.
- На устройстве: **не проверялось** (запуск на устройстве агенту недоступен). Для тестировщика это блокер: сценарии из «Критериев готовности» плана против Mockoon — основное дело («План составлен» → «Поданы документы (7 шт.) · Лично и почтой» → «План обновлён» → «Получен отказ пристава»), `draft` («Дело создано» и новая подпись), S8 в архиве («Прежний план», плашка, «Открыть» → текущий S8). Mockoon с новой подачей тоже не поднимался — проверена только валидность JSON и тело ответа.
- Харнесс: не нужен — промпт, валидатор и контракт хода не тронуты.

## Ревьюверу смотреть особо
- `HistoryTimeline.days` — склейка подач: `indexOf` по `Equatable` (две одинаковые подачи в один день с одним `id` теоретически совпадут — `id` у событий уникальны).
- `HistoryItemRow`: ветка `HistoryTurn() => SizedBox.shrink()` — только для исчерпываемости; если ход однажды пройдёт мимо `days`, в группе дня появится пустая строка с разделителем.
- Подачи дня на стыке страниц: пока следующая страница не догружена, сумма дня неполная; после догрузки строка пересчитывается (риск из плана, кода не добавлял).
- Удалённые ARB-ключи и `currentVersion` — проверить, что в `lib/` приложения и галерее нет ссылок (analyze зелёный).

## Известные ограничения / TODO
- Часть 2 («Подготовлен документ «…»», «Подготовлены документы (N шт.)») не реализована — `followups.md` §32, анализ — `01-analysis.md` (в работе у аналитика).
- **Чужие незакоммиченные правки в рабочем дереве:** во время разработки в `docs/api/openapi.yaml` (эндпоинт `markDocumentsPrepared`, событие `document_prepared`), `docs/open-questions.md` (Q69 — AG-0046 К-5), `.workflow/tasks/AG-0046/task.md` и `01-analysis.md` появились правки части 2 из параллельной сессии аналитика. В коммиты задачи они не попали: в `openapi.yaml` и `open-questions.md` закоммичены только мои правки (поверх `HEAD`), в рабочем дереве они лежат вместе с правками аналитика.
- «Наш текст» не согласован с клиентом — ⏳ Q81; правка уйдёт только в ARB.
- Дело со `stop` без плана: в ленте только «Дело создано», без подписи черновика — по SPEC верно, на устройстве может смотреться пусто (вопрос дизайнеру, если смутит).

## Исправления по ревью (итерация 1)
- **Важное — `docs/followups.md` §32.** Черновик планировщика (`document_rendered`, `POST …/document-deliveries`, «Открыто аналитику») убран. §32 теперь ссылается на `01-analysis.md` и `docs/api/openapi.yaml` (`markDocumentsPrepared` `POST …/prepared-documents`, `CaseEvent.kind: document_prepared`, тело `{template_ids, action, local_date}`): формат и склейка решены там, часть 2 реализуется в AG-0046 следующей итерацией. Оставлено только то, чего в анализе нет: почему не из `renderDocument`; тап → S9 через вынос `_exitStep` в расширение `Plan` в `alimony_core`; «наш текст» (⏳ Q81), иконка и тон. «Подготовлены документы (N шт.)» → S8 есть в анализе, поэтому из §32 убрано. Попутно — строка `history/` в `docs/design/README.md`: у `document_rendered` из SPEC дизайнера добавлено, что в API это `document_prepared` / `markDocumentsPrepared`. SPEC и `screens.html` пакета дизайна не трогал: это материал дизайнера.
- **Докстринги S8 в архиве** — `plan_view.dart` (докстринг экрана и `_PlanHeader`) и `PlanScreenData.archive`: «Прежний план» · «{дата} · архив», плашка (D79, SPEC AG-0046 §4).
- **`openapi.yaml`** — `summary` у `getPlanVersion`: «S10 → «План составлен / обновлён»». В коммит попал только этот хунк: `git diff -U0` → патч из одного хунка → `git apply --cached --unidiff-zero`. Проверено, что в индексе одна строка, а рабочая копия с правками аналитика побайтно та же (`cmp` с копией до операции).
- **Mockoon** — тексты маршрута версии плана (`documentation`) и ленты `blk-*` (`label`) без «версии»: «План составлен / обновлён» и «План составлен» (текущий), ходов на S10 нет. Поведение не менялось, JSON валиден (`json.load`).
- **Тест S10 на первую страницу из одних ходов** — в `case_history_view_test.dart`: первая страница — один ход и `nextCursor: page2`. Проверяется, что подвал сам запросил `page2` и после догрузки видна одна строка «Дело создано».

**Коммиты:** `ad81566` (plan, mockoon, openapi), `9230cb0` (history, тест), `1076500` (docs, §32).

**Не закоммичено:** правки аналитика и WIP пользователя из рабочего дерева, как и раньше: остальные хунки `openapi.yaml`, `open-questions.md`, `task.md`, `01-analysis.md`, `.claude/`, `.workflow/roles|templates|README.md`, `.gitignore`. Из-за этого §32 ссылается на `01-analysis.md` и эндпоинт `markDocumentsPrepared`, которых в закоммиченном дереве пока нет. Они появятся с коммитом аналитика, а имена в §32 уже совпадают с его версией.

**Проверка:** `fvm dart run melos run analyze` → exit 0 (No issues found, dcl / bloc — 0 issues, l10n и кит чисто); `fvm flutter test`: `history` +50, `plan` +307 — зелёные.

## Часть 2 — `document_prepared`

По `02-plan.md`, раздел «Часть 2» (шаги 0–10), `01-analysis.md` и `docs/api/openapi.yaml` (`markDocumentsPrepared`, `CaseEvent.document_prepared`, `DocumentsPreparedRequest` — `proposed`). `contract/` нет — `contract_version` не поднимается (D44).

### Что сделано
- **Шаг 0 — правки аналитика закоммичены как есть:** `793f41f` — `contract:` (`docs/api/openapi.yaml`, `docs/open-questions.md`); `aae6e1e` — `workflow:` (`01-analysis.md`, `task.md`, `02-plan.md`). WIP пользователя не тронут.
- **Шаг 1 — `alimony_core`.** `PlanDocumentLookup` на `Plan` (`models/plan/plan_document_lookup.dart`): `stepWithDocument(templateId)` — первый шаг с документом, `hasDocument(templateId)` — документ в `Plan.documents`. `MySubmissionsBuilder._exitStep` переведён на него без смены поведения (тесты `submissions` прежние, зелёные). Unit-тест.
- **Шаг 2 — `case_data`, запись.** `HistoryUrls.preparedDocuments`, `HistoryRemoteDataSource.markDocumentsPrepared` (`POST`, тело — DTO `DocumentsPreparedRequest` через `json_serializable`, `local_date` — `DateOnlyJson`), `CaseHistoryRepository.markDocumentsPrepared` (`404` → `CaseNotFoundFailure`), enum `PreparedDocumentsAction { download, share }`. `PreparedDocumentsReporter` (`domain/services`): `void report(...)`, внутри `unawaited`, `local_date` — `AppClock.today()`, пустой список — без вызова, любая ошибка глотается, в лог — `template_id` и `runtimeType` сбоя. DI — фабрика в `CaseDiModule` (`SystemAppClock`, `Logger`), экспорт из `case_data.dart`.
- **Шаг 3 — `case_data`, чтение.** `DocumentPreparedEventResponse {templateIds}` в `case_event_response.dart`; маппер `document_prepared` → `HistoryDocumentsPrepared(id, at, templateIds)`; без блока или с пустым списком — `null` (пропуск, D15).
- **Шаг 4 — `plan` (S8).** `DownloadDocumentUseCase` — `report([templateId], download)` только при `FileSaveResult.saved`. `DownloadPlanDocumentsUseCase` — один `report` со списком `template_id`, реально попавших в архив, только после `saved`; пустой архив, отмена, сбой «Сохранить», закрытый экран — без вызова. DI.
- **Шаг 5 — `documents` (S9).** `SaveDocumentUseCase` — параметры `SaveDocumentParams {caseId, templateId, file}`, `report(download)` при `saved`. `ShareDocumentUseCase` — в `ShareDocumentParams` добавлены `caseId`, `templateId`; `report(share)` после `ShareFileService.share` без `ShareFailure`. `DocumentBloc` берёт `caseId` и `templateId` из `state.target`. DI.
- **Шаг 6 — `history`.** Строка `HistoryItemRow`: `AlgIcons.description`, `HistoryEventTone.accent`, шеврон, без подписи; один документ — `historyDocumentPrepared(title)` по каталогу, без названия — `historyDocumentPreparedUntitled`; больше одного — `historyDocumentsPrepared(count)`. `LoadCaseHistoryUseCase` добирает в каталог `template_id` одиночных событий (у набора названия не нужны). `HistoryDocumentPlace` (sealed: `HistoryDocumentInStep`, `HistoryDocumentInPlan`, `HistoryDocumentFromCatalog`), `ResolveHistoryDocumentUseCase` (`getPlan` + `PlanDocumentLookup`, любой `AppFailure` → «из каталога»), событие `CaseHistoryDocumentTapped(eventId)` с `droppable`, команда `CaseHistoryOpenDocumentCommand`. `CaseHistoryRouter.openDocument`; `CaseHistoryRouterImpl` — `DocumentRoute` «в плане» (шаг или документ плана, `entry: plan`) или `entry: catalog`. Набор — `CaseHistoryOpenCurrentPlanCommand`.
- **Шаг 7 — ARB.** `historyDocumentPrepared` «Подготовлен документ «{title}»», `historyDocumentPreparedUntitled` «Подготовлен документ», `historyDocumentsPrepared` «Подготовлены документы ({count} шт.)» (⏳ Q81 в описании). `flutter gen-l10n`.
- **Шаг 8 — Mockoon.** Новый маршрут `POST api/v1/cases/:case_id/prepared-documents`: `204` по умолчанию, `gone` — `404 case_not_found`, `401` — флажком. Первая страница основного журнала: вчера — «Арест счетов и имущества» (шаг текущего плана мока → S9 «в плане»), «Скачать все» из 4 документов (→ S8), «Запрет выезда за границу» (вне плана → S9 «из каталога»). Описание маршрута и подпись ответа обновлены, JSON валиден (тело с шаблонами проверено разбором после замены `{{…}}`).
- **Шаг 9 — тесты.** Блок: один документ — место от use case и ход журнала запасным; сбой use case — «из каталога»; набор — по журналу без `getPlan`, без версии в журнале — через `getPlan`, плана нет — без реакции; повторный тап, пока ищется место, — не уходит. Use case'ы: шаг (первый), документ плана без шага, нет в плане, сбои `getPlan` (`404` плана и дела, сеть, `5xx`); `LoadCurrentPlanTurnUseCase`. Виджет: строки с названием, без названия, «N шт.» (иконка, тон, без подписи, шеврон), переходы. Навигация (`plan_flow_test.dart`, группа S10): документ в шаге → `DocumentRoute` со шагом, сроком, днём плана, `entry: plan`; плана нет → `entry: catalog` с ходом журнала; набор → `PlanRoute` текущего хода.
- **Шаг 10 — документация** (отдельный коммит): `docs/decisions.md` — **D80** (и ссылка из D79), `docs/design-documentation.md` (строка S10), `docs/followups.md` §32 — закрыт, остаток — Q81 и Q69, `docs/design.md` (`HistoryEventRow` — тон `accent` у документа), `docs/install.md` (сценарий моков S10 и новый маршрут), `CLAUDE.md` (строка AG-0046, `case_data` — `PreparedDocumentsReporter`, `alimony_core` — `PlanDocumentLookup`, `history`, D1–D80).

### Отклонения от плана
| Пункт плана | Что сделано вместо | Почему |
|---|---|---|
| Шаг 0: коммит `workflow: анализ части 2` | `[AG-0046] workflow: анализ и план части 2` — вместе с `02-plan.md` | Так в поручении: раздел «Часть 2» плана тоже не был закоммичен |
| Шаг 6: «Несколько — `getPlan().turnId`» из блока | Отдельный `LoadCurrentPlanTurnUseCase` (`getPlan` → `turnId`), блок зовёт его | Блок ходит в домен через use case'ы, а не в репозиторий напрямую; в `ResolveHistoryDocumentUseCase` набор не вписывается — разный итог |
| Шаг 6: «из каталога» `(turnId?)` | `turnId` — ход плана из `getPlan`, если план прочитан; иначе ход текущей версии из журнала (`ResolveHistoryDocumentParams.currentTurnId`) | S9-submitted «из каталога» открывает «Мои подачи» с ходом — без него выходы там были бы «из каталога» без нужды |
| Шаг 5: «в параметры обоих — `caseId` и `templateId`» | `SaveDocumentUseCase` получил новый тип параметров `SaveDocumentParams {caseId, templateId, file}` вместо голого `DocumentBytes` | Параметр был `DocumentBytes` — расширять его делом и шаблоном неуместно; вне S9 use case'ы не используются (grep) |
| Шаг 2: «Тесты: data source (путь, тело), репозиторий, сервис» | Плюс тест маппера `document_prepared` (один, набор, пропуск без блока и с пустым списком) — в тесте репозитория | Шаг 3; как в части 1, маппер покрыт тестом репозитория |
| Коммит `case_data` (шаги 2–3) | В тот же коммит — временная ветка `HistoryDocumentsPrepared() => SizedBox.shrink()` в `HistoryItemRow`, заменена строкой в коммите `history` | `CaseHistoryItem` — sealed; без ветки коммит `case_data` ломал бы сборку `history` |
| Шаг 7 — отдельно | ARB и генерация — в коммите `history, navigation` | Ключи нужны только строке S10; коммит компилируется целиком |

### Ключевые решения
- **«Поделиться» засчитывается после возврата из `ShareFileService.share`** без `ShareFailure`. `share_plus` возвращает управление, когда шит закрыт, поэтому событие уходит после закрытия, а не в момент открытия. Закрытый без выбора шит тоже засчитывается: аналитик это принял, выбор получателя на Android ненадёжен.
- **Reporter — конкретный класс без интерфейса**, в `domain/services`: зависит только от доменного `CaseHistoryRepository`, `AppClock` и `Logger`, данных своих нет. В тестах S8 и S9 он мокается mocktail'ом как класс.
- **`local_date` — `AppClock.today()`** (местная полночь), сериализация — `DateOnlyJson` (`yyyy-MM-dd`). Тест — у самой полуночи (23:59:59 и 00:00:01).
- **Ответ `204` — `post<Object?>` без парсера**, как `deleteCase`.
- **Тап по одному документу всегда что-то открывает:** `ResolveHistoryDocumentUseCase` сам сводит любой `AppFailure` к «из каталога». Ветка `onFailure` в блоке тоже ведёт «из каталога», но это только страховка: `AppFailure` из use case не выходит, а не-`AppFailure` `UseCase` перебрасывает.
- **Набор без доступного плана — без реакции** (согласовано в плане); индикатора на время `getPlan` нет (вне scope).
- **S10 «Подготовлен документ» → S9 с `entry: plan`** — как со строки S8: на S9 плашки «Отметить» и «Мои подачи»; итог S9 (`true` — изменения) журналу не нужен, S10 не перечитывается.

### Затронутые файлы
- `modules/alimony_core/`: `lib/models/plan/plan_document_lookup.dart` (новый), `lib/alimony_core.dart`, `test/models/plan_document_lookup_test.dart` (новый)
- `modules/submissions/lib/domain/my_submissions_builder.dart`
- `modules/case_data/`: `lib/data/history_urls.dart`, `lib/data/data_source/history_remote_data_source.dart`, `lib/data/dto/documents_prepared_request{,.g}.dart` (новые), `lib/data/dto/case_event_response{,.g}.dart`, `lib/data/mapper/case_event_mapper.dart`, `lib/data/repository/case_history_repository_impl.dart`, `lib/domain/entities/case_history_item.dart`, `lib/domain/entities/prepared_documents_action.dart` (новый), `lib/domain/repository_interfaces/case_history_repository.dart`, `lib/domain/services/prepared_documents_reporter.dart` (новый), `lib/di/case_di_module.dart`, `lib/case_data.dart`; тесты `history_remote_data_source_test`, `case_history_repository_impl_test`, `domain/services/prepared_documents_reporter_test` (новый); `test/data/mapper/case_mapper_test.dart` — только `dart format` (файл был неотформатирован)
- `modules/plan/`: `lib/domain/usecases/download_document_use_case.dart`, `download_plan_documents_use_case.dart`, `lib/di/plan_di_module.dart`; тесты обоих use case'ов
- `modules/documents/`: `lib/domain/usecases/save_document_use_case.dart`, `share_document_use_case.dart`, `lib/presentation/bloc/document_bloc.dart`, `lib/di/document_di_module.dart`; тесты `document_actions_use_cases_test`, `document_bloc_test`, `support/document_mocks`
- `modules/history/`: `lib/domain/entities/history_document_place.dart`, `lib/domain/usecases/resolve_history_document_use_case.dart`, `load_current_plan_turn_use_case.dart` (новые), `load_case_history_use_case.dart`, `lib/presentation/bloc/case_history_{bloc,event,command}.dart`, `case_history_view.dart`, `widgets/history_item_row.dart`, `lib/router/case_history_router.dart`, `lib/di/case_history_di_module.dart`, `lib/history.dart`; тесты `resolve_history_document_use_case_test` (новый), `load_case_history_use_case_test`, `case_history_bloc_test`, `case_history_view_test`, `support/history_{fixture,harness}`; снимок `goldens/s10_list.png`
- `modules/navigation/`: `lib/router_impls/case_history_router_impl.dart`, `test/routes/plan_flow_test.dart`
- `packages/common_base/`: `lib/localization/app_ru.arb`, `lib/src/localization/generated/app_localizations{,_ru}.dart`
- `mockoon/alimentgo_mock.json`
- Документация: `docs/decisions.md`, `docs/design-documentation.md`, `docs/followups.md`, `docs/design.md`, `docs/install.md`, `CLAUDE.md`; правки аналитика — `docs/api/openapi.yaml`, `docs/open-questions.md`

### Проверка
- analyze: `fvm dart run melos run analyze` → exit 0 (analyzer — No issues found; dart_code_linter — без новых предупреждений, в отчёте только прежние метрики чужих файлов; bloc_lint — 0 issues; l10n — генерация совпадает с ARB; кит — хардкода нет).
- test (`fvm flutter test` / `fvm dart test` в пакетах): `alimony_core` +129, `case_data` +239, `plan` +308, `documents` +120, `submissions` +66, `history` +67, `navigation` +126 — все зелёные; приложение (корень) +49 — зелёное. `auth` и `ui_kit` не запускались (не тронуты, известный дрейф снимков).
- **Снимки:** переснят только `modules/history/test/presentation/goldens/s10_list.png` — в ленте фикстуры 28 октября появились «Подготовлен документ «Заявление о привлечении… (ст. 5.35.1 КоАП)»» (перенос в три строки) и «Подготовлены документы (4 шт.)». Проверен глазами. `s10_draft`, `s10_responses`, `s10_offline` не изменились.
- На устройстве: **не проверялось** (запуск на устройстве агенту недоступен), Mockoon не поднимался. Для тестировщика это блокер — сценарии из «Критериев готовности» части 2: строки в S10 основного дела (вчера: документ плана, набор из 4, документ вне плана); тапы — S9 «в плане» со шагом, S8, S9 «из каталога»; запрос `prepared-documents` в Alice после «Скачать» и «Поделиться» на S9 и после `download` и «Скачать все» на S8; отмена «Сохранить» — без запроса.
- Харнесс: не нужен — промпт, валидатор и контракт хода не тронуты.

### Ревьюверу смотреть особо
- `PreparedDocumentsReporter.report` — `unawaited` и `on Object catch`: ничего не должно выйти наружу и задержать скачивание; в лог — только id и тип сбоя.
- `DownloadPlanDocumentsUseCase`: список `included` собирается параллельно с `entries` — порядок тот же, что в архиве; при `DownloadAllPartial` уходит только собравшееся.
- `CaseHistoryBloc._onDocumentTapped`: событие ловят и `on<CaseHistoryDocumentTapped>` (`droppable`), и общий `on<CaseHistoryEvent>` — в общем `switch` для него пустая ветка, как у загрузки.
- `CaseHistoryRouterImpl.openDocument` — `DocumentRoute` «в плане» из S10 открывается с `entry: plan` (плашки «Отметить», «Мои подачи» на S9), как со строки S8.
- Мок: `GET …/plan` отдаёт план хода `mock-ready` (версия 1), а журнал считает текущей `mock-ready-v2` — расхождение мока было и раньше. S9 из S10 откроется с ходом `mock-ready`, S8 набора — с `mock-ready-v2`.

### Известные ограничения / TODO
- Индикатора на время `getPlan` по тапу нет (вне scope). Если на устройстве задержка заметна, это вопрос дизайнеру.
- Событие теряется офлайн и при убитом приложении — без очереди повторов (принято аналитиком).
- «Подготовлены документы (N шт.)» — «наш текст», ⏳ Q81; контракт ждёт подтверждения бэкенда — ⏳ Q69.
- Мок событие не пишет: строки «Подготовлен документ» в S10 статичные, после настоящего скачивания новая строка в моке не появится.
