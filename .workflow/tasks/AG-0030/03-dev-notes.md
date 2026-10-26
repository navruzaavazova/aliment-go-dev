# Заметки разработки — AG-0030

Ветка `feature/AG-0030` ответвлена от `feature/AG-0029` (AG-0029 ещё не в `staging`). После мержа AG-0029 нужен rebase на `staging`, base PR — `staging`. Коммиты идут по шагам плана: `058c21a` (контракт) … `9750a5c` (доки).

Решения П-1…П-5 из плана пользователь подтвердил до начала разработки, все взяты в рекомендованном варианте.

## Что сделано
- **Шаг 0.** Создана ветка; незакоммиченные правки аналитика в `openapi.yaml` и `open-questions.md` перенесены на неё.
- **Шаг 1, контракт** (`058c21a`, отдельным коммитом):
  - `openapi.yaml` — как у аналитика, `x-pii` сверены у каждого нового поля;
  - D69 в `decisions.md`, шапка реестра — D1–D69;
  - Д-102 (П-3) добавлен в Q63 и в `docs/questions-designer.md`; Q64 для бэкенда завёл аналитик.
- **Шаг 2, `case_data`:**
  - DTO `CaseDigestResponse` (с `CaseCountsResponse`), `NearestReplyResponse`, новые поля `NextActionResponse`;
  - сущности `CaseDigest` / `CaseCounts`, `NearestReply`, enum `ExitReason` (с `unknown`);
  - `CaseSummary.digest` по умолчанию `CaseDigest.empty`: ответ сервера без `digest` или `counts` даёт нули, разбор не падает;
  - `deadline_kind` — существующий `TrackDeadlineKind`, незнакомое значение — `unknown`.
- **Шаг 3, устройство:**
  - `LocalIntakeDraft.step` = `IntakeDraft.resumeStep.number`, плюс константа `LocalIntakeDraft.stepCount = 6`;
  - в `CaseVisitService` — `markTransferred`, `transferred`, `clearTransferred`; пометки хранятся отдельным ключом `case_transferred` и чистятся вместе с отметками (`retainOnly`, `clear`, `CaseLocalReset`);
  - `IntakeSyncState.startedAsGuest` ставится, когда отправка упёрлась в отсутствие сессии, а дела ещё нет;
  - удачный `POST /cases` по такому черновику вызывает `markTransferred`, в том числе при повторе после потерянного ответа;
  - `CaseVisitObserver` при открытии S3, S8 и S9 снимает пометку.
- **Шаг 4, `ui_kit`:**
  - `CaseCard.counters` — `StatusPill` s24 `inProgress` в `Wrap`, у обеих версий карточки;
  - `CaseCard.eyebrow` — `history` 14 и `caps accentText`, семантика без капса;
  - `NowCard.icon` и `AlgIcons.markEmailUnread`;
  - галерея всех `card-*`, widget-тесты, goldens, `docs/design.md`.
- **Шаги 5–6, `cases`:**
  - `CaseStateResolver` (`resolve` для `CaseSummary`, `ofCase` для `Case` на S3);
  - `CaseOrder`; `NowPicker` — фильтр уровней 1–6 по уже отсортированному списку;
  - `CaseCardMapper` и `CaseCardView`, `NowTexts` по SPEC §5, `CaseStatePill`;
  - `CasesRouter.openTurn` и `CasesOpenTurnCommand`;
  - ARB: добавлены ключи SPEC §5 и ANSWERS; удалены `casesShort*`, `casesNowIntake*`, `casesNowAppeal*`, `casesNowStop*`, `casesNowReady{Title,Text}`, `casesNowStale*`, `casesNowMissingText`, `casesPillAppeal`, `casesPillStop`, `casesActionContinue`;
  - удалены `CasePill`, `CasePillKind`, `NowKind`, `CasePillView`.
- **Шаг 7, Mockoon:**
  - `GET cases` по умолчанию — 18 дел во всех состояниях;
  - флажком «по умолчанию»: `s2-sorted` (5 дел), «ждём ответ» с полной карточкой и прежние варианты (3 дела, 1 дело, 0, 401, 500);
  - у `next_action` в `GET cases/:id` добавлены новые ключи со значением `null`;
  - все 200-тела временным тестом прогнаны через DTO приложения (28 карточек) — разбираются;
  - таблица моков в `docs/install.md`.
- **Шаг 8, доки:**
  - строка S2 в `design-documentation.md` переписана;
  - `followups.md`: §22 обновлён, новый §23;
  - `CLAUDE.md`: строка AG-0030, `CaseStateResolver` в описании `modules/cases`, D1–D69.

## Отклонения от плана
| Пункт плана | Что сделано вместо | Почему |
|---|---|---|
| Шаг 1: новая `contract_version` | Без версии: правка `openapi.yaml` и D69, как в AG-0029 (`a1375f8`) | `contract/` и `VERSION` в репозитории пока нет (D44) |
| Шаг 3: флаг гостя «в состоянии отправки», `markTransferred` из `intake` | Так и сделано, но через прямую зависимость `IntakeSyncServiceImpl` → `CaseVisitService` (оба из `case_data`), а не через стрим `PendingCaseService.created` | Пометка переживает перезапуск и не теряется, если наблюдатель был отцеплен; контракт `PendingCaseService` не трогали |
| Шаг 6: прогресс и «N из 16» брать из `SubmissionCardMapper` | Две маленькие функции в `CaseCardMapper` на тех же ключах ARB (`submissionsElapsedWorkingDays` / `…CalendarDays`) | Фича `cases` не может зависеть от фичи `submissions` (D46) |
| Шаг 4: иконка у `NowCard` (в плане — только `markEmailUnread`) | Иконку выбирает фича: `error` / `markEmailUnread` / `gavel` | SPEC §1: у `stop` — `gavel` |
| — | Тест `navigation/intake_flow_test` открывает анкету через карточку-черновик (`7d7eb2c`) | «Закончите анкету» в «Сейчас» убрана по SPEC |
| Шаг 5: порядок счётчиков, `planStale` вторым (по перечню SPEC §2) | По приоритету §1: жалобы → ждут данных → к подаче → план устарел → ждут ответа | SPEC §2 говорит «в порядке приоритета», а перечень с ним расходится; в макете обоих счётчиков сразу нет. Вопрос дизайнеру — ⏳ Д-103 (ревью) |

## Ключевые решения
- **Главное состояние** (`CaseStateResolver._main`):
  1. 1–2 из `next_action`;
  2. если идёт ход — `analyzing`;
  3. 3–6 из `next_action`;
  4. `plan_status: stale` без повода — `planStale` (страховка, как в AG-0029);
  5. `awaiting_reply > 0` — `awaitingReply`;
  6. `status: draft` или незаконченная анкета на устройстве — `draft`.
  
  Поводы 3–6 и их счётчики отбрасываются при `active_turn_id`, даже если сервер их прислал: защита до ответа Q64.
- **Счётчики:**
  - собираются в порядке уровней: жалобы → нужны данные → к подаче → план устарел → ждут ответа; берутся первые два;
  - счётчик того же вида, что главное состояние, не показывается;
  - у `stop`, `draft`, `analyzing` и дела без состояния счётчиков нет;
  - «план устарел» как счётчик — по `plan_status: stale`, числа в `digest` для него нет.
- **Выход.** Вид пилюли (`AppealExit`) и срок жалобы (`AppealDeadline`) — две независимые оси. Пилюля зависит от вида (ОТКАЗ / ОПРЕДЕЛЕНИЕ / ОТПИСКА); подпись и текст «Сейчас» — от срока:
  - истёк (`due_at` < сегодня по `AppClock`) — «срок жалобы истёк»;
  - идёт — отказ или определение;
  - нет — отписка («в плане» / «можно обжаловать») или отказ по 157 УК.
  
  Справка и уведомление — как отписка; незнакомый `exit_reason` — как отказ.
- **Порядок** (`CaseOrder`):
  - ранг — удвоенный индекс уровня; дело без состояния встаёт между «ждём ответ» и черновиками;
  - «срок вышел» и «ждём ответ» — по сроку ↑, «все в пути» — после;
  - выход: сначала с идущим сроком по сроку, затем остальные по `response_at` ↓, без даты — в конце;
  - прочие уровни — `updated_at` ↓, анкета без дела — первой среди черновиков;
  - при равенстве — `id`.
- **«Сейчас»** — `NowPicker.pick(sorted)`: уровни 1–6 в порядке списка. Поэтому «Сейчас» всегда совпадает с первой такой карточкой (П-1).
- **Черновик:**
  - анкета этого дела на устройстве не закончена — `step`, нажатие ведёт в анкету;
  - анкета этого дела закончена — `noPlan` (⏳ Д-102), нажатие — S3;
  - анкеты этого дела на устройстве нет — `elsewhere`, нажатие — S3;
  - локальная анкета без дела — нажатие всегда в анкету.
- **Подпись полной карточки** «{должник} · N подач» с прогрессом — только когда есть и срок, и вид срока (рабочие дни или сутки). Иначе подпись как у компактной.
- **Тексты «Сейчас»:**
  - `{subject}` = «{дело} · {должник}», точка в конце срезается: инициалы уже кончаются точкой, иначе вышло бы «А..»;
  - «Документ добавлен в план.» дописывается по `in_plan`;
  - у «нужны данные» вторая фраза о готовых документах (`counts.ready_to_submit`) опускается при 0;
  - тексты ⚖ (157 УК, истёкший срок) — отдельными ключами ARB.
- **Шит «Ещё N»:** подпись — главная строка без должника (П-5); граница и цвет `error` — только у «срок вышел» (раньше — у всех уровней 1–3).
- **ПДн.** `debtorShortName` не логируется: в `case_data` и `cases` новых `logger` нет. Сводка живёт только в памяти экрана.

## Затронутые файлы
- Доки: `docs/api/openapi.yaml`, `docs/decisions.md` (D69), `docs/open-questions.md`, `docs/design-documentation.md`, `docs/design.md`, `docs/followups.md` (§22, §23), `docs/install.md`, `CLAUDE.md`, `.workflow/tasks/AG-0030/docs/questions-designer.md` (Д-102).
- `modules/case_data`:
  - `data/dto/case_digest_response.dart`, `nearest_reply_response.dart`, `next_action_response.dart`, `case_summary_response.dart` (+ `.g.dart`);
  - `data/mapper/case_summary_mapper.dart`;
  - `domain/entities/case_digest.dart`, `nearest_reply.dart`, `exit_reason.dart`, `next_action.dart`, `case_summary.dart`;
  - `domain/services/case_visit_service.dart`, `local_intake_draft_service.dart`;
  - `data/service/case_visit_service_impl.dart`, `case_local_reset.dart`, `data/storage/case_storage_key.dart`, `case_data.dart`;
  - тесты мапперов и сервиса отметок.
- `modules/intake`:
  - `domain/entities/intake_sync_state.dart` (+ `.g.dart`);
  - `domain/repository_interfaces/intake_draft_repository.dart`, `data/repository/intake_draft_repository_impl.dart`;
  - `data/service/intake_sync_service_impl.dart`, `di/intake_shared_di_module.dart`;
  - `test/data/service/intake_sync_service_impl_test.dart`.
- `modules/navigation`: `services/case_visit_observer.dart`, `router_impls/cases_router_impl.dart`, тесты observer, DI и `intake_flow_test`.
- `modules/ui_kit`:
  - `cards/case_card.dart`, `cards/now_card.dart`, `theme/alg_icons.dart`, `gallery/sections/cases_section.dart`;
  - `test/patterns/cases_test.dart`, `cases_golden_test.dart`;
  - goldens `cases.png`, `cases_360.png`.
- `modules/cases`:
  - новые файлы: `domain/case_state_resolver.dart`, `domain/case_order.dart`, `domain/entities/case_state.dart`, `presentation/cases/case_card_mapper.dart`, `presentation/cases/case_card_view.dart`, `presentation/widgets/case_state_pill.dart`;
  - переписаны: `cases_builder.dart`, `now_picker.dart`, `case_list_item.dart`, `now_item.dart`, `cases_overview.dart`, `load_cases_use_case.dart`, `case_hub_builder.dart`, `case_hub_data.dart`, `cases_bloc.dart`, `cases_command.dart`, `cases_view.dart`, `cases_sheet.dart`, `now_texts.dart`, `case_hub_view.dart`, `cases_router.dart`, `cases_di_module.dart`;
  - удалены: `case_pill.dart`, `case_pill_kind.dart`, `now_kind.dart`, `case_pill_view.dart`;
  - тесты: `case_state_resolver_test`, `case_order_test`, `now_picker_test`, `cases_builder_test`, `use_cases_test`, `case_hub_builder_test`, `cases_bloc_test`, `cases_view_test`, фикстуры.
- `packages/common_base/lib/localization/app_ru.arb` и сгенерированная локализация.
- `mockoon/alimentgo_mock.json`.

## Проверка
- **`fvm dart run melos run analyze`:** чисто (analyzer, `dart_code_linter`, `check_l10n`, `check_ui_kit`).
- **`fvm dart run melos run test`:**
  - зелёные: core_contracts 30, network 75, alimony_core 97, debug_service 76, common_base 95, case_data 166, reference 47, cases 148, tokens 35, situation 115, plan 134, submissions 62, navigation 95, turn 173, intake 687, documents 108;
  - `auth` +271 −27 и `ui_kit` +361 −17 — упали только goldens.
- **Упавшие goldens:**
  - `auth` (27) и 16 снимков `ui_kit` (`badges`, `blocks`, `buttons`, `lists`, `navigation`, `theme`, `fonts_smoke`) — известный дрейф рендера на машине, к задаче не относится;
  - 17-й в `ui_kit` — `patterns/goldens/submission_cards.png`, расхождение 7,71 %. **Падает и на базе AG-0029** (проверено откатом `ui_kit/lib` к `9bd6691`), значит сломан раньше. В этой задаче не перегенерировался.
- **Goldens, обновлённые осознанно:**
  - `ui_kit/test/patterns/goldens/cases.png` — в секцию добавлены все состояния `CaseCard`, высота поверхности снимка 3600 → 4700, иначе низ обрезался;
  - `cases_360.png` — у карточки появились счётчики («12 жалоб», «11 ждут данных») и пометка.
  
  Оба снимка просмотрены глазами.
- **На устройстве — не прогнано.** S2 против Mockoon, `s2-sorted`, полная карточка, переход S6 с «Идёт разбор», гостевая пометка после входа, 360 × 640 и тёмная тема не проверены. **Для тестировщика это блокер.** Устройства в сессии не было. Покрытие тестами: widget-тест каждого состояния карточки и «Сейчас», 360 × 640 с удвоенным названием — в тесте, без голдена.
- **Харнесс:** не нужен — промпт, валидатор и контракт хода не тронуты.

## Ревьюверу смотреть особо
- **`CaseStateResolver._main` и `_counters`** — правило «идёт ход отбрасывает 3–6» и «счётчик того же вида, что главное, не показываем». Второе — моя трактовка «остальные состояния» из SPEC §2: у дела с главным «отказ» и `appeals = 2` счётчика «1 жалоба» нет.
- **Fallback `plan_status: stale` → `planStale`** при `next_action: null` — сохранён из AG-0029.
- **`IntakeSyncServiceImpl._sendOnce`:**
  - флаг гостя ставится только при `caseId == null`;
  - `markTransferred` вызывается после `_markSent`, в том числе на повторном `POST` — повторная пометка безвредна, пометки хранятся множеством;
  - если сессия просто истекла и не обновилась, анкета тоже пометится как гостевая — осознанно.
- **`NowTexts`** бросает `StateError` для уровней вне 1–6. Это инвариант `NowPicker`, но всё же исключение в UI-коде.
- **Срез точки в `{subject}`.** Если название дела само кончается точкой, она тоже срежется — шаблон всё равно её поставит.
- **Порядок в шите поменялся:** теперь это порядок списка, а не «последнее открытое» (изменение D68, записано в D69).
- **ПДн:** `debtorShortName` попадает в `Equatable.toString` у `CaseSummary` — в prod логов сводки нет, дебаг-лента под `DebugAvailability` (D39).

## Известные ограничения / TODO
- **Отметки «последнее открытое» без читателя:** `markOpened`, `lastOpened`, `CreatedCaseVisitMarker` пишут время, которое никто не читает. Наблюдатель нужен — он снимает гостевую пометку. Решить: удалить или оставить (`followups.md` §23).
- **Анкета, стёртая «Новым делом».** Её дело без плана показывается «анкета на другом устройстве · плана нет», а не «плана нет»: признака «анкета закончена» с сервера нет (§23, вместе с Д-102).
- **Тексты-черновики:**
  - подпись «плана нет» — ⏳ Д-102;
  - подписи без числа («документы не поданы», «документы ждут данных», «срок ответа вышел») — ⏳ Q61/Q63;
  - тексты ⚖ — ⏳ Q60 К-5.
- **Определение без срока жалобы** (сервер так не должен отдавать) получает тексты отказа по 157 УК при пилюле ОПРЕДЕЛЕНИЕ.
- **Только пилюля на S3:** счётчиков и подписи там нет (П-2, вне scope).
- **Бэкенд (⏳ Q64):** `digest`, поля `NextAction`, маскирование `debtor_short_name` в логах и кэше → после ответа `x-status: confirmed`. Порядок уровней — клиент (⏳ Q60 К-3).
- **Mockoon:** у «срок вышел» и «срок жалобы истёк» даты фиксированные (30.09 и 10.10.2026); от сегодня считаются только идущие сроки.

## Исправления по ревью/тестам (итерация 1)

Коммиты `176d3ef` (код), `947d681` (Mockoon), `3b3008b` (вопросы и followups).

**Важные**
1. **Дело без плана и без повода** (`active`, плана и хода нет, `next_action: null` — после `need_info` или `failed`). Код не менялся, по решению ревью ждём ответов:
   - вопрос бэкенду в Q64: какой `status` у такого дела до первого плана;
   - вопрос дизайнеру в Д-102: пилюля и подпись;
   - запись в `docs/followups.md` §23.
2. **Порядок счётчиков.** Код оставлен по приоритету §1:
   - строка в «Отклонениях от плана» выше;
   - вопрос дизайнеру Д-103 в Q63 и `docs/questions-designer.md`;
   - запись в followups §23.
3. **Мок `s2-sorted`.** У «Исполнительный лист не принят» теперь `ready_to_submit: 0`. Моки прогнаны через `CasesBuilder` временным тестом: «Сейчас» — срок вышел, «Ещё 2 дела»; счётчики: у срока — «1 жалоба · 2 ждут данных», у «нужны данные» — только «план устарел». Как в макете.
4. **`counts.appeals`.** У всех 7 дел с `appeal_running` во всех вариантах `GET cases` теперь `appeals ≥ 1` — главный выход входит в число, как в `openapi.yaml`. На UI это не влияет: у главного выхода счётчика жалоб нет.

**Незначительные**

5. **`CaseVisitServiceImpl.lastOpened`.** Битые отметки стирают только свой ключ `case_visits`, гостевые пометки `case_transferred` остаются. Новый тест «битые отметки — гостевые пометки не стираются».
6. **Правило «вид выхода × срок» теперь в одном месте** — `CaseState.appealVariant` (новый enum `AppealVariant`: `refusal`, `ruling`, `formalReply`, `noDeadline`, `expired`):
   - порядок веток: истёк → отписка → отказ или определение с идущим сроком → без срока;
   - `CaseCardMapper._appealLine` и `NowTexts._appeal` берут вид отсюда и разбирают его в одинаковом порядке, так что правка по Q60 К-5 — в одном месте;
   - отписка с `due_at` теперь и в карточке, и в «Сейчас» — отписка;
   - тесты: резолвер (группа `appealVariant`) и widget-тест «отписка со сроком — отписка и в карточке, и в „Сейчас“».
7. **`NowTexts.of`** для уровней вне 1–6 вместо `StateError` делает `assert` и отдаёт запасной текст: заголовок — строка карточки, текст — «{дело} · {должник}», кнопка — существующий ключ `casesHubOpenPlan` («Открыть план»). Нажатие, как и раньше, открывает S3 (`CasesBloc._onNowAction`). Подпись «Открыть план» с этим не совпадает, но ветка недостижима, пока `NowPicker` отдаёт только 1–6; новый текст не сочиняли.

**Проверка**
- `fvm dart run melos run analyze` — чисто (analyzer, `dart_code_linter`, `check_l10n`, `check_ui_kit`).
- Тесты затронутых пакетов зелёные: `case_data` +167, `cases` +153, `navigation` +95. Полный `melos run test` повторно не гонялся: остальные пакеты эти коммиты не трогали. Goldens не менялись.
- На устройстве по-прежнему **не прогнано**, для тестировщика это блокер (см. «Проверку» выше и раздел «Тестировщику» в `04-review.md`).

