# План реализации — AG-0030

## Подход

Главное состояние карточки, её счётчики, «Сейчас», «Ещё N дел» и порядок S2 считает **одна функция** — `CaseStateResolver` в `modules/cases/domain`. Не в `alimony_core`: на результат влияют локальный черновик анкеты и гостевая пометка, а это свойства устройства, а не дела. Резолвер заменяет `CasePill` / `CasePillKind` и ранги `NowKind` из AG-0029; `NowPicker` становится фильтром по уровням 1–6 поверх уже отсортированного списка.

Сервер отдаёт `next_action` (старший повод) и `digest` (счётчики, ближайший срок, имя должника). Клиент добавляет только то, что знает лишь он: `analyzing` по `active_turn_id`, `awaitingReply` по `digest.counts.awaiting_reply`, `draft` — с черновиком на устройстве или «на другом устройстве», вариант выхода и истёкший срок жалобы по `AppClock.today()`. Правила `next_action` на клиенте не дублируются.

Подписи карточки собирает `CaseCardMapper` в presentation по образцу `SubmissionCardMapper`: прогресс и «N из 16 рабочих дней» / «N из 10 суток» берём оттуда же. Кит получает два слота у `CaseCard` (счётчики, пометка над заголовком) и параметр иконки у `NowCard`.

**Решения планировщика, подтвердить с пользователем до ревью.** Пользователь попросил итог, не ответив на вопросы обсуждения, поэтому по ним взяты рекомендованные варианты:

| # | Вопрос | Принято | Альтернатива |
|---|---|---|---|
| П-1 | Порядок «Сейчас» внутри уровня | один компаратор SPEC §3 на всё: «Сейчас» — первое дело списка среди уровней 1–6, «Ещё N» — остальные 1–6 в том же порядке. Отметки «открыто» в порядке больше не участвуют — в D69 это записано как изменение D68 | оставить в «Сейчас» порядок D68 (последнее открытое → `updated_at`) — тогда «Сейчас» и верх списка могут расходиться |
| П-2 | Пилюля сводки S3 | из того же резолвера, только главное состояние (без счётчиков и подписи) — подписи пилюль на S3 становятся SPEC-овскими | оставить на S3 старый `CasePill.ofCase` — два словаря пилюль |
| П-3 | Анкета закончена, плана и хода нет (`status: draft`) | ЧЕРНОВИК, подпись «{должник} · плана нет» **черновиком ⏳**, нажатие → S3; вопрос дизайнеру Д-102 в `docs/open-questions.md` (Q63) | — |
| П-4 | Когда снимается гостевая пометка | при любом «открыто» по D68 — S3, S8, S9 (с «Сейчас» можно попасть сразу на S8/S9) | только S3, как в анализе |
| П-5 | Подписи шита «Ещё N дел» | главная строка подписи карточки без «{должник} ·»; старые `casesShort*` удаляются | расширять набор Д-82 новыми ключами |

Почему не альтернативы: П-1 — SPEC требует одной функции, и «Сейчас», не совпадающее с первой карточкой, выглядит как баг. П-2 и П-5 — один словарь вместо двух. П-4 — то же определение «открыто», что уже есть в `CaseVisitObserver`.

## Шаги

0. **Ветка.** AG-0029 ещё не влит в `staging`, поэтому `feature/AG-0030` ответвляется от `feature/AG-0029`. Незакоммиченные правки `docs/api/openapi.yaml` и `docs/open-questions.md` переезжают на неё. После мержа AG-0029 — rebase на `staging`, base PR — `staging`.

1. **Контракт** — отдельный коммит `[AG-0030] contract: CaseSummary.digest, NextAction — выход и срок жалобы (D69)`:
   - `openapi.yaml` — как сделал аналитик (`CaseDigest`, `NearestReply`, поля `NextAction`, `x-status: proposed`); сверить `x-pii` у каждого нового поля;
   - `docs/decisions.md` — D69: `digest`, `debtor_short_name` — первое ПДн в `listCases`, один приоритет, П-1 (изменение D68), П-2, П-4, баннер на S2 убран; шапка реестра → D1–D69;
   - `docs/open-questions.md` — Q64 бэкенду; Д-102 (П-3) дизайнеру.

2. **`case_data` — данные:**
   - DTO `CaseDigestResponse`, `NearestReplyResponse`, поля `NextActionResponse` (`exit_reason`, `response_at`, `deadline_kind`, `deadline_total`, `elapsed`), `CaseSummaryResponse.digest` — `json_serializable`, сгенерировать;
   - сущности `CaseDigest` (`debtorShortName`, `submissions`, `counts`, `nearestReply`, `factsUpdatedAt`), `CaseCounts`, `NearestReply`; enum `ExitReason` (`refusal`, `ruling`, `formalReply`, `certificate`, `notice`, `unknown`) с `@JsonValue`; `deadline_kind` — существующий `TrackDeadlineKind` (`null` → `null`), нового enum не заводить;
   - `NextAction` — новые поля; `CaseSummary.digest` (обязательное; у отсутствующего в ответе — пустой digest с нулями, разбор не падает);
   - мапперы и тесты мапперов: полный digest, черновик с нулями, `nearest_reply: null`, незнакомый `exit_reason` → `unknown`, `debtor_short_name: null`;
   - проверить, что `CaseSummary` и DTO не логируются в prod-сборке (логи — только за `DebugAvailability`, D39).

3. **`case_data` + `intake` — устройство:**
   - `LocalIntakeDraft.step` (1–6, позиция `IntakeDraft.resumeStep` в порядке шагов, S4.6 пятым); заполняет `IntakeSyncServiceImpl.status()`; тест на номер каждого шага;
   - `CaseVisitService`: `markTransferred(caseId)`, `transferred()` → `Set<String>`, `clearTransferred(caseId)`; чистятся вместе с отметками (`retainOnly`, выход из сессии); реализация и тесты — `case_visit_service_impl.dart`;
   - `intake`: в состоянии отправки черновика флаг «начат гостем» (выставляется при записи черновика без сессии); `POST /cases` по такому черновику прошёл → `markTransferred(caseId)`, флаг снимается. Тесты: гость → вход → создание помечает; создание под аккаунтом не помечает; перенос не дошёл с первой попытки → пометка при следующей удачной отправке;
   - `navigation/CaseVisitObserver`: при отметке «открыто» (S3, S8, S9) ещё и `clearTransferred`; тест.

4. **`ui_kit`:**
   - `CaseCard`: `counters` (`List<String>` → `StatusPill` s24 `inProgress`, перенос в `Wrap`, рисуются и у компактной) и `eyebrow` (строка над заголовком: иконка `history` 14 + caps `accentText`);
   - `NowCard`: `icon` у `urgent` (по умолчанию `AlgIcons.error`); `AlgIcons.markEmailUnread`;
   - галерея (`cases_section.dart`): все 10 состояний `card-*`, полная и компактная, удвоенное название;
   - widget-тесты и golden-снимки **только** `CaseCard` и `NowCard` (светлая тема, 360 × 640); чужие падающие goldens не трогаем;
   - `docs/design.md` — слоты паттернов.

5. **`cases` — домен:**
   - `CaseStateKind`: `overdue`, `appeal`, `stop`, `needsFields`, `ready`, `planStale`, `analyzing`, `awaitingReply`, `draft` (объявлены по приоритету, `rank`); `AppealVariant`: `refusal`, `ruling`, `formalReply` (отписка, справка, уведомление), `noDeadline` (отказ без срока, 157 УК), `expired`; `inPlan`;
   - `CaseState` — главное состояние + вариант + `counters` (`CaseCounter`: `appeals(n)`, `planStale`, `missingData(n)`, `ready(n)`, `awaitingReply(n)`; не больше двух, по приоритету; у `stop`, `draft`, `analyzing` — пусто) + данные для подписи (дата, число, `nearestReply`, `inTransit`);
   - `CaseStateResolver.resolve(summary, {localDraft, today})`: `next_action` → главное 1–6 (незнакомый `kind` — как в AG-0029, повода нет); при `active_turn_id` — 3–6 и их счётчики отбрасываются, главное `analyzing`, если нет 1–2; затем `awaitingReply`, затем `draft`. Локальная анкета без дела → `draft` с шагом;
   - `CaseOrder.compare` — SPEC §3: ранг; внутри 1, 2, 7 — `due_at` ↑ (у 2 без срока и с истёкшим — после, по `response_at` ↓); внутри 3–6, `analyzing`, 8 — `updated_at` ↓; при равенстве — `id`; черновики (и локальная анкета) в конце;
   - `CasesBuilder` сортирует, `NowPicker` берёт из отсортированного уровни 1–6 (П-1); `NowKind.intakeUnfinished` удаляется; `CaseHubBuilder` — пилюля через резолвер (П-2);
   - `CaseListItem` несёт `CaseState` и `isTransferred`;
   - `LoadCasesUseCase` читает `transferred()` и `AppClock.today()`;
   - unit-тесты резолвера на каждую строку SPEC §1 и edge cases анализа; сортировка на наборе `s2-sorted`; `NowPicker` — «Ещё N» без `analyzing`, `awaitingReply`, `draft`.

6. **`cases` — presentation и навигация:**
   - `CaseCardMapper`: пилюля (ОТКАЗ / ОПРЕДЕЛЕНИЕ / ОТПИСКА, `WaitBadge` у `awaitingReply`, остальные тона — SPEC §1), подпись с «{должник} ·» и без него при `null`, `isSubtitleError` и `hasErrorBorder` — только у `overdue`; полная (одно дело) — `StepProgress` и мета у `awaitingReply` (кроме «все в пути») и `appeal` с идущим сроком, подпись «{должник} · N подач»; счётчики; «ПОСЛЕДНЕЕ ИЗМЕНЁННОЕ»;
   - `NowTexts` — тексты SPEC §5: иконка у 1–3, «Документ добавлен в план.» только при `in_plan`, вторая фраза «нужны данные» при 0 готовых опускается; шит — короткая подпись по П-5;
   - ARB (`app_ru.arb`): новые ключи с ICU plural; тексты ⚖ (157 УК, истёкший срок) — отдельными ключами; удалить `casesNowIntake*`, `casesShort*`, неиспользуемые `casesPill*`;
   - нажатие: `analyzing` → S6 (`CasesRouter.openTurn`, реализация — как в `case_hub_router_impl`), `draft` с черновиком на устройстве → анкета, с другого устройства → S3, остальные → S3;
   - `CasesBloc`: убрать ветку `intakeUnfinished`; новая команда `CasesOpenTurnCommand`;
   - тесты: `cases_view_test` на каждое состояние карточки (компактная и полная), «Сейчас» каждого уровня и варианта, гостевая пометка, 360 × 640 с удвоенным названием; `cases_bloc_test` — нажатия по состояниям; `case_hub_view_test` — пилюля S3 по П-2.

7. **Mockoon** (`mockoon/alimentgo_mock.json`): `GET cases` с `digest` и новыми полями `next_action` у всех дел; набор из пяти дел, как `s2-sorted` (overdue + 1 ЖАЛОБА + 2 ЖДУТ ДАННЫХ, отказ, нужны данные + ПЛАН УСТАРЕЛ, ждём ответ, черновик); плюс отдельные дела: определение, отписка не в плане, 157 УК, истёкший срок, stop, к подаче, все в пути, идёт разбор с вышедшим сроком.

8. **Доки:**
   - `docs/design-documentation.md`, строка S2: состояния карточки, счётчики, сортировка, баннера нет, «Закончите анкету» убрана;
   - `docs/followups.md` — если что-то откладывается;
   - CLAUDE.md — строка AG-0030 в списке сделанного, D1–D69, `CaseStateResolver` в описании `modules/cases`.

Порядок коммитов: 1 → 2 → 3 → 4 → 5 + 6 → 7 → 8. После каждого — `analyze` и тесты затронутых пакетов.

## Затрагиваемые модули и файлы

- `docs/api/openapi.yaml`, `docs/decisions.md`, `docs/open-questions.md`, `docs/design-documentation.md`, `docs/design.md`, `CLAUDE.md`
- `modules/case_data`: `data/dto/case_summary_response.dart`, `next_action_response.dart`, новые `case_digest_response.dart`, `nearest_reply_response.dart`; `data/mapper/case_summary_mapper.dart`; `domain/entities/case_summary.dart`, `next_action.dart`, новые `case_digest.dart`, `exit_reason.dart`; `domain/services/local_intake_draft_service.dart`, `case_visit_service.dart`; `data/service/case_visit_service_impl.dart`; `case_data.dart`
- `modules/intake`: `data/service/intake_sync_service_impl.dart` (шаг, флаг гостя, `markTransferred`), состояние отправки черновика
- `modules/navigation`: `services/case_visit_observer.dart`, `router_impls/cases_router_impl.dart`
- `modules/ui_kit`: `cards/case_card.dart`, `cards/now_card.dart`, `theme/alg_icons.dart`, `gallery/sections/cases_section.dart`, `test/patterns/cases_*`
- `modules/cases`: `domain/case_state_resolver.dart`, `case_order.dart`, `entities/case_state.dart` (новые); `cases_builder.dart`, `now_picker.dart`, `case_hub_builder.dart`, `entities/case_list_item.dart`, `now_item.dart`, `usecases/load_cases_use_case.dart`; удалить `case_pill.dart`, `entities/case_pill_kind.dart`, `entities/now_kind.dart` (или свести к виду из `CaseStateKind`); `presentation/cases/*`, `presentation/widgets/case_pill_view.dart`, новый `case_card_mapper.dart`; `router/cases_router.dart`; `di/*`; тесты и `test/support/cases_fixture.dart`
- `packages/common_base/lib/localization/app_ru.arb`
- `mockoon/alimentgo_mock.json`

## Вне scope

- `Remote` и маскирование `debtor_short_name` на бэкенде — Q64.
- S3.D «Нужны данные» — «Дозаполнить» ведёт на S8 (AG-0029, Д-87).
- Управление делом — AG-0031. Правило старта — AG-0029.
- Счётчики и подпись на S3 (только пилюля, П-2).
- Тексты ⚖ и порядок уровней до ответа клиента (Q60 К-3…К-5) — делаем по SPEC, ключи отдельные.
- Кэш списка дел без сети — его нет (AG-0029).

## Риски и запасные варианты

- **П-1…П-5 не подтверждены.** Если пользователь выберет альтернативу: П-1 — вернуть `lastOpened` в компаратор «Сейчас» (одна функция, локальное изменение `NowPicker`); П-4 — сузить `clearTransferred` до `CaseHubRouteArgs`. Ни то, ни другое не задевает контракт.
- **Ветка поверх неслитого AG-0029.** Правки ревью AG-0029 приведут к конфликтам в `modules/cases` — rebase после каждого мержа, а не в конце.
- **ПДн в списке.** `debtor_short_name` попадает в Equatable-`toString` и в HTTP-логи; в prod их нет (D39), но новые `logger` в `cases` — запрещены для сводки. Проверить на ревью.
- **Сервер может прислать `next_action` от плана при идущем ходе** (до Q64): резолвер всё равно отбрасывает 3–6 при `active_turn_id` — защита на клиенте.
- **Порядок уровней поменяет клиент (Q60):** порядок — объявление `CaseStateKind`, компаратор и тесты следуют за ним.
- **Гостевой флаг в черновике:** старые черновики без флага пометку не получат — допустимо (пометка временная).
- **П-3 без текста:** подпись — черновик ⏳, отдельный ключ ARB, заменяется после ответа Д-102.

## Критерии готовности

- Пилюля карточки, «Сейчас», «Ещё N» и порядок списка берутся из `CaseStateResolver` + `CaseOrder`; `CasePill` и `intakeUnfinished` удалены.
- Все 10 кадров `card-*` и `s2-sorted` воспроизводятся на Mockoon: пятёрка дел в порядке макета, «Ещё 2 дела».
- Не больше двух счётчиков; у `stop`, `draft`, `analyzing` — ни одного; при идущем ходе нет 3–6 и их счётчиков.
- Прогресс — только у одного дела, у `awaitingReply` (не «все в пути») и `appeal` с идущим сроком.
- «Идёт разбор» → S6; черновик → анкета или S3; гостевая пометка пропадает после открытия дела.
- Баннера «план устарел» на S2 нет ни в коде, ни в доках.
- Контракт — отдельный коммит, D69 записан, `x-status: proposed`.
- Unit-тесты резолвера, сортировки, мапперов, сервиса отметок; widget-тесты каждого состояния карточки и «Сейчас»; goldens `CaseCard` / `NowCard`.
- `fvm dart run melos run analyze` чист, `fvm dart run melos run test` зелёный (кроме известных чужих goldens).
- На устройстве: 360 × 640, удвоенное название, тёмная тема без голденов — глазами.
