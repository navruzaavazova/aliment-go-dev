# План реализации — AG-0033

## Подход

**Объём этой задачи — контракт и API целиком, S10, S8 в архиве и пересмотр D58.** Лента по всем делам — только API и моки: кадров `hist-*` в `docs/AG-0033 Экраны.dc.html` нет (там S3.D и S10), Dart-код ленты (данные, кэш, экран, кнопка на S2) — отдельным заходом по кадрам. Контракт поднимается один раз, сразу с лентой.

**Единица ленты и S10 — разбор, а не отдельный ход.** Разбор — ход с `message` и следующие за ним ходы с `answers` (раунды S7): у `need_info` есть вопросы, но нет ответов, у хода с `answers` нет своего названия события, кадр S10 — «Ситуация изменилась · 3 уточнения». Разборы собирает бэкенд; строка ленты и событие `turn` на S10 — одна схема `TurnDigest`. `turn_id` в ней — последний ход разбора (по нему S6/S7), `status` и `failure.code` — его же.

**Уточнения — внутри события `turn`, а не расширением `getTurn`** (отступление от анализа): раскрытие на S10 без второго запроса, а уточнения разбора лежат в нескольких ходах — `getTurn` одного хода их не соберёт. `getTurn` не меняется.

**Живость `need_info` — флаг бэкенда `resumable`**, а не вывод клиента: текст ситуации стирается по TTL, клиент об этом не узнает.

**Номер текущей версии плана для S8 в архиве передаёт S10** — у него есть событие `plan_version` с `is_current` и его `turn_id`. Отдельного запроса за текущей версией нет.

**Код:**
- новый модуль `modules/history` (S10; лента позже ляжет туда же — строки, пилюли и группировка по дням общие);
- данные — в `case_data` (`CaseHistoryRepository`, `PlanRepository.getPlanVersion`);
- S8 в архиве — режим существующего `modules/plan` по версии, не новый экран: отдельный от `archivedAt` (завершённое дело), потому что другие баннер, документы и липкая;
- пересмотр D58 — удаление `previousText` по всей цепочке и `Facts.situation` из клиентской модели.

Часть про модель — на бэкенде (`PromptBuilder` и `TurnValidator` в приложении ещё нет): у нас — контракт и правила в `architecture.md`.

### Схемы (набросок для шага 2)

```yaml
TurnDigest:            # строка ленты и событие `turn` S10
  required: [turn_id, case_id, status, first, clarifications_count, resumable, created_at]
  turn_id: uuid        # последний ход разбора
  case_id: uuid
  status: [processing, need_info, ready, stop, failed, cancelled]
  failure: { code: [validation_failed, model_unavailable, timeout, internal_error] }
  gist: string|null    # ≤ 80, без имён; null — итога нет или суть не прошла проверку ПДн
  first: bool          # «Ситуация описана» / «Ситуация изменилась»: по ленте с курсором клиент не вычислит
  clarifications_count: int
  plan_version: int|null
  resumable: bool      # need_info можно продолжить на S7 (текст жив, ход последний)
  created_at: date-time

CaseEvent:
  required: [id, kind, at]
  kind: [case_created, turn, plan_version, submission, response]   # незнакомое — пропуск (D15)
  case_created: { intake_steps_done, intake_steps_total }
  turn: TurnDigest + clarifications: [{ question_id, answer: AnswerValue|null, assumed: bool }]
  plan_version: { version, turn_id, steps_count, documents_count, is_current }
  submission: { count, channel }
  response: { response: SubmissionResponse, template_id, appeal_due_at|null }
```

Эндпоинты (`proposed`):
- `GET /api/v1/turns?case_id=&cursor=&limit=` → `{ items: TurnDigest[], next_cursor }`; удалённых дел нет;
- `GET /api/v1/cases/{case_id}/events?cursor=` → `{ items: CaseEvent[], next_cursor }`, новые сверху;
- `GET /api/v1/cases/{case_id}/plans/{version}` → `Plan`; `404 plan_not_found`;
- `listTurns` (`draft`) — удалить.

## Шаги

1. **Доки до кода** — коммит `[AG-0033] доки: D72, вопросы, API истории`.
   - `docs/decisions.md`: D72 — пересмотр D58 (S5 всегда пустое, «Это не так» пишет свою строку); `gist`; текст ситуации у бэкенда только до итога или TTL; разбор как единица ленты и S10; уточнения в событии; `resumable`; скачивания в архиве нет. Заголовок «D1–D72».
   - `docs/open-questions.md`:
     - Q69, бэкенд: TTL текста, лимит таймаута хода, проверка `gist` на ПДн, журнал событий, сборка разборов, `first`, `resumable`, хранение редакций документов по версиям (SPEC §5.2);
     - вопросы дизайнеру (Д-125+, номера по реестру): убрать «Вы написали» с кадра и из SPEC §2; `gist` в кавычках читается как слова человека; что показывать у ответа `fields` без значения; тексты S10 «Нет связи» и ошибки сервера; кадры `hist-*` ленты;
     - клиент: сверить «не храним текст» и `gist` с политикой ПДн (152-ФЗ); в Q22 — пометка, что `situation.text` закрыт этим решением, ответы `text` остаются.
   - `docs/followups.md`: лента (данные, кэш в `SecureStorage` и его `LocalDataReset`, экран, кнопка на S2); события `intake_edit` / `fact_edit`; скачивание из архива; фильтр событий S10.

2. **Контракт 0.2** — отдельный коммит `[AG-0033] contract: v0.2 gist, timeout, без situation.text, история` (D28).
   - `docs/api/openapi.yaml`:
     - `gist: string|null` в `NeedInfoResult`, `ReadyResult`, `StopResult`;
     - `timeout` в `TurnFailure.code`;
     - `situation.text` убран из `Facts` (`clarifications` остаётся);
     - `Turn.input.message` → `string|null`, `null` — текст стёрт после итога или TTL; описание `createTurn` («заменяет `facts.situation.text`») поправить;
     - `TurnDigest`, `CaseEvent`, страницы с курсором, три эндпоинта выше в `proposed`; `listTurns` и `TurnList` удалить; правка описания `getCase` про `situation.text`.
   - `lib/config/contract_config.dart`: `appContractVersion = '0.2'`.

3. **Mockoon** (`mockoon/alimentgo_mock.json`).
   - `GET /cases/:case_id/events`: черновик (только `case_created`), полное дело со всеми пятью видами и раскрываемыми ходами (с допущением, с ответом `fields` = `null`), вторая страница по курсору, незнакомый `kind`.
   - `GET /cases/:case_id/plans/:version`: `200` версии 1, `404 plan_not_found`.
   - `GET /turns`: минимально — по строке на исход, включая `timeout` и `gist: null`.
   - Существующие ходы `ready` / `stop`: `input.message: null`, `gist`. `mock-failed` — с живым текстом и вариант со стёртым.

4. **Убрать текст ситуации** (`alimony_core`, `plan`, `cases`, `situation`, `navigation`).
   - `alimony_core`: удалить `models/situation.dart` и `Facts.situation` — кроме `text`, клиент там ничего не читал; регенерация.
   - `situation`: `SituationArgs` без `previousText`; `SituationBloc` — поле = черновик или пусто, плюс строка `disputedAssumption`.
   - `plan`: `PlanRouter.editSituation` без `previousText`; убрать `PlanScreenData.situationText`, `PlanStopped.situationText`, их заполнение в `PlanGrouping` и `LoadPlanUseCase`, поле в `PlanEditSituationCommand`.
   - `cases`: `CaseHubRouter`, `CaseHubOpenSituationCommand`, `case_hub_bloc` без `previousText`.
   - `navigation`: `plan_router_impl`, `case_hub_router_impl`.
   - `case_data`: `TurnFailureCode.timeout` (S6 — тот же текст, ⏳ Q34).
   - Тесты и фикстуры с `situation` — поправить.

5. **«Повторить» со стёртым текстом** (`case_data`, `turn`, `navigation`).
   - `TurnInput`: вариант `ErasedMessageTurnInput`; `turn_input_mapper` — `message: null` → он.
   - `TurnBloc`: при нём «Повторить» ведёт на S5 с пустым полем — новый `TurnRouter.editSituation(caseTitle)`; реализация в навигации.
   - `RestartTurnUseCase` его не отправляет (как `UnsupportedTurnInput`).

6. **Данные S10 и архива** (`case_data`).
   - `CaseHistoryRepository.getEvents({caseId, cursor})` → `CaseEventPage`; доменные сущности `CaseEvent` (sealed по видам), `TurnDigest`, `Clarification`; DTO на `json_serializable`, маппер, незнакомый `kind` — пропуск, незнакомый `status` — `unknown`.
   - `PlanRepository.getPlanVersion({caseId, version})`; `404` → `PlanNotFoundFailure` / `CaseNotFoundFailure`.
   - URL-константы, регистрация в `CaseDiModule`, экспорт.

7. **Кит** (`modules/ui_kit`).
   - `HistoryEventRow`: слева точка (disabled/primary) или иконка с тоном, заголовок, подпись, справа шеврон, `StatusPill` или раскрытие `expand_more`/`expand_less`; тач-зона ≥ 48, перенос длинных названий.
   - `ClarificationList`: «Уточнения · N», «вопрос → ответ», строка допущения.
   - День — существующий `SectionCaps`, ТЕКУЩАЯ — `StatusPill`.
   - Галерея и golden-снимки.

8. **`modules/history` — S10.**
   - Домен: `HistoryTimeline` — группировка по локальной дате, внутри дня новые сверху, заголовки и подписи событий по SPEC §2 (`turn` — `gist`, без него «Ситуация описана / изменилась» по `first`); `LoadCaseHistoryUseCase` с курсором.
   - Тексты вопросов и вариантов уточнений — из банка вопросов `reference`.
   - BLoC: загрузка, догрузка по курсору, раскрытие хода на месте, офлайн и ошибка сервера с «Повторить», подпись черновика (SPEC §4). Только чтение.
   - Шапка «История» · название дела — аргумент роута с S3.
   - `CaseHistoryRouter`: `openPlanVersion` (S8-архив), `openCurrentPlan` (S8 по `turn_id`), `openSubmissions` — тот же путь, что с S3. `case_created`, ход — без перехода.
   - DI-модуль экрана, ARB.

9. **S8 в архиве** (`plan`).
   - `PlanTarget` → sealed: `PlanTarget.turn(caseId, turnId)` | `PlanTarget.version(caseId, version, currentVersion, currentTurnId)`.
   - `LoadPlanUseCase` по версии: `getPlanVersion` + `getCase`, затем `PlanGrouping` с `archive`.
   - `PlanScreenData.archive` (дата версии, M, `turn_id` текущей); документы — `PlanDocumentStatus.archived`: нейтральная иконка `description`, без нажатия и скачивания; `submissionsEntry` нет.
   - Вью: шапка «План · версия N» · «{дата} · архив»; `InfoBanner info history` из SPEC §4 · «Открыть»; без «Ситуация изменилась», «Скачать все», «Это не так», отметки подачи и «Мои подачи»; липкая «К текущему плану» `secondary md50`. «Открыть» и «К текущему плану» заменяют роут на текущую S8.

10. **Навигация и S3.**
    - Роуты S10 и S8-архива в `app_router`, врапперы, `case_history_router_impl`, регенерация.
    - S3 (`cases`): «Вся история» → S10 — у активного дела `LinkRow` по макету «02 Дела», у завершённого — четвёртой строкой (снимаем Д-110 «до S10»). `CaseHubRouter.openHistory`.

11. **Сверка доков по факту** — коммит `[AG-0033] задокументировано`.
    - CLAUDE.md: запрет 3 — плюс `gist`; строка AG-0033; `history/` в структуре.
    - `docs/architecture.md` §7.5–7.8: `gist` (≤ 80, без имён, все ветки), правило валидатора, блок [ФОРМАТ], текст ситуации только в `TurnRequest`.
    - `docs/design-documentation.md`: S3, S5, S6, S8-архив, S10.

## Затрагиваемые модули и файлы

- `docs/decisions.md`, `docs/open-questions.md`, `docs/followups.md`, `docs/api/openapi.yaml`, `docs/architecture.md`, `docs/design-documentation.md`, `CLAUDE.md`
- `lib/config/contract_config.dart`, `mockoon/alimentgo_mock.json`
- `modules/alimony_core` — `models/situation.dart`, `models/facts.dart`
- `modules/case_data` — `TurnInput`, `TurnFailureCode`, мапперы ходов, `CaseHistoryRepository`, `PlanRepository`, DTO, URL, DI
- `modules/situation` — `SituationArgs`, `SituationBloc`
- `modules/turn` — `TurnBloc`, `TurnRouter`, `RestartTurnUseCase`
- `modules/plan` — `PlanTarget`, `LoadPlanUseCase`, `PlanGrouping`, `PlanScreenData`, `PlanOutcome`, `PlanBloc`, `plan_view`, `PlanRouter`
- `modules/cases` — S3 (`case_hub_view`, `case_hub_bloc`, команды, `CaseHubRouter`)
- `modules/history` — новый: S10
- `modules/ui_kit` — `HistoryEventRow`, `ClarificationList`, галерея
- `modules/navigation` — роуты, врапперы, роутер-импл
- `packages/common_base` — ARB

## Вне scope

- Лента по всем делам: Dart-код, кэш, кнопка «История» на S2 — по кадрам `hist-*` (API и моки — в задаче).
- S3.D «Все документы» (Д-87).
- События `intake_edit` / `fact_edit`, фильтр событий S10.
- Скачивание документов в архивной версии.
- Кэш S10 для офлайна.
- Проверка `gist` на ПДн, промпт и валидатор `gist` — бэкенд.

## Риски и запасные варианты

- **Бэкенд не примет сборку разборов.** Запасной — строка на ход, клиент склеивает цепочку по `index` внутри дела (S10 — реально, лента с курсором — нет).
- **Без `resumable`** — ответы S7 к стёртому ходу получают `409`, клиент ведёт на S10.
- **Удаление `Facts.situation` тянет фикстуры и тесты** — объём оценить в начале шага 4.
- **`gist` держится на промпте** — вся защита от имён в проверке бэкенда (Q22).
- **Тексты S10 офлайн и ошибки не заданы** — до ответа дизайнера черновик с пометкой ⏳ в описании ARB-ключа.

## Критерии готовности

- `fvm dart run melos run analyze` и `fvm dart run melos run test` зелёные.
- Unit: `HistoryTimeline` (дни, порядок, незнакомый `kind`, `gist: null`), маппер событий, `turn_input_mapper` со стёртым текстом, `LoadPlanUseCase` по версии.
- Блок-тесты: S10 (загрузка, догрузка, раскрытие, ошибка), `SituationBloc` без `previousText`, `TurnBloc` «Повторить» со стёртым текстом.
- Golden: `HistoryEventRow`, `ClarificationList`, S10 (лента, раскрытый ход, черновик, ошибка), S8-архив.
- На моках: S3 → «Вся история» → «План · версия 1» → S8-архив → «К текущему плану»; S5 из S3 и S8 — с пустым полем; «Повторить» со стёртым текстом → S5.
- Контракт 0.2 — отдельным коммитом, D72 записан.
