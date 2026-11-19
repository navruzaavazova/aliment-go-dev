# План реализации — AG-0046

Две части. **Часть 1** (клиент: S10 хронологией, S8 в архиве без «версии») — разделы ниже до «Часть 2»; реализована, ревью пройдено (`03-dev-notes.md`, `04-review.md`). **Часть 2** — событие «Подготовлен документ «…»» (`document_prepared`, `markDocumentsPrepared`) по анализу `01-analysis.md` и `docs/api/openapi.yaml` (`proposed`) — раздел «Часть 2» в конце. Та же ветка `feature/AG-0046`.

## Подход
- **Контракт не меняется**, `contract_version` прежняя. Логика ленты — на клиенте, в `HistoryTimeline` модуля `history`.
- **Ходы остаются в домене** (`HistoryTurn`): на них опираются `isDraft` и `currentPlan` (иначе у дела со `stop` без плана появилась бы подпись черновика). Из ленты их убирает `HistoryTimeline.days`.
- **Подачи дня склеиваются там же**, по местному дню устройства — как капс дня. Склейка на сервере группировала бы по дню в зоне сервера, и полночь могла бы разъехаться.
- **Склейку держит существующий тип:** `HistorySubmission.channel` → `channels: Set<SubmissionChannel>`. Свой тип строки в `history` не завести: `CaseHistoryItem` — sealed в `case_data`. Если бэкенд потом начнёт отдавать каналы списком, сущность уже под это готова.
- **S8 в архиве больше не показывает номер текущей версии**, поэтому `currentVersion` убираем по всей цепочке: баннер и «Открыть» решаются по `currentTurnId`.

Альтернатива — фильтр ходов и склейка подач на бэкенде (правка `CaseEvent`, `submission.channel` → список). Не выбрана: нужна новая версия контракта, `isDraft` потерял бы источник, а день считался бы в зоне сервера.

## Шаги
1. **`case_data`: несколько каналов у подачи.** В `HistorySubmission` (`domain/entities/case_history_item.dart`) поле `channel` → `channels: Set<SubmissionChannel>`. Маппер `data/mapper/case_event_mapper.dart` кладёт туда один канал. DTO и контракт без изменений. Тест маппера.
2. **`history/domain`: лента** (`history_timeline.dart`). Правим `HistoryTimeline.days`:
   - отбрасываем `HistoryTurn`; день, в котором были только ходы, исчезает (фильтр до группировки);
   - подачи дня склеиваем в одну: `count` суммируется, `channels` объединяются, `at` и `id` берутся у самой поздней подачи;
   - `isDraft` и `currentPlan` не трогаем;
   - тесты в `history_timeline_test.dart`: фильтр ходов, день из одних ходов, склейка (сумма, каналы, порядок по `at`), `unknown` канал, `isDraft` с ходами и без.
3. **`history`: убираем мёртвый код ходов.**
   - удаляем `_TurnRow`, `domain/clarification_resolver.dart` с тестом, `domain/entities/clarification_line.dart`;
   - удаляем `CaseHistoryTurnToggled` и `expanded` из состояния;
   - удаляем банк вопросов: `QuestionBankRepository` из `LoadCaseHistoryUseCase` и `case_history_di_module.dart`, `CaseHistoryChunk.bank`, `state.bank`;
   - `ClarificationList`, `HistoryEventToggle` и `HistoryEventStatus` остаются в ките и в галерее.
4. **`history`: строки событий** (`presentation/widgets/history_item_row.dart`).
   - версия плана: при `version == 1` «План составлен», иначе «План обновлён»; подпись «N шагов · M документов» как сейчас; справа всегда `HistoryEventChevron`, пилюли «Текущая» нет; нажатие ведёт туда же, куда сейчас (текущая — S8, прежняя — S8 в архиве);
   - подачи: заголовок «Поданы документы (N шт.)», при N = 1 «Подан 1 документ»; подпись «Лично», «Почтой» или «Лично и почтой»; канал `unknown` в подпись не идёт, нет известных каналов — нет подписи;
   - ответы пристава: заголовки по SPEC §2, тоны (error у отказа и отписки) и подпись «{документ} · жалобу — до {дата}» прежние;
   - докстринг таблицы событий переписываем по SPEC §2.
5. **`currentVersion` убираем по цепочке:**
   - `history`: `CaseHistoryOpenPlanVersionCommand`, `CaseHistoryBloc._openPlan`, `CaseHistoryRouter.openPlanVersion`, `case_history_view.dart`;
   - `navigation`: `case_history_router_impl.dart`, `plan_archive_screen_wrapper.dart`, перегенерировать роуты;
   - `plan`: `plan_target.dart`, `PlanVersionArchive` в `plan_screen_data.dart`, `load_plan_use_case.dart`;
   - баннер в `plan_view.dart`: при `currentTurnId == null` — `planArchiveBannerNoCurrent` без «Открыть», иначе `planArchiveBanner` с «Открыть».
6. **ARB** (`packages/common_base/lib/localization/app_ru.arb`), тексты — SPEC §5.
   - Меняем:
     - `historyPlanTitle` заменяем двумя ключами: `historyPlanCreated` «План составлен» и `historyPlanUpdated` «План обновлён»;
     - `historySubmissionTitle` — `{count, plural, =1{Подан 1 документ} other{Поданы документы ({count} шт.)}}`;
     - `historyResponseTitle` — «Получен отказ пристава», «Получена отписка пристава», «Получена справка от пристава», «Получено уведомление от пристава», «Пристав выполнил требование»;
     - `historyResponseUnknown` — «Получен ответ пристава»;
     - `historyDraftNote` — «Когда опишете ситуацию, здесь появятся план, подачи и ответы пристава.»;
     - `planArchiveTitle` — без параметра, «Прежний план»;
     - `planArchiveBanner(date)` — без `current`: «Это прежний план от {date}. Сейчас действует обновлённый.»;
     - `planArchiveBannerNoCurrent` — «Это прежний план от {date}.»
   - Добавляем `historySubmissionBoth` — «Лично и почтой».
   - Удаляем `historyPlanCurrent`, `historyTurn*`, `historyClarificationsTitle`, `historyAnswer*`, `historyAssumptionNote` — перед удалением проверяем grep, что их нет вне `history`.
   - Генерируем локализацию.
7. **Mockoon** (`mockoon/alimentgo_mock.json`, `GET /events`, «Первая страница»). В день `days=-16` добавляем подачу `post` рядом с `in_person`, чтобы на моке было видно «Лично и почтой». Ленты черновика (`draft`) и `blk-*` не трогаем.
8. **Тесты.**
   - `history`, блок-тест: без раскрытия хода и без банка; `openPlanVersion` без `currentVersion`; тест `LoadCaseHistoryUseCase` без банка.
   - `history`, виджет-тесты (`case_history_view_test.dart`):
     - ходов в ленте нет;
     - «План составлен» и «План обновлён», шеврон у обоих;
     - склеенная подача с подписью «Лично и почтой»;
     - «Подан 1 документ»;
     - все виды ответа и неизвестный.
   - Снимки `history`:
     - `s10_list` и `s10_draft` переснимаем;
     - `s10_turn_open` удаляем;
     - новый `s10_responses` — длинные названия и все виды ответов, как в кадре `#d3`.
   - `plan`: переснимаем `plan_archive` и `plan_sections_archive`, правим тесты `load_plan_use_case` и `plan_view`.
   - `navigation`: правим тесты роутера, если там есть `currentVersion`.
9. **Документация.**
   - `docs/decisions.md` — новая **D79**, пересмотр D72 (вид S10 и тексты S8 в архиве): ходов в ленте нет, «План составлен / обновлён» без «Текущая», подачи дня — одной строкой; почему фильтр и склейка на клиенте (`isDraft`, местный день); `document_rendered` — часть 2. В D72 — обратная ссылка на D79.
   - `docs/design-documentation.md` — строки S10 и S8 в архиве.
   - `docs/open-questions.md`:
     - Q70: Д-125…Д-127 и Д-130 закрываем — отпали вместе с ходами; Д-128 — тексты в ARB как есть; Д-131 — без изменений;
     - новая **Q81** — «наш текст» из `#copy` пакета (SPEC §5) на согласование клиенту;
     - в Q69 пометка, что подачи дня по каналам клиент склеивает сам.
   - `docs/api/openapi.yaml` — в описании `listCaseEvents`: S10 не показывает `turn` (AG-0046, D79), подачи дня склеиваются на клиенте; схемы не трогаем, версия контракта прежняя.
   - `docs/followups.md`, новый §32 «AG-0046, часть 2 — `document_rendered`»:
     - черновик: `CaseEvent.kind += document_rendered`, блок `{template_ids: [..], minItems 1}`; `POST /api/v1/cases/{case_id}/document-deliveries` `{template_ids, action: download|share}` → `204`, клиент шлёт в фоне после `FileSaveResult.saved` или после открытия «Поделиться», при «Скачать все» — только собравшиеся документы; сбой — в лог;
     - почему не из `renderDocument`: S9 рендерит при открытии, «Скачать все» — N рендеров, «Сохранить» можно отменить;
     - формат события (один `template_id` или список) и дедупликация «тот же документ за день» — аналитику, бэкенду;
     - тап → S9: `PlanRepository.getPlan` по тапу, «первый шаг с документом» вынести из `my_submissions_builder.dart` (`_exitStep`) в расширение `Plan` в `alimony_core`; нет шага — S9 «из каталога»;
     - «Подготовлены документы (N шт.)» → текущий S8: S3.D нет (Д-87).
   - `CLAUDE.md` — строка про AG-0046 в списке сделанного; описание `modules/history` в структуре — без «раскрытия хода с уточнениями».
   - `task.md` — пометка, что часть 2 вернули на анализ (§32 followups).

## Затрагиваемые модули и файлы
- `modules/case_data`: `domain/entities/case_history_item.dart`, `data/mapper/case_event_mapper.dart`, тесты маппера и `case_history_repository_impl_test.dart`.
- `modules/history`: `domain/history_timeline.dart`, `domain/usecases/load_case_history_use_case.dart`, удаление `clarification_resolver.dart` и `clarification_line.dart`, bloc (`event`, `state`, `command`, `bloc`), `case_history_view.dart`, `widgets/history_item_row.dart`, `router/case_history_router.dart`, `di/case_history_di_module.dart`, тесты и снимки.
- `modules/plan`: `domain/entities/plan_target.dart`, `domain/entities/plan_screen_data.dart`, `domain/usecases/load_plan_use_case.dart`, `presentation/plan_view.dart`, тесты и снимки.
- `modules/navigation`: `router_impls/case_history_router_impl.dart`, `screen_wrappers/plan_archive_screen_wrapper.dart`, сгенерированные роуты.
- `packages/common_base`: `localization/app_ru.arb`, сгенерированная локализация.
- `mockoon/alimentgo_mock.json`.
- Документация: `docs/decisions.md`, `docs/design-documentation.md`, `docs/open-questions.md`, `docs/followups.md`, `docs/api/openapi.yaml`, `CLAUDE.md`, `task.md`.

## Вне scope
- Часть 2 целиком: `document_rendered`, эндпоинт доставки, вызовы со S8 и S9, тап «Подготовлен документ» → S9, «Подготовлены документы (N шт.)» — назад на анализ (§32 followups).
- Чистка контракта: `turn` и `clarifications` в `CaseEvent` остаются как есть, пока их не подтвердит бэкенд (Q69).
- Компоненты кита: ничего не удаляем и не добавляем.
- Перечитывание S10 после возврата с S8, S8 в архиве и «Мои подачи»: сейчас этого нет, задача не требует.

## Риски и запасные варианты
- **Дело со `stop` без плана:** в ленте только «Дело создано», без подписи черновика — `isDraft` видит ход. По SPEC верно, но выглядит пусто. Если на устройстве смущает — вопрос дизайнеру, в коде ничего не делаем.
- **Страница из одних ходов** видна как пустая: подвал сразу догружает следующую, отдельный код не нужен.
- **Подачи дня на стыке страниц:** пока следующая страница не загружена, сумма неполная; после догрузки строка пересчитывается. Допустимо.
- **«Наш текст» не согласован** — используем его, вопрос в Q81; правка клиента уйдёт только в ARB.
- **Удаляемые ARB-ключи могут использоваться вне `history`** — перед удалением grep; используемые оставляем.

## Критерии готовности
- Чек-лист SPEC §6 выполнен, кроме пункта «Подготовлен документ «…»» — он в части 2.
- В ленте нет ни одного хода разбора; версия 1 — «План составлен», дальше — «План обновлён», без пилюли; подачи дня — одной строкой с суммой и подписью по каналам; ответы — «Получен …» по виду; S8 в архиве — без слова «версия».
- `fvm dart run melos run analyze` и `fvm dart run melos run test` зелёные. Падения снимков в `auth` и `ui_kit` — известный дрейф рендеринга, не эта задача.
- Новое состояние S10 (`s10_responses`) и изменённые (`s10_list`, `s10_draft`, `plan_archive`, `plan_sections_archive`) покрыты снимками.
- На устройстве против Mockoon:
  - основное дело: «План составлен» → «Поданы документы (N шт.) · Лично и почтой» → «План обновлён» → «Получен отказ пристава»;
  - черновик (`draft`): «Дело создано» и новая подпись;
  - S8 в архиве: «Прежний план», плашка «Это прежний план от …», «Открыть» ведёт на текущий S8.
- Документация обновлена по шагу 9, D79 записана.

Объём — S–M. Ветка `feature/AG-0046`; коммиты `[AG-0046] …`, документация — отдельным коммитом. Коммита контракта нет.

---

# Часть 2 — `document_prepared`

Основа — `01-analysis.md` (аналитик), `docs/api/openapi.yaml`: `markDocumentsPrepared` (`POST /api/v1/cases/{case_id}/prepared-documents`), `CaseEvent.document_prepared`, `DocumentsPreparedRequest` — `proposed`. Согласовано с пользователем: правки аналитика коммитим в эту ветку коммитом контракта; тап «Подготовлены документы (N шт.)» без доступного плана — без реакции; решение — отдельная D80.

## Подход
- **Запись — по сигналу приложения, fire-and-forget**, через один сервис `PreparedDocumentsReporter` в `case_data`: `local_date` с устройства, вызов без `await`, ошибки глотаются и пишутся в лог (только `template_id` и тип сбоя). Вызывают use case'ы S8 и S9 — блоки не знают о событии. Альтернатива — вызов из каждого блока или свой use case в каждой фиче — дублирует обработку ошибок в четырёх местах.
- **Склейку повторов делает бэкенд** (по делу, `local_date` и набору `template_ids`) — в `HistoryTimeline` нового нет, только строка и тап.
- **Тап по одному документу** сам находит шаг: `PlanRepository.getPlan` по тапу и поиск шага по документу, вынесенный в `alimony_core` (сейчас приватный `_exitStep` в «Мои подачи») — один источник правды для S10 и «Мои подачи». Любой сбой или документа нет в плане — S9 «из каталога» (офлайн покажет сам S9). Тап по нескольким — текущий S8.
- `history` не зависит от `documents` (D46): место документа — свой тип `HistoryDocumentPlace`, `DocumentRoute` собирает `navigation`.

## Шаги
0. **Коммиты правок аналитика** (сейчас не закоммичены в рабочем дереве):
   - `[AG-0046] contract: markDocumentsPrepared и CaseEvent.document_prepared (proposed)` — оставшиеся хунки `docs/api/openapi.yaml` и `docs/open-questions.md` (Q69). `contract_version` не поднимаем: `contract/` нет (D44).
   - `[AG-0046] workflow: анализ части 2` — `01-analysis.md` и `task.md`.
   - WIP пользователя (`.claude/commands/role/*`, `.workflow/roles/*`, `.workflow/templates/*`, `.workflow/README.md`, `.gitignore`) не коммитить.
1. **`alimony_core`: поиск шага по документу.** Расширение на `Plan` (рядом с `models/plan/plan.dart`): `stepWithDocument(String templateId)` — первый шаг, в `documents` которого есть документ, иначе `null`; `hasDocument(String templateId)` — документ в `Plan.documents`. `my_submissions_builder.dart` (`_exitStep`) переводим на него без смены поведения. Unit-тесты.
2. **`case_data`: запись события.**
   - `HistoryUrls.preparedDocuments(caseId)`; `HistoryRemoteDataSource.markDocumentsPrepared` — `POST`, тело `{template_ids, action, local_date}` (DTO-запрос через `json_serializable`), `204`.
   - `CaseHistoryRepository.markDocumentsPrepared({caseId, templateIds, action, localDate})`; `action` — enum `PreparedDocumentsAction { download, share }`.
   - `domain/services/prepared_documents_reporter.dart` — `PreparedDocumentsReporter.report({caseId, templateIds, action})`: `void`, внутри `unawaited`; `local_date` — местная дата из `AppClock`; пустой список — без вызова; ошибки (`AppFailure` и прочие) глотает, в лог — `template_id` и тип сбоя.
   - DI в `case_di_module.dart` (`SystemAppClock`, `Logger`), экспорт из `case_data.dart`.
   - Тесты: data source (путь, тело), репозиторий, сервис — `local_date` у полуночи, ошибка не выходит наружу, пустой список не уходит.
3. **`case_data`: чтение события.** `DocumentPreparedEventResponse {templateIds}` в `case_event_response.dart`; маппер `document_prepared` → `HistoryDocumentsPrepared(id, at, templateIds)` в `case_history_item.dart`; нет блока или пустой список — `null` (пропуск, D15). Тест в `case_history_repository_impl_test.dart`.
4. **`plan`: вызов с S8.**
   - `DownloadDocumentUseCase` — `report` только при `FileSaveResult.saved`, `[templateId]`, `download`.
   - `DownloadPlanDocumentsUseCase` — только при `saved`, `template_ids` документов, попавших в .zip (частичный сбой — только собравшиеся), `download`.
   - DI `plan_di_module.dart`. Тесты: `saved`, `cancelled`, `missingFields`, частичный сбой, пустой архив — вызова нет.
5. **`documents`: вызов с S9.**
   - `SaveDocumentUseCase` — `report` после `saved`; `ShareDocumentUseCase` — после вызова шита без `ShareFailure` (К-5: «при открытии шита»).
   - В параметры обоих — `caseId` и `templateId`, `DocumentBloc` берёт их из `state.target`. DI `document_di_module.dart`.
   - Тесты use case'ов и блока: отмена «Сохранить» и `ShareFailure` — без вызова.
6. **`history`: строка и тап.**
   - `HistoryItemRow`: `HistoryEventRow.icon`, `AlgIcons.description`, `HistoryEventTone.accent`, шеврон. Один документ — `historyDocumentPrepared(title)` по `catalog[templateId]?.title`, без названия — `historyDocumentPreparedUntitled`; больше одного — `historyDocumentsPrepared(count)`.
   - `domain/entities/history_document_place.dart` — sealed: шаг плана (`number`, `title`, `deadline`, `planCreatedAt`, `turnId`), документ плана без шага (`planCreatedAt`, `turnId`), «из каталога» (`turnId?`).
   - `domain/usecases/resolve_history_document_use_case.dart` — `getPlan` + `stepWithDocument` / `hasDocument` → `HistoryDocumentPlace`; любой `AppFailure` (`404`, сеть, `5xx`) → «из каталога».
   - Bloc: событие `CaseHistoryDocumentTapped(eventId)`, `droppable`. Один документ — use case → `CaseHistoryOpenDocumentCommand(templateId, place)`. Несколько — `state.currentPlan?.turnId`, иначе `getPlan().turnId` → `CaseHistoryOpenCurrentPlanCommand`; не вышло — без реакции.
   - Роутер: `CaseHistoryRouter.openDocument(context, {required templateId, required HistoryDocumentPlace place})`; `CaseHistoryRouterImpl` — `DocumentRoute` с `entry: DocumentEntry.plan` (шаг или документ плана) или `DocumentEntry.catalog`. Несколько — существующий `openCurrentPlan`.
   - DI `case_history_di_module.dart` — `PlanRepository`.
7. **ARB** (`app_ru.arb`): `historyDocumentPrepared` «Подготовлен документ «{title}»», `historyDocumentPreparedUntitled` «Подготовлен документ», `historyDocumentsPrepared` «Подготовлены документы ({count} шт.)». Генерация локализации.
8. **Mockoon** (`mockoon/alimentgo_mock.json`):
   - `POST api/v1/cases/:case_id/prepared-documents` — `204`; `case_id` «gone» — `404 case_not_found`; `401` как у соседей.
   - Первая страница основного журнала: `document_prepared` с одним документом текущего плана мока, с набором из 4 документов и с одним `template_id` вне плана мока (выход «из каталога»).
9. **Тесты S10.** Блок-тест: один документ — шаг, документ плана без шага, нет в плане, сбой `getPlan`; несколько — с `currentPlan` и без (через `getPlan`, и без реакции при сбое). Тест use case'а. Виджет-тест строк (название, без названия, N шт.). Снимок `s10_list` переснять. Тест `CaseHistoryRouterImpl.openDocument` в `navigation`.
10. **Документация.**
    - `docs/decisions.md` — **D80**: событие по сигналу приложения, fire-and-forget, склейка на бэкенде по `local_date`, момент «успеха» (сохранение / открытие шита), тап по одному и по нескольким; ссылка из D79.
    - `docs/design-documentation.md` — строка S10.
    - `docs/followups.md` §32 — закрыть (часть 2 сделана), оставшееся (Q81 тексты) — в Q81.
    - `CLAUDE.md` — строка AG-0046 (часть 2), в структуре `case_data` — `PreparedDocumentsReporter`.
    - `03-dev-notes.md` — раздел «Часть 2».

## Затрагиваемые модули и файлы
- `modules/alimony_core`: расширение `Plan`, тесты.
- `modules/case_data`: `data/history_urls.dart`, `data/data_source/history_remote_data_source.dart`, DTO запроса и `case_event_response.dart`, `case_event_mapper.dart`, `repository/case_history_repository_impl.dart`, `domain/repository_interfaces/case_history_repository.dart`, `domain/entities/case_history_item.dart`, `domain/services/prepared_documents_reporter.dart`, `di/case_di_module.dart`, `case_data.dart`, тесты.
- `modules/plan`: `download_document_use_case.dart`, `download_plan_documents_use_case.dart`, `di/plan_di_module.dart`, тесты.
- `modules/documents`: `save_document_use_case.dart`, `share_document_use_case.dart`, `document_bloc.dart`, `di/document_di_module.dart`, тесты.
- `modules/submissions`: `my_submissions_builder.dart` — на расширение `Plan`.
- `modules/history`: `history_item_row.dart`, новые `history_document_place.dart` и `resolve_history_document_use_case.dart`, bloc (`event`, `command`, `bloc`), `case_history_view.dart`, `router/case_history_router.dart`, DI, тесты, снимок `s10_list`.
- `modules/navigation`: `case_history_router_impl.dart`, тест.
- `packages/common_base`: `app_ru.arb`, генерация.
- `mockoon/alimentgo_mock.json`.
- Документация: `docs/decisions.md`, `docs/design-documentation.md`, `docs/followups.md`, `CLAUDE.md`; правки аналитика — `docs/api/openapi.yaml`, `docs/open-questions.md`.

## Вне scope
- Очередь повторов и офлайн-буфер событий.
- Подпись «скачан / отправлен» (`action` в событие не попадает).
- Лента всех дел `GET /turns` (Q70 Д-130, `hist-*`).
- Скачивание на S8 в архиве (D72, Д-131).
- Индикатор загрузки на время `getPlan` по тапу.

## Риски и запасные варианты
- «Поделиться» засчитывается при открытии шита, даже если его закрыли; скачивание без сети событие теряет — приняты аналитиком.
- Тап по нескольким документам без доступного плана — без реакции (согласовано).
- `getPlan` по тапу — задержка без индикатора; если на устройстве заметна — вопрос дизайнеру (индикатор в строке).
- `SaveDocumentUseCase` / `ShareDocumentUseCase` получают `caseId` и `templateId` — правка сигнатур и их тестов; если они используются вне S9 — проверить grep и поправить вызовы.

## Критерии готовности
- Чек-лист SPEC §6 — пункт «Подготовлен документ «…»» выполнен.
- Запрос `prepared-documents` уходит только после сохранения (S8, S9) или открытия шита (S9); отмена «Сохранить» — без запроса; «Скачать все» — один запрос со списком попавших в архив.
- S10: одна строка на документ и одна на набор; тап по одному — S9 «в плане» или «из каталога», по нескольким — S8.
- `fvm dart run melos run analyze` чист; тесты затронутых пакетов зелёные (падения снимков `auth`, `ui_kit` — известный дрейф).
- На устройстве против Mockoon: строки видны, тапы ведут куда надо, запрос в Alice после «Скачать» / «Поделиться» на S9 и `download` / «Скачать все» на S8.
- D80 записана, §32 закрыт.
