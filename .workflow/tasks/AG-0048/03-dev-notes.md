# Заметки разработки — AG-0048

Ветка `feature/AG-0048` от `feature/AG-0047` (3a2a1ac), не запушена. Коммиты:

| Коммит | Что |
|---|---|
| `b6a83cc` | `contract:` — `works_served` без `partial`/`not_assigned`, `debtor_profile.known_info`, маршрут `not_opened` по `writ_sent`, `PlanStep.switch_status`; architecture §7.2, §7.3, §7.7, §7.8; **D84**; **Q83** |
| `44811a0` | `alimony_core` — `WorksServed`, `DebtorProfile.knownInfo`, `PlanStep.switchStatus` + тесты |
| `3151aeb` | `intake` — шаг 1 с вопросом о листе, маршруты, «Подача листа» «Да»/«Нет», `known_info`, 6.2, анкета готового дела, ARB |
| `8e784df` | `ui_kit` — `StepCard.actionIcon`, `AlgIcons.swapHoriz`, галерея, снимок |
| `9575af4` | `plan`, `navigation` — «Изменить статус на «Не возбуждено»» на S8, `IntakeFlowRoute(target)`, doc `LocalIntakeDraft.stepCount` |
| `e599e18` | `mockoon` — `closed_plan`, `closed_lost`, новый `closed_unknown`; `install.md` |
| `0e2ed1d` | `docs` — `docs/design/intake/` (пакет побайтно), design-documentation, followups §34, CLAUDE.md |
| `a4e285d` | `intake` — `CaseFactsDraftMapper` без цепочек `?.` (метрика сложности) |
| `fa4c075` | `ui_kit` — снимки секции паттернов с новым образцом (поверхность выше) |

## Что сделано
- **Шаг 1 (план, шаг 1, 3, 6).** `IntakeRoute.of(status, writSent:)`: «Возбуждено» — 7, «Окончено» — 5, «Не возбуждено» + «Да» — 2 (`notOpenedSent`), «Нет» и без ответа — 4 (`notOpened`: статус, стороны, ИД, «Подача листа»). `IntakeRoute.short` переименован в `closed`. Вопрос о листе — `FollowUpBlock` под чипами при «Не возбуждено», тело не центрируется; ошибка «Выберите, направляли ли лист» с прокруткой; «Сменить ответ?» (`IntakeDialogs.confirmWritAnswerChange`, `IntakeFlowRouter.confirmWritAnswerChange`) при пройденных шагах после 1-го. Шапка «шаг 1 из M» меняется сразу при выборе: `IntakeStepChrome.route` (шаг статуса сообщает маршрут формы).
- **Домен (шаг 3).** `EnforcementDraft.knownInfo`; `withWritSent`: «Да» стирает регион, ОСП, начальника, `knownInfo`; не «Да» — способ и дату. `withStatus` больше не стирает начальника при «не возбуждено» (он в секции ОСП ветки «Нет»), `knownInfo` — только при «не возбуждено». `IntakeDraft.withWritSentChanged` (шаги вне маршрута уходят из пройденных, стороны и ИД стираются; дети — нет), `resumeStep` (без ответа о листе — шаг 1; долг — только «Возбуждено»/«Окончено»; регион — кроме «Да»). `SaveIntakeStatusParams.writSent`, use case сужает набор при смене статуса или ответа. `DebtorDraft.worksServed` — свой `fromJson`: `partial`, `not_assigned` → `null`.
- **Данные (шаг 4).** `FactsPatchMapper`: секции сливаются глубоко (`_merge`), шаг 1 даёт `{status, writ_sent}`, S4.4 при «не возбуждено» — без `debt`, `debtor_profile.known_info` — на каждом пройденном S4.4 (вне «Нет» — `null`); режим `caseEdit(draft)` — все шаги маршрута без зачистки S4.6 и подач. `CaseFactsDraftMapper` (`Facts` + `RawFacts`: ключ с `null` — «не знаю», нет ключа — пусто), `IntakeCaseEditRepository(Impl)`, `InMemoryIntakeDraftRepository`, `NoopIntakeSyncService`; `LoadCaseEditDraftUseCase`, `SubmitCaseEditUseCase`. `case_data` не трогал: `patchFacts` уже мапит `409 case_archived` и `404`.
- **DI (шаг 5).** `IntakeDiModule(target:)`; правка — свой скоуп (`IntakeDiModule.caseEdit`), черновик в памяти одиночкой, Noop-отправка перекрывает корневую. `IntakeFlowScreen(target:)`.
- **Экраны (шаг 6).** S4.4 «Да» — `WritDeliverySection` (способ и дата обязательны: «Выберите способ», `intakeErrorSubmittedAtMissing`); «Нет» — `InfoBanner` «Найдите ОСП…», `OspSection(showsHead: true)` (новый `OspHeadField`), `KnownInfoSection` (`AppTextArea` 500, подсказка, «Необязательно», счётчик). S4.6 6.2 — «Отработал / Не отработал / Не знаю». `IntakeFlowBloc` в правке: загрузка (спиннер), `loadFailed` («Нет сети…»/«Что-то пошло не так…» + «Повторить»), патч после последнего шага (`isSubmitting`, кнопка крутится, «назад» ждёт), ошибки — команды `IntakeEditFailedCommand` / `IntakeEditCaseArchivedCommand`, `404` — «Дело удалено»; повторов отправки D45 в правке нет.
- **Кит (шаг 8).** `StepCard.actionIcon` → `TextLink.icon`, `AlgIcons.swapHoriz`, галерея, снимок.
- **S8 (шаг 7).** `PlanStepItem.statusSwitch`, событие `PlanStatusSwitchTapped` → `PlanSwitchStatusCommand` → `PlanRouter.confirmStatusChange` → `openCaseIntake`; вернулись — `PlanRefreshRequested`. Слот действия: смена статуса старше «Пришёл ответ».
- **Навигация (шаг 9).** `IntakeFlowRoute(target)`; `IntakeFlowRouterImpl(target:)` — S5 после правки `SituationArgs.existing(caseId, caseTitle, hints: situationHintsOf(status))`; `PlanRouterImpl.openCaseIntake` — `root.push(IntakeFlowRoute(target: IntakeCaseEdit(...)))`.
- **`cases` (шаг 10).** В S3 подписей `works_served` нет — менять нечего; обновлён doc `LocalIntakeDraft.stepCount`.
- **ARB (шаг 11).** `intakeErrorWritSentMissing`, `intakeWritAnswerChangeTitle`, `intakeErrorWritChannelMissing`, `intakeKnownInfo{Caps,Label,Hint,Optional}`, `intakeDebtorWorks{Served,NotServed}`, `planSwitchStatusNotOpened`; `intakeDebtorWorks{Partial,NotAssigned}` удалены.
- **Mockoon (шаг 12).** `closed_plan` — «Подождите до даты ответа»; `closed_lost` — шаг 3 `kind: action`, без документа, `switch_status: not_opened`; `closed_unknown` — 3 шага (SPEC v2 §6). `PATCH …/facts` и так эхом возвращает факты запроса.
- **Документы (шаг 13).** D84, Q83, architecture, design-documentation, followups §34, `docs/design/intake/`, `docs/design/README.md`, CLAUDE.md, install.md.

## Отклонения от плана
| Пункт плана | Что сделано вместо | Почему |
|---|---|---|
| Диалог «Сменить ответ?» (SPEC §2, кадр 4 — фокус на чипе) | Показывается по «Дальше», как диалог смены статуса | Один путь сохранения шага 1 и одна логика «Отмена — вернуть сохранённое»; по тапу чипа пришлось бы держать второй источник правды |
| «из M» меняется при ответе | Через `IntakeStepChrome.route` — шапка шага 1 идёт по выбранному и для чипов статуса (раньше — после «Дальше») | SPEC §2 и кадры: «шаг 1 из 4» сразу при «Не возбуждено». Существующие снимки статуса не изменились |
| SPEC §6 «стираются только поля окончания» | Патч правки стирает и поля производства (номер, дата, пристав, «проверяли»), скрытые новым статусом, как в анкете нового дела (D47); «Да» — ещё ОСП и регион | Решение планировщика про долг («так же») понято как «долг не стирается»; поля чужой ветки пройденного шага уходят `null` везде (D47). Записано в D84 |
| `409 turn_in_progress` у патча | Не разбирается отдельно — общий сбой с «Повторить» | В контракте у `patchCaseFacts` его нет: правка во время хода делает будущий план устаревшим. `422` — тост без повтора, `404` — «Дело удалено» |
| `PlanStepItem.statusSwitch` — `null` в архиве и только чтении | Ещё и вне «Окончено» (`facts.enforcement.status != closed`) | То же правило, что у валидатора; после патча (план устарел, D73) кнопка не зовёт повторную правку уже «Не возбуждено» |
| `LoadCaseEditDraftUseCase`: `withStatusChanged(notOpened)` | `enforcement.withStatus(status)` + шаг 1 + пустые пройденные | `withStatusChanged` стёр бы S4.6 и подачи в черновике; их нет в маршруте, но при смене статуса на шаге 1 правки на «Возбуждено» снимок полного маршрута стёр бы их на сервере |
| `hub_texts.dart` — подписи `works_served` | Не трогал | На S3 `works_served` не показывается |
| Мок `closed_plan` — «Подождите до {дата}» | «Подождите до даты ответа» | До отметки подачи даты нет, модель дат не видит (D13); вопрос — Q83 (3) |
| — | `IntakeFlowRoute` больше не `const` (параметр-объект) — `const` убран в 4 роутерах и тесте | Требование auto_route |
| — | `analysis_options.yaml`: `noop_intake_sync_service.dart` в исключениях `no-empty-block` | Пустой `dispose` заглушки, как у `NoopHttpInspector` |

## Ключевые решения
- **Правка готового дела не делит скоуп с анкетой нового дела** (`scopeName` `IntakeDiModule.caseEdit`): выбор документа/региона поверх анкеты нового дела по-прежнему открывает тот же скоуп. Выбор региона поверх правки откроет скоуп нового дела — его блоку зависимости не нужны (`RegionPickerBloc.new`).
- **`writ_sent` уходит шагом 1**, не S4.4: ответ задаёт маршрут; у S4.4 ветки «Да» в патче — способ и дата, ОСП/регион/начальник/`known_info` — `null`.
- **`known_info` — в `EnforcementDraft`** (поле шага S4.4), в патче — в `debtor_profile` с глубоким слиянием; без него зачистка S4.6 короткой ветки (`_debtor(empty)`) перетёрла бы поле — есть тест.
- **Загрузка правки — `CaseFactsDraftMapper` по всем шагам** (дети, S4.6, подачи тоже), чтобы смена статуса на шаге 1 правки не отправила пустые секции.
- Тексты загрузки/ошибок правки — существующие `commonNoConnection`, `commonSomethingWentWrong`, `commonRetry`, `commonCaseArchivedElsewhere`; новых строк вне SPEC §8 нет. Заголовок экрана ошибки — `intakeStatusTitle`.

## Затронутые файлы
- Контракт и доки: `docs/api/openapi.yaml`, `docs/architecture.md`, `docs/decisions.md` (D84), `docs/open-questions.md` (Q83), `docs/design-documentation.md`, `docs/followups.md` (§34), `docs/design/README.md`, `docs/design/intake/{SPEC.md,screens.html,support.js}`, `docs/install.md`, `CLAUDE.md`, `analysis_options.yaml`.
- `modules/alimony_core/lib/models/{enums/works_served.dart,debtor_profile.dart,plan/plan_step.dart}` (+ `.g.dart`), тесты `enums_test`, `facts_test`, `plan_test`.
- `modules/intake/lib/`: `domain/entities/{intake_route,intake_draft,enforcement_draft,debtor_draft,intake_target}.dart`, `domain/repository_interfaces/intake_case_edit_repository.dart`, `domain/usecases/{save_intake_status,load_case_edit_draft,submit_case_edit}_use_case.dart`, `data/mapper/{facts_patch_mapper,case_facts_draft_mapper}.dart`, `data/repository/{in_memory_intake_draft_repository,intake_case_edit_repository_impl}.dart`, `data/service/noop_intake_sync_service.dart`, `di/intake_di_module.dart`, `presentation/status/*`, `presentation/enforcement/{enforcement_form,enforcement_view,bloc/*,widgets/{writ_delivery_section,osp_section,osp_head_field,known_info_section,proceeding_section}}.dart`, `presentation/debtor/debtor_view.dart`, `presentation/flow/{intake_flow_screen,intake_flow_view,bloc/*}.dart`, `presentation/shared/{intake_dialogs,intake_error,intake_error_text,intake_step_chrome_reporter,intake_step_command,intake_step_command_handler}.dart`, `router/intake_flow_router.dart`, `intake.dart`.
- `modules/intake/test/`: новые — `data/mapper/case_facts_draft_mapper_test`, `data/repository/in_memory_intake_draft_repository_test`, `domain/usecases/case_edit_use_cases_test`, `di/intake_di_module_test`, `presentation/flow/intake_flow_bloc_edit_test`, `presentation/flow/intake_flow_edit_screen_test`, `support/save_status_stub`; правки — mapper, route, draft, step drafts, status use case, status/enforcement/debtor/flow тесты, support.
- `modules/ui_kit/lib/{cards/step_card.dart,theme/alg_icons.dart,gallery/sections/patterns_section.dart}`, тесты `patterns_test`, `patterns_golden_test`.
- `modules/plan/lib/{domain/plan_grouping.dart,domain/entities/plan_screen_data.dart,presentation/plan_view.dart,presentation/bloc/{plan_bloc,plan_event,plan_command}.dart,router/plan_router.dart}`, тесты `plan_grouping_test`, `plan_bloc_test`, `plan_view_test`, `support/{plan_fixture,plan_harness}`.
- `modules/navigation/lib/{screen_wrappers/intake_flow_screen_wrapper.dart,router_impls/{intake_flow_router_impl,plan_router_impl,account_created_router_impl,case_hub_router_impl,cases_router_impl,disclaimer_router_impl}.dart,routes/app_router.gr.dart}`, тесты `routes/plan_flow_test`, `routes/intake_flow_test`.
- `modules/case_data/lib/domain/services/local_intake_draft_service.dart` (doc).
- `packages/common_base/lib/localization/app_ru.arb` (+ сгенерированное).
- `mockoon/alimentgo_mock.json`.

**Снимки (осознанно, `--update-goldens` только на свои файлы):**
- `ui_kit/test/patterns/goldens/patterns_{light,dark,large_text}.png` — новый образец `StepCard` в галерее удлинил секцию; поверхность снимков 4100 → 4300 и 5350 → 5600 (на базе AG-0047 эти три снимка проходили);
- новые: `intake/.../status/goldens/status_writ_{question,error,sent,change_dialog}.png`, `intake/.../enforcement/goldens/enforcement_not_opened_sent_errors.png`, `intake/.../flow/goldens/intake_edit_load_failed.png`, `ui_kit/test/patterns/goldens/step_card_switch_status.png`;
- перегенерированы: `enforcement_not_opened.png` (ветка «Нет», длинные значения, 412 / 500), `enforcement_not_opened_sent.png` (ветка «Да»), `enforcement_required.png` («Нет» без региона), `debtor_expanded.png`, `debtor_date_in_future.png` (6.2 без «частично»).

## Проверка
- analyze: `fvm dart run melos run analyze` → чисто (analyzer «No issues found», dcl «0 issues», bloc_lint «0 issues», l10n совпадает, правило кита — без нарушений). Метрики dcl печатают WARNING по сложности и у новых/выросших методов (`EnforcementDraft.withStatus`, `EnforcementForm.withStatus`, `IntakeDraft.resumeStep`, `_Step.build` в `plan_view`) — как и у существующих, выход 0.
- test: `fvm dart run melos run test` → чистый Dart: `core_contracts` 30, `network` 83, `alimony_core` 146 — ✅; Flutter: `app_update` 15, `history` 71, `debug_service` 76, `case_data` 240, `common_base` 105, `documents` 120, `cases` 232, `reference` 84, `profile` 60, `tokens` 51, `situation` 122, `submissions` 66, `plan` 389, `turn` 240, `navigation` 128, `intake` 806 — ✅; `auth` +283 −27 и `ui_kit` +448 −19 — падают только снимки с пиксельным дрейфом окружения (0.00–0.02 %, в т.ч. `fonts_smoke`; `submission_cards` 7.78 % падает и на базе AG-0047) — не от задачи, не перегенерировал. Приложение (корень) отдельно `fvm flutter test` — 49 ✅ (melos его не дошёл из-за падения auth/ui_kit).
- Первый прогон показал −22 в `ui_kit`: три снимка секции паттернов упали от нового образца в галерее — исправлено (`fa4c075`), повторный прогон `ui_kit` — −19, как на базе.
- **На устройстве: не проверялось** (устройства нет) — для тестировщика это блокер. Нужно прогнать против Mockoon сценарии из «Критериев готовности» плана: новое дело «Не возбуждено» «Да» и «Нет» до плана; `closed_lost` → «Изменить статус…» → «Сменить» → анкета на шаге 1 со сторонами и ИД → S5 → новый план, прежний в S10; «Отмена» и выход из правки ничего не меняют; ошибка патча оставляет черновик (дело `race-409` — `409 case_archived`, `gone` — `404`); `closed_plan` — «Подождите до даты ответа», условные шаги доступны; `closed_unknown`; «анкета N из M» на S2 по веткам.
- **Харнесс: не запускался** — нет ключа модели (Q1). Задача меняет контракт шага плана (`switch_status`) и `[ФОРМАТ]` (architecture §7.8) — для тестировщика блокер.

## Ревьюверу смотреть особо
- `FactsPatchMapper._merge` и `caseEdit`: что именно уходит в патч правки (`facts_patch_mapper_test`, группа «Не возбуждено» по ответу о листе; `case_facts_draft_mapper_test`).
- `IntakeDiModule.scopeName` и регистрации правки — что корневой `IntakeSyncServiceImpl` не попадает в правку (`di/intake_di_module_test`).
- `IntakeFlowBloc._finish` и обработка ошибок патча; что повторов отправки в правке нет (`intake_flow_bloc_edit_test`).
- `StatusBloc._needsWritAnswerConfirm`: диалог только при сохранённом «не возбуждено», ином ответе и пройденном шаге после 1-го. Первый ответ при пройденных сторонах (черновик, перешедший с «Возбуждено») тоже спросит — это стирает стороны и ИД.
- `EnforcementForm.withWritSent` вызывается при каждом открытии S4.4 с ответом из черновика — форма из сессии со старым ответом приводится к новому.
- `withStatus(notOpened)` больше не стирает начальника ОСП — проверить, что для «Возбуждено» → «Не возбуждено» + «Да» он всё же стирается (`withWritSent(true)`).
- Слот действия `_Step` в `plan_view.dart`: смена статуса старше «Пришёл ответ».

## Известные ограничения / TODO
- Записано в `docs/followups.md` §34: правила К-35 б/в в `rules/` (модель `switch_status` не ставит — кнопка живёт на моках), `Pseudonymizer` и тест на `known_info`, место `known_info` в документе и на S3 (⏳ Q83 (2)), `confirmed` после бэкенда, ограничения правки (смена на «Окончено» → «Возбуждено» в одной правке стирает S4.6/подачи; «Нет» → «Да» → «Нет» показывает стороны пустыми), счётчик «N / 500» краснеет от 400 (дефолт `AppTextArea`), возврат с S5 после патча.
- Наш текст SPEC §8 и условие «Если дела нет в базе ФССП» — на согласование (⏳ Q83 (1)).
- ⏳ Q76 (1) — «Окончено» с долгом < 10 000 ₽ и «лист потерял(а) я» — не делалось.
- Вариант Б шага 1 (`#d13-b`) — не делался (SPEC: для сравнения).

## Исправления по ревью

Режим исправлений по `04-review.md`, решения владельца — в постановке. Коммиты (не запушены, не сквошены):

| Коммит | Что |
|---|---|
| `4876ea6` | `intake` — патч правки разницей с делом, без детей, S4.6 и подач; смена статуса стирает только поля окончания; D84, CLAUDE.md |
| `aabc611` | `navigation` — `IntakeFlowRouterImpl.close` через `pop`; тест 409 на настоящем стеке |
| `bd5ddb1` | `ui_kit`, `intake` — `AppTextArea.warnBefore` nullable, счётчик «N / 500» нейтральный, снимок |
| `1da5945` | `intake` — «Сменить ответ?» по маршрутам, снимок диалога в состоянии SPEC |
| `a52ca52` | `docs` — design-documentation (S4, S4-status), followups §34 |

### По замечаниям
- **Критичное — правка стирала подачи и S4.6.** `FactsPatchMapper.caseEdit(draft, baseline:)`:
  - `children`, `debtor` (S4.6), `submissions` в патч правки не попадают никогда, даже если шаги в маршруте (`_neverInCaseEdit`); `debtor_profile` уходит только с `known_info` шага S4.4;
  - из шагов маршрута уходят только поля, изменённые относительно дела (`_changes` — глубокая разница с `baseline`).
  - `baseline` — дело как пришло: новый `CaseEditDraft {baseline, draft}` из `LoadCaseEditDraftUseCase`, `IntakeFlowBloc._baseline`, `SubmitCaseEditParams.baseline`, `IntakeCaseEditRepository.submit(baseline:)`.
  - Тесты `facts_patch_mapper_test` (группа «Анкета готового дела (D84): разница с делом»): цепочка ревью «Окончено» → «Возбуждено» и прямое «Возбуждено» — нет `children`, `debtor_profile`, `liability`, `bailiff_work`, `submissions`.
- **Важное 1 — 409 не закрывал анкету.** `close` — `context.router.pop()` (мимо `PopScope(canPop: false)`), как `PlanRouterImpl.back`; doc `IntakeFlowRouter.close`. Тест `plan_flow_test` «патч правки — 409 case_archived…»: на последнем шаге 2 из 2 → тост → в стеке нет `IntakeFlowRoute`, сверху S8. Со старым `maybePop` тест падает (`Actual: IntakeFlowRoute`) — проверено.
- **Важное 2 — что стирает смена статуса.** В патче правки `null` не уходят у `enforcement.number`, `opened_at`, `bailiff_name`, `in_fssp_database`, `region`, `osp_head_name`, `osp.*` и всех полей `debt` (`_keptInCaseEdit`) — и при «Да». Стираются только `closed_at`, `closed_reason`, `writ_lost`, `closing_order_on_hand`. Черновик правки по-прежнему прячет скрытое (`withStatus`) — D47 остаётся для нового дела. D84 переписан под SPEC v2 §6, doc-комментарии `LoadCaseEditDraftUseCase`, `SubmitCaseEditUseCase`, репозитория — тоже.
- **Мелкие:**
  - строка S4 в `design-documentation.md` — M в «Не возбуждено» 2 или 4;
  - счётчик «N / 500» — `AppTextArea.warnBefore: int?`, `null` = красный только сверх предела (по умолчанию 100, S5 не меняется), тест в `inputs_test`; `KnownInfoSection` — `warnBefore: null`; снимок `enforcement_not_opened.png` перегенерирован (412 / 500 серый);
  - снимок `status_writ_change_dialog.png` — над шагом 1 «Не возбуждено» + «Нет» с пройденными сторонами и ИД, «шаг 1 из 4»;
  - суммы с копейками: черновик по-прежнему `int` (`.round()` только для показа, задокументировано в `CaseFactsDraftMapper`), но патч правки их не перезаписывает — шлёт только изменённое, а `debt` в `null` не шлёт вовсе. Тест в `case_facts_draft_mapper_test` (5000.75 и 90000.5 при всех трёх статусах — ни `alimony`, ни `debt` в патче);
  - «Сменить ответ?» — по маршрутам: пройден шаг вне нового маршрута или пройдена «Подача листа» при смене ветки «Да» ↔ не «Да». Первый «Нет» в старом черновике без ответа — без диалога, первый «Да» со пройденными сторонами — с диалогом (тесты в `status_bloc_test`).

### Спорное (решено сам, на приёмку)
- **Разница с делом вместо «не слать `debt` в правке»** — шире, чем просили: так же закрыт `alimony.fixed_amount` с копейками (ветка «Нет» шлёт ИД) и любые поля, которые черновик держит с потерей. Нетронутое не уходит вообще.
- **Запрет `null` у полей производства и ОСП — буквально**, и для видимых полей: в «Нет» очистить начальника ОСП, название или адрес отдела в правке нельзя — значение дела останется. Записано в D84 и followups §34.
- **На шаге 1 правки по-прежнему доступны все статусы.** При «Возбуждено» анкета покажет S4.6 и подачи пустыми (черновик их стёр сменой на «Окончено»), и введённое там не сохранится — на сервере ничего не стирается. Followups §34.

### Проверка
- `fvm dart run melos run analyze` — exit 0 (analyzer «No issues found!», dcl «0 issues found», кит и l10n чисто).
- `fvm flutter test`: `intake` +814 ✅, `navigation` +129 ✅, `plan` +389 ✅; `ui_kit` +449 −19 — те же 19 снимков дрейфа окружения, что и до исправлений (новый тест `AppTextArea` проходит).
- Снимки перегенерированы только свои: `intake/.../enforcement/goldens/enforcement_not_opened.png`, `intake/.../status/goldens/status_writ_change_dialog.png`.
- **На устройстве: не проверялось** — блокер для тестировщика: `closed_lost` → «Изменить статус…» → пройти «Да» и «Нет» → в `PATCH …/facts` нет `children`, `debtor_profile` (кроме `known_info`), `liability`, `bailiff_work`, `submissions`, `null` только у полей окончания; `race-409` — анкета закрывается к S8.

## Исправления по повторному ревью

Режим исправлений по разделу «Повторное ревью» `04-review.md`, решения владельца — в постановке. Коммиты (не запушены, не сквошены):

| Коммит | Что |
|---|---|
| `a142d09` | `intake` — ответ о листе в правке не стирает стороны и ИД, «Подача листа» возвращается к делу; патч правки не шлёт скрытое статусом и ответом о листе, видимое — как изменено; «Не знаю» против «не заполняли»; шаг 1 правки — только целевой статус |
| `5a487df` | `docs` — D84, followups §34, design-documentation (S4), CLAUDE.md |

### По замечаниям
- **Важное — «Да» → «Нет» стирал стороны и ИД.** `IntakeDraft.withWritSentChanged(writSent:, caseBaseline:)`: в правке (`caseBaseline` — дело, каким пришло) стороны и ИД не стираются, а поля «Подачи листа» обеих веток (регион, ОСП, начальник, `known_info`, способ и дата) берутся из дела (`EnforcementDraft.withWritBranchOf`) и затем скрытая ветка стирается как обычно. Без возврата к делу «Да» → «Нет» открыло бы ОСП пустым, и после (б) патч стёр бы его. Дело лежит в `IntakeSession.caseBaseline` (`restore(draft, caseBaseline:)`), его читают `StatusBloc` (→ `SaveIntakeStatusParams.caseBaseline`) и `IntakeFlowBloc._finish` (поле `_baseline` убрано). При смене ответа в правке `StatusBloc` забывает `EnforcementForm` из сессии — иначе S4.4 открылся бы с формой прошлой ветки. Диалог «Сменить ответ?» в правке — только при пройденной «Подаче листа» (стороны и ИД уже не стираются). Тесты: маппер — цепочка «Да» → «Дальше» → «Назад» → «Нет» → конец, патч = статус, ответ и `null` только у полей окончания; use case — та же цепочка через `SaveIntakeStatusUseCase`; `status_bloc_test` — группа «анкета готового дела».
- **(б) ОСП в «Нет».** `_keptInCaseEdit`/`_keepCaseData` заменены на `_dropHidden`: скрытое статусом и ответом о листе не уходит **вовсе** (не только `null`) — производство при «Не возбуждено», `region`, `osp`, `osp_head_name` и `debtor_profile.known_info` при «Да», `writ_channel`/`writ_received_at` кроме «Да». Видимое уходит разницей с делом, включая очищенное и «Не знаю». Тест «Нет»: новое название + стёртый адрес → `osp: {name, address: null}`, «Не знаю» у начальника → `osp_head_name: null`, стёртое «Что известно…» → `null`.
- **(в) Статусы на шаге 1 правки.** `IntakeTarget.statuses`: новое дело — `allStatuses` (три чипа, список переехал из `StatusForm.statuses`), правка — `[status]`. Решение: **показывается только целевой чип** (уже выбран), остальных нет — по SPEC §6 «Не возбуждено выбрано», без новых состояний кита (неактивного чипа в `IntakeChoiceChips` нет). `StatusView.statuses` из `StatusScreen` (`module.target.statuses`), `StatusBloc` тот же список получает через DI и игнорирует выбор вне него. Тесты: `status_bloc_test`, `intake_di_module_test` (поведенчески — `bloc_lint` запрещает публичное поле блока), `intake_flow_edit_screen_test` (чипов «Возбуждено» и «Окончено» нет).
- **Незначительное — «Не знаю» против пусто (D44).** Исправлено (дёшево): `_markUnknown` — если у поля с «Не знаю» (`debtor.birth_date`, `debtor.address_actual`, `enforcement.osp_head_name`) в деле ключа не было (`FieldEmpty`), а в правке выбрали «Не знаю», уходит `null`. Обратный случай («не знаю» в деле → «Ввести» и пусто) merge-patch не выражает — в followups §34.

### Спорное (решено сам, на приёмку)
- **`known_info`, способ и дата подачи листа — как ОСП:** в решении (б) названы регион, ОСП и начальник; по тому же правилу «скрытое ответом о листе не шлём» при «Да» не уходит и `known_info`, а кроме «Да» — способ и дата. Иначе «Да» стёр бы `known_info` дела, а «Нет» — способ и дату (поля не окончания, SPEC v2 §6).
- **Долг выпал из «хранимого»:** при «Не возбуждено» `debt` не уходит и так, а другого статуса в правке нет. Маппер общий: при другом статусе долг — видимые поля, очищенное уходит `null` (тест переписан). Так же и противоречие `has_calc_order`/`calc_date` больше не возникает.
- **Возврат к делу, а не «не стирать»** для полей «Подачи листа»: введённое в правке на S4.4 до смены ветки теряется (форма забывается, черновик — к делу). S4.4 в правке — последний шаг, «Дальше» на нём — сразу патч; пройденным он бывает только после ошибки патча, тогда смена ветки спрашивает «Сменить ответ?».

### Проверка
- `fvm dart run melos run analyze` — exit 0 (analyzer «No issues found!», dcl «0 issues found», bloc_lint, кит и l10n чисто).
- `fvm flutter test`: `intake` +823 ✅, `navigation` +129 ✅, `plan` +389 ✅. `ui_kit` и `auth` не трогались — не перезапускал.
- Снимки не менялись.
- **На устройстве: не проверялось** — блокер для тестировщика: `closed_lost` → «Сменить» → на шаге 1 только «Не возбуждено»; «Да» → «Дальше» → «Назад» → «Нет» → стороны, ИД и ОСП заполнены → до конца → в `PATCH …/facts` только `status`, `writ_sent` и `null` у полей окончания; «Нет»: сменить название ОСП, стереть адрес, «Не знаю» у начальника → `osp.address: null`, `osp_head_name: null`.
