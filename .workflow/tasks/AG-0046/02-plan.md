# План реализации — AG-0046

Только **часть 1** (клиент). Часть 2 — событие `document_rendered` и эндпоинт доставки документа — возвращена на анализ: эндпоинта нет даже в `draft`, формат события и дедупликация (README пакета, «Открыто» п. 2–3) — решения аналитика. Черновик для аналитика — шаг 9, `docs/followups.md` §32.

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
