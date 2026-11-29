# План реализации — AG-0048

## Подход
- **Маршрут «Не возбуждено» по ответу о листе.** `IntakeRoute.of(status, writSent:)`: «Да» — `[status, enforcement]`, «Нет» и без ответа — `[status, parties, writ, enforcement]`; «Возбуждено» (7) и «Окончено» (5) без изменений. Вопрос о листе переезжает на шаг 1 раскрытием (SPEC §2, вариант А). «N из M», `LocalIntakeDraft.stepCount` и «анкета N из M» на S2 пересчитываются от маршрута сами.
- **Анкета готового дела — тот же `IntakeFlowScreen` с целью `IntakeTarget.newCase | editCase(caseId, caseTitle)`.** Шаги, блоки, формы общие; DI-модуль по цели регистрирует разные реализации:

  | | новое дело (как сейчас) | правка дела |
  |---|---|---|
  | `IntakeDraftRepository` | `SecureStorage`, один на устройство (D68) | в памяти скоупа, заполнен из `getCase` (`Facts` + `RawFacts`) |
  | `IntakeSyncService` | снимок на каждом шаге (D45) | no-op |
  | конец маршрута | S5 `pending` | `SubmitCaseEditUseCase` → `patchFacts` → S5 `existing` |

  Черновик правки в памяти: стирать при выходе и удалении дела нечего, ПДн не ложатся на диск, «вышел — на сервере ничего не поменялось» выполняется само. Цена — убитое приложение посреди правки теряет 2–4 заполненных заранее шага; приемлемо.
- **Патч правки ≠ снимок новой анкеты.** `snapshot` в короткой ветке шлёт `debtor_profile`/`liability` = `null` и `submissions: []` — для готового дела это стёрло бы подачи и ответы блоков (`q16_1` → `liability`). Отдельный режим маппера `caseEdit` без зачистки шагов вне маршрута.
- **Долг в «Не возбуждено» не отправляется** (ключа `debt` нет): сервер его не трогает, черновик хранит. Так же для смены «Окончено» → «Не возбуждено»: стираются только поля окончания (`closed_at`, `closed_reason`, `writ_lost`, `closing_order_on_hand`). Согласовано на планировании, внесено в SPEC §6 v2 (20.11).
- **Кнопка смены статуса на S8 — поле шага `switch_status: not_opened`** (id, как `go_to_block`): модель выбирает, приложение рисует действие и диалог. Отвергнуто: клиентское правило «`closed` + `writ_lost: bailiffs` + шаг без документа» — юридическая логика в приложении.
- **Промежуточное состояние** (патч ушёл, с S5 вернулись «назад») принимаем: дело «Не возбуждено», на S8 плашка «план устарел» → S5 (D73).
- Отвергнуто: отдельный модуль правки (дублирует шаги); общий черновик устройства для правки (ломает «Новое дело» и S2, D68); черновик правки в `SecureStorage` (сброс при выходе и удалении ради 2–4 шагов).

## Шаги
1. **Контракт — отдельный коммит `[AG-0048] contract: …`** (`docs/api/openapi.yaml` на месте, D44, без `contract_version`):
   - `liability.administrative.works_served`: `enum ['yes', 'no', unknown, null]`; описание поля и `q17_2` в `blocks.admin_control`;
   - `debtor_profile.known_info`: `type: [string, 'null']`, `maxLength: 500`, `x-pii: true`; заполняется только при `enforcement.status: not_opened` и `writ_sent: false`, иначе `null`; в модель не уходит (Q22);
   - описание `enforcement`: маршрут `not_opened` по `writ_sent`; при `true` стороны и ИД анкета не спрашивает; в `not_opened` долг не спрашивается и анкетой не пишется;
   - `PlanStep.switch_status`: `oneOf [enum [not_opened], null]` — только при `facts.enforcement.status: closed`, иначе отбрасывает валидатор; незнакомое клиенту — шаг без кнопки;
   - `docs/architecture.md`: §7.2 (`known_info`), §7.7 (правило `switch_status`), §7.8 ([ФОРМАТ]);
   - `docs/decisions.md` — **D84**: пересмотр D73 (место вопроса о листе, маршрут «Не возбуждено», обязательность долга), анкета готового дела одним патчем, `switch_status`, `works_served` без `partial`/`not_assigned`, `known_info`.
2. **Ядро `modules/alimony_core`:**
   - `models/enums/works_served.dart` — без `partial`, `notAssigned`; регенерация `.g.dart`;
   - `models/debtor_profile.dart` — `knownInfo` (обновить doc-комментарий «ПДн в ветке нет»);
   - `models/plan/plan_step.dart` — `switchStatus: EnforcementStatus?` (`unknownEnumValue: EnforcementStatus.unknown` → кнопки нет);
   - тесты: `enums_test`, `facts_test` (`known_info` туда и обратно), разбор шага с `switch_status` и без.
3. **Домен `modules/intake`:**
   - `IntakeRoute.of(status, {writSent})` — ветки по SPEC §1; `IntakeDraft.route` передаёт `enforcement.writSent`;
   - `EnforcementDraft.knownInfo`; `withStatus`/`withWritSent` стирают скрытое (D47): «Да» — регион, ОСП, начальник, `knownInfo`; «Нет» — способ и дата; не `not_opened` — `writSent`, `knownInfo`;
   - `IntakeDraft.withWritSentChanged(bool)` — как `withStatusChanged`: сужает `completedSteps` по новому маршруту, «Нет» → «Да» стирает в черновике стороны и ИД (SPEC §2); на сервере их не трогает — шагов нет в маршруте;
   - `resumeStep`: обязательность по маршруту — долг только «Возбуждено»/«Окончено», регион везде, кроме «Не возбуждено» + «Да»; в «Не возбуждено» без ответа о листе — шаг 1;
   - `DebtorDraft.worksServed` — свой `fromJson`: незнакомое (`partial`, `not_assigned`) → `null`, `unknown` → `unknown`;
   - `domain/entities/intake_target.dart` — sealed `IntakeTarget`;
   - `LoadCaseEditDraftUseCase` (`getCase` → черновик, `withStatusChanged(notOpened)`, шаг `status`, `completedSteps: {}`) и `SubmitCaseEditUseCase` (`patchFacts` режимом `caseEdit`).
4. **Данные `modules/intake`:**
   - `FactsPatchMapper`: в `not_opened` у шага S4.4 нет ключа `debt`; `known_info` — в `debtor_profile` с глубоким слиянием (иначе `_debtor(...)` короткой ветки перетрёт его); режим `caseEdit(draft)` — снимок шагов маршрута без `_debtor(empty)` и `submissions: []`;
   - `data/mapper/case_facts_draft_mapper.dart`: `Facts` + `RawFacts` → `IntakeDraft` (стороны, ИД, `enforcement`); `FieldValue` — `FactPresent(null)` → «не знаю», `FactAbsent` → пусто;
   - `InMemoryIntakeDraftRepository`, `NoopIntakeSyncService` (для правки);
   - сверить, что `patchFacts` отдаёт `409 case_archived` → `CaseArchivedFailure`, `409 turn_in_progress` → `TurnInProgressFailure` (`case_conflict_mapper`); нет — поправить в `case_data`.
5. **DI:** `IntakeDiModule(target)` — для `editCase` репозиторий черновика и отправка — свои в скоупе, корневой `IntakeSyncServiceImpl` правка не трогает; `IntakeFlowScreen(target)`.
6. **Экраны `modules/intake`:**
   - шаг 1 (`status/`): `FollowUpBlock` «Вы уже направляли исполнительный лист в ОСП?» с чипами клиента (строки `intakeWritSent*`); ошибка «Выберите, направляли ли лист» и прокрутка; `IntakeStepBody.isCentered` только без раскрытия; смена ответа после заполненных шагов — `ConfirmDialog` «Сменить ответ?» (новая команда, `IntakeFlowRouter.confirmWritAnswerChange`), без заполненных — без диалога;
   - S4.4 при «не возбуждено» (`enforcement/`): «Да» — способ и дата (`writ_delivery_section`), обе обязательны, «Выберите способ», пустая дата — `intakeErrorSubmittedAtMissing`; «Нет» — `InfoBanner` «Найти ОСП» (`IntakeLinks.openOspSearch`), секция ОСП без изменений, «О ДОЛЖНИКЕ» и многострочный `AppTextField` (подсказка, «Необязательно», счётчик «N / 500», ввод стоп на 500, пустое — `null`); вопрос о листе и долг из S4.4 убрать;
   - S4.6 (`debtor/`): 6.2 — «Отработал / Не отработал / Не знаю» (К-36 б);
   - `IntakeFlowBloc`: в правке вход — загрузка дела (состояния загрузки и ошибки с «Повторить»); последний шаг — патч с `isSaving`, успех → S5, ошибка — по правилам форм D70 (сеть, 5xx, `409 case_archived`, `409 turn_in_progress`), черновик остаётся; повторы отправки D45 в правке не зовутся.
7. **S8 `modules/plan`:**
   - `PlanStepItem.statusSwitch` в `plan_grouping.dart` — `null` в архиве, в прежней версии и в «только чтении» (D70, D72);
   - событие нажатия → команда → `PlanRouter.confirmStatusChange` → `PlanRouter.openCaseIntake(caseTitle:)`; после возврата — тихая перезагрузка плана (патч мог уйти);
   - слот действия один: смена статуса старше «Пришёл ответ» (у шага без документа «Пришёл ответ» и так нет).
8. **Кит `modules/ui_kit`:** `StepCard.actionIcon` → `TextLink.icon` (`AlgIcons.swapHoriz`, добавить, если нет); галерея; golden. Новых компонентов нет (`01b-design.md`), но слот `action` у `StepCard` сейчас рисует `TextLink` без иконки — иконку `swap_horiz` (SPEC §6) без параметра не передать.
9. **Навигация `modules/navigation`:** `IntakeFlowRoute(target)` (по умолчанию `newCase` — существующие входы не меняются); `IntakeFlowRouterImpl.openSituation` по цели: `pending` / `existing(caseId, title, hints: none)`; `confirmWritAnswerChange`; `PlanRouterImpl.confirmStatusChange` через `IntakeDialogs.confirmStatusChange`, `openCaseIntake` — push анкеты правки поверх S8.
10. **`modules/cases`:** подписи `works_served` в фактах S3 (`hub_texts.dart`); doc `LocalIntakeDraft.stepCount` (2 / 4 / 5 / 7).
11. **ARB (`packages/common_base/lib/localization/app_ru.arb`):** строки SPEC §8, «Изменить статус на «Не возбуждено»» (клиента), подписи 6.2 по К-36 б; подписи `partial`/`not_assigned` убрать.
12. **Mockoon (`mockoon/alimentgo_mock.json`):**
    - `closed_plan` — заголовок ожидания «Подождите до {дата}»;
    - `closed_lost` — шаг 3 без `req_open_enforcement` (и из `plan.documents`), `switch_status: not_opened`;
    - новый сценарий `closed_unknown` («Окончено» + «Не знаю», SPEC §6 v2, три шага): заявление о возобновлении с условием «Если дела нет в базе ФССП» и `links: [fssp_ip_database]` → ожидание без даты → «Если отказали или не ответили» — жалоба начальнику ОСП;
    - `PATCH /cases/{id}/facts` возвращает `known_info`.
13. **Документы:** `docs/design-documentation.md` (маршруты S4, шаг 1, S4.4 «Да»/«Нет», действие на S8); `docs/open-questions.md` — наш текст SPEC §8 и условие «Если дела нет в базе ФССП» на согласование, место `known_info` в шаблонах (плейсхолдера в `documents-spec.md` нет) — клиенту; `docs/followups.md` — правило К-35 б в `rules/`, тест `Pseudonymizer` на `known_info`, `confirmed` у `patchCaseFacts` и схем после бэкенда; строка AG-0048 в `CLAUDE.md`.

**Порядок коммитов:** `contract:` → ядро → `intake` (домен, данные, DI, экраны) → кит → `plan` + навигация + `cases` → моки → docs.

## Затрагиваемые модули и файлы
- `docs/api/openapi.yaml`, `docs/architecture.md`, `docs/decisions.md`, `docs/design-documentation.md`, `docs/open-questions.md`, `docs/followups.md`, `CLAUDE.md`
- `modules/alimony_core`: `works_served.dart`, `debtor_profile.dart`, `plan/plan_step.dart` (+ `.g.dart`, тесты)
- `modules/intake`: `intake_route.dart`, `intake_draft.dart`, `enforcement_draft.dart`, `debtor_draft.dart`, новый `intake_target.dart`, use cases правки, `facts_patch_mapper.dart`, новый `case_facts_draft_mapper.dart`, `InMemoryIntakeDraftRepository`, `NoopIntakeSyncService`, `intake_di_module.dart`, `status/`, `enforcement/` (`writ_delivery_section`, `osp_section`, `enforcement_form`), `debtor/`, `flow/`, `intake_flow_router.dart`
- `modules/case_data`: `case_conflict_mapper.dart` / `case_repository_impl.dart` — только если `patchFacts` не мапит `409`
- `modules/plan`: `plan_grouping.dart`, `plan_screen_data.dart`, `plan_bloc`/события/команды, `plan_view.dart`, `plan_router.dart`
- `modules/ui_kit`: `cards/step_card.dart`, иконки, галерея
- `modules/navigation`: `intake_flow_screen_wrapper.dart`, `intake_flow_router_impl.dart`, `plan_router_impl.dart`, `app_router.dart`
- `modules/cases`: `hub_texts.dart`; `modules/case_data`: doc `local_intake_draft_service.dart`
- `packages/common_base/lib/localization/app_ru.arb`
- `mockoon/alimentgo_mock.json`

## Вне scope
- ⏳ Q76 (1): «Окончено» с долгом < 10 000 ₽ и «лист потерял(а) я».
- Правило К-35 б в `rules/` — отдельная задача (`followups`).
- Плейсхолдер `known_info` в шаблонах документов — вопрос клиенту.
- `Pseudonymizer` и его тест на `known_info` — его ещё нет в коде.
- Правка анкеты с S3 (`IntakeMode.editBlock`) и смена статуса в других направлениях.
- Шаг «Проверьте дело в базе ФССП» — не вводим, решение анализа; в SPEC v2 снят.

## Риски и запасные варианты
- **Промежуточное состояние после патча** (ушли «назад» с S5) — дело «Не возбуждено», старый план устарел; S8 ведёт на S5 плашкой D73. Принято на планировании.
- **Заполнение из фактов.** Поля, которых нет в черновике, merge-patch вложенных объектов сохраняет; риск — `FieldValue` без `rawFacts` («не знаю» станет пустым) — тест маппера на оба случая.
- **Глубокое слияние `debtor_profile` в маппере.** Без теста `known_info` молча пропадёт в короткой ветке — обязательный тест.
- **Корневой `IntakeSyncServiceImpl` в скоупе правки.** Если DI правки его подхватит, правка уйдёт в черновик нового дела — тест скоупа: в `editCase` разрешается `NoopIntakeSyncService`.
- **Старые черновики нового дела** («не возбуждено» с долгом, `writSent` на S4.4, `partial` в 6.2) — `resumeStep` и разбор `DebtorDraft` закрывают; тесты на каждый вид.
- **`switch_status` модель пока не ставит** (правил нет) — кнопка живёт только на моках до задачи по `rules/`.

## Критерии готовности
- `fvm dart run melos run analyze` и `fvm dart run melos run test` зелёные.
- Unit: `IntakeRoute` (все ветки, «N из M»), `resumeStep`, `withWritSentChanged`, `withStatus`/`withWritSent` по скрытому, разбор `partial`/`not_assigned` → `null`, `FactsPatchMapper` (`not_opened` без `debt`, `known_info` в `debtor_profile`, режим `caseEdit` без зачистки), `CaseFactsDraftMapper`, use cases правки, ядро (`WorksServed`, `known_info`, `switch_status`).
- Блоки: `StatusBloc` (раскрытие, ошибка, диалог смены ответа), `EnforcementBloc` («Да»/«Нет»), `DebtorBloc` (6.2), `IntakeFlowBloc` в правке (загрузка, ошибка, патч, ошибки патча), `PlanBloc` (смена статуса, нет кнопки в архиве).
- Golden (светлая тема, D48): шаг 1 с раскрытием и ошибкой, S4.4 «Да» и «Нет» (длинные значения, 412 / 500), S4.6 6.2, `StepCard` с иконкой действия.
- На устройстве против Mockoon: новое дело «Не возбуждено» «Да» и «Нет» до плана; `closed_lost` → «Изменить статус…» → «Сменить» → анкета на шаге 1 со сторонами и ИД → S5 → новый план, прежний в S10; «Отмена» и выход из правки ничего не меняют; ошибка патча оставляет черновик; `closed_plan` — «Подождите до {дата}», условные шаги доступны; `closed_unknown`; «анкета N из M» на S2 по веткам.
- Обновлены D84, `design-documentation.md`, `open-questions.md`, `followups.md`, `CLAUDE.md`; контракт — отдельным коммитом.
