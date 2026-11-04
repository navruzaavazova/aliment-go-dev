# План реализации — AG-0036

Раздел AG-a плана `../AG-0035/02-plan.md`. Подход и сквозные правила — там же; ниже — то, что нужно этой задаче.

## Подход
**Контракт первым.** Всё, что меняется в API, — одной задачей и одним решением D74; контракт правится на месте без `contract_version` (D44, прецедент D73), отдельным коммитом `[AG-0036] contract: …`. Аналитик переводит эндпоинты в `proposed`.

**Принятые развилки (AG-0035):**
1. Запуск блока — клиент знает вопросы блока: `Question.block` + `show_if`; клиент отбрасывает отвеченные в `facts` и шлёт ход `{block_id, answers: 0..6}`; при `answers: []` модель может вернуть `need_info` с `block_id`.
2. Справочник блоков — в `QuestionBank.blocks[]` (одна версия и кэш с банком, без нового эндпоинта). Состояние — `Plan.blocks[] {block_id, state, reason_code}`.
3. Чек-листы и сайты — по id, как `template_id`: сайты — enum `StepLink` в ядре (адреса — в AG-0038, `PlanLinks`), чек-листы — тексты клиента в `QuestionBank.blocks[].checklists`.
4. «Действий не требуется» — `ReadyResult` с `algorithm: no_action` и пустыми `steps`.
5. Правила ИИ — в `rules/v1/special_blocks.md`, только формат.

**Сквозные правила:** свободного текста модели не прибавляется, кроме `title`/`body` вариантов «или» — та же категория, что `steps[].title`/`body`. Вид срока выводится из вида шага (`wait` — «ОТВЕТ ДО», иначе — «ПОДАТЬ ДО»), нового поля нет.

## Шаги
1. `QuestionBank.blocks[] {id, title, hint, order, closed_reasons[{code, text}], checklists[{id, items[]}]}` — тексты клиента дословно; пояснения строк — «наш текст» (Q72).
2. `Question.show_if {question_id, value}` — условность внутри блока; `QuestionFollowUp.type` + `date`, `text`, `month_period`.
3. Ответы: `FollowUpAnswer` с формами `date` и `text`; новая `MonthPeriod` — ключи не `from`/`to`, иначе `oneOf` совпадёт с `Period` (урок D66).
4. Ход: третий вариант `TurnRequest` — `{block_id, answers: 0..6}`; `NeedInfoResult.block_id?` — шапка блока на S7.
5. План: `Plan.blocks[] {block_id, state: in_plan | closed, reason_code?}`; `PlanStep` + `block_id?`, `warnings[]` (`PlanWarning`, коды `lawyer_required`, `state_fee`), `checklist_id?`, `links[]` (`StepLink`), `go_to_block?`, `alternatives[]` (≤ 2, `{title, body, documents}`); `algorithm: no_action` ⇔ `steps: []`.
6. `facts` — ветки под ответы блоков, у каждого поля `x-pii`; «Другое (текст)» — `x-pii: true` (⏳ Q22).
7. `modules/alimony_core`: модели и enum с `unknown`, `StepLink` (только id), `json_serializable`; unit-тесты разбора, включая незнакомые значения. Расширить `PlanStep`, `Plan`, `PlanAlgorithm`, `PlanWarning` в `lib/models/plan/`, `lib/models/enums/`.
8. Материалы клиента: `question_bank/v2.json` (текущий банк + вопросы блоков дословно из docx), Mockoon отдаёт этот файл, `mockoon/Dockerfile` его копирует; `rules/v1/special_blocks.md` + `rules/README.md` с источниками. Ссылки «Блок 4», «Блок 7» → `block_id`.
9. Mockoon (`mockoon/alimentgo_mock.json`): ответы хода блока по `block_id` — Э1, Э2, Э3, `no_action`; `Plan.blocks` во всех трёх состояниях.
10. Документы: D74 в `docs/decisions.md`; `docs/architecture.md` §7 (facts), §7.7 (проверки валидатора: `block_id`, `checklist_id`, `reason_code`, `go_to_block` — из банка; `links` — из enum; ≤ 6 ответов хода блока; `no_action` ⇔ пустые `steps`), §7.8 ([ФОРМАТ]); `docs/api/openapi.yaml` → `proposed`; строка в `CLAUDE.md`.

## Затрагиваемые модули и файлы
- `docs/api/openapi.yaml`, `docs/decisions.md` (D74), `docs/architecture.md` §7, §7.7, §7.8, `docs/open-questions.md`, `CLAUDE.md`
- новые: `rules/v1/special_blocks.md`, `rules/README.md`, `question_bank/v2.json`
- `mockoon/alimentgo_mock.json`, `mockoon/Dockerfile`
- `modules/alimony_core` — модели плана, банка, ответов, enum

## Вне scope
- Экраны и кит — AG-0037…AG-0039.
- Шаблоны документов блоков, живая модель, `PromptBuilder`, код `TurnValidator`, харнесс, бэкенд — правила валидатора и [ФОРМАТ] только описываются.

## Риски
- **Лимит хода:** ход блока — до 6 ответов, модель — по-прежнему ≤ 3 раундов. Не хватит — отдельный счётчик раундов для `need_info` блока; решение бэкенда, в Q69.
- **Бэкенд не подтвердит схему** — правки одним коммитом `contract:`; AG-0037…AG-0039 опираются только на модели ядра.
- **Ссылки блоков номерами** — в `rules/` через `block_id`, не сходится — ⏳ в `open-questions.md`.
- **Q72 (5), (6)** — `Deadline.kind` уже бывает рабочими днями и сутками, без даты срок относительный: код от ответа не зависит.

## Критерии готовности
- `fvm dart run melos run analyze` и `fvm dart run melos run test` зелёные.
- Unit: модели и разбор, включая `unknown` у каждого нового enum; `MonthPeriod` не разбирается как `Period`; старый план без `blocks` и `block_id` разбирается.
- Mockoon отдаёт `question_bank/v2.json` и ответы хода блока Э1–Э3, `no_action`.
- Обновлены D74, `architecture.md` §7, §7.7, §7.8, `openapi.yaml` (`proposed`), строка в `CLAUDE.md`.
