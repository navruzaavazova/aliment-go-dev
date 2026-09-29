# План реализации — AG-0016

## Подход

Четыре правки. Три из них мелкие и опираются на готовый код. Четвёртая, анкета одним экраном, — основная часть задачи (~1,5–2 дня из ~2–2,5).

**Анкета — вариант B, полный: один роут и шаг во flow-блоке.**
- `/intake` становится одним роутом без детей.
- Текущий шаг, направление перехода и состояние кнопки хранит `IntakeFlowBloc`.
- `IntakeFlowView` — оболочка: `ScreenHeader` с анимированным `StepProgress`, тело шага в `AnimatedSwitcher` со slide, `StickyActionBar` с одной кнопкой. Шапка и панель при смене шага не пересоздаются и не двигаются.
- Шаги рисуют только тело. Связь с оболочкой идёт через flow-блок:
  - кнопка → `IntakeActionTappedEvent` → команда `IntakeSubmitStepCommand` → тело текущего шага отправляет своему блоку `…SubmittedEvent`;
  - шаг сообщает о состоянии кнопки через `IntakeStepChromeChangedEvent(isSaving, action)`, где `action` — enum `IntakeAction { next, toSituationEmpty, toSituation }`. Строк в блоке нет, ARB-ключ выбирает оболочка.
- Блоки шагов создаются и закрываются вместе с телом, формы живут в `IntakeSession`. Поэтому валидация, черновик, отправка и «назад с введённым» не меняются.

**Почему не альтернативы:**
- **A — вложенный стек + оболочка вокруг `AutoRouter`.** Сохраняет свайп на iOS, но требует моста «страница → оболочка» через контроллер и обсервер роутера. Логика перехода размазывается между навигацией и модулем, и тестировать её можно только с auto_route.
- **Урезанный B — кнопка остаётся в теле шага.** Дешевле на ~0,5 дня, но панель уезжает вместе с шагом, а это против требования. Отклонён пользователем.

**Принятый минус:** на iOS пропадает свайп от края между шагами. Остаются стрелка в шапке, системная «назад» и predictive back на Android. Свайпа с самой анкеты на iOS нет и сейчас: у `/intake` переход `fadeIn`. Минус фиксируется в D55.

**Остальные правки:**
- **Дисклеймер.** Меняются ARB `authDisclaimerText` и `currentDisclaimerVersion` 1 → 2. Повторный показ S0 уже работает через `Consent.isCurrent`.
- **ОСП.** `ospName` и `ospAddress` уже есть в `EnforcementDraft`, в форме и в `facts_patch_mapper` (`enforcement.osp.*`), а `withStatus` их не стирает. Меняется только UI: `PickerField` → два `IntakeTextField`. Контракт не трогаем.
- **Крестик.** `ConfirmDialog.showClose` (по умолчанию `false`) закрывает с `null`, так же как `ConfirmBackBehavior.dismiss`. Включается только в `SituationDialogs.showAccountWall`.

**Подпись кнопки S4.5.** Две подписи:
- пустой S4.5 — «Ничего не подавали — к ситуации» (`intakeSubmissionsSkip`, как сейчас);
- S4.5 с подачами — «К описанию ситуации» (новый ключ).

Списка подач в коде ещё нет, поэтому признак `hasSubmissions` пока всегда `false`. Развилка заработает вместе со списком.

## Шаги

1. **Кит — `modules/ui_kit`**
   - `feedback/step_progress.dart`: `value` анимируется через `TweenAnimationBuilder` (~250 мс, `easeOutCubic`). Если `MediaQuery.disableAnimationsOf` — без анимации. API не меняется.
   - `feedback/confirm_dialog.dart`:
     - параметры `showClose = false` и `closeSemanticsLabel`;
     - крестик — `AlgIcons.close` в правом верхнем углу карточки, тап-зона ≥ 48, цвета из темы;
     - в `_closingOn` крестик делает `pop(null)`;
     - тап по скриму по-прежнему не закрывает.
   - Галерея `gallery/sections/feedback_section.dart`: вариант «Нужен аккаунт» с крестиком.
   - Тесты:
     - `confirm_dialog_test`: без крестика его нет; с крестиком `show()` возвращает `null`; скрим не закрывает;
     - golden карточки с крестиком;
     - тест `StepProgress`: значение доезжает, а при reduce motion ставится сразу.
   - Коммит: `[AG-0016] ui_kit: крестик ConfirmDialog, анимация StepProgress`.

2. **Flow-блок — `modules/intake/lib/presentation/flow/bloc/`**
   - `IntakeFlowState`: к `status` добавляются
     - `step` (`IntakeStep`, по умолчанию `parties`);
     - `direction` (`IntakeStepDirection { none, forward, backward }`);
     - `chrome` (`isSaving`, `action`).
   - События:
     - `IntakeStepSavedEvent` — шаг сохранён: `step.next` с `forward`; с S4.5 не приходит;
     - `IntakeBackRequestedEvent` — `step.previous` с `backward`, а с S4.1 команда `IntakeLeaveCommand`;
     - `IntakeActionTappedEvent` — команда `IntakeSubmitStepCommand(step)`;
     - `IntakeStepChromeChangedEvent(step, isSaving, action)` — принимается только от текущего шага, чтобы уходящее при анимации тело не перетёрло `chrome`;
     - `IntakeFinishedEvent` — команда `IntakeOpenSituationCommand`.
   - `Started`: `step = draft?.step ?? parties`, `direction: none`, `status: opened`. **`IntakeOpenStepsCommand` удаляется.**
   - Защита от двойных нажатий: `BackRequested` и `ActionTapped` игнорируются при `chrome.isSaving`. Шаг меняется только по state, `AnimatedSwitcher` переживает быструю смену.
   - При смене шага `chrome` сбрасывается на `IntakeAction` нового шага и `isSaving: false`.
   - Повторы отправки (D45) и `CaseGone` — как сейчас.
   - `bloc_test` на каждое событие, включая:
     - назад с S4.1;
     - `chrome` от чужого шага;
     - двойной тап при `isSaving`;
     - восстановление на шаг N.

3. **Оболочка — `modules/intake/lib/presentation/flow/intake_flow_view.dart` (+ `intake_motion.dart`)**
   - `Scaffold → Column`:
     - `SafeArea(ScreenHeader)`: `title` и `subtitle` берутся из `state.step` (маппинг `IntakeStep` → ARB — функция в presentation), `progress: step.progress`, `onLeadingTap` → `BackRequested`;
     - `Expanded(AnimatedSwitcher)`;
     - `StickyActionBar(AppButton primaryGlow)`: подпись из `chrome.action`, `isLoading: chrome.isSaving`, `onTap` → `ActionTapped`.
   - `AnimatedSwitcher`:
     - `key: ValueKey(step)`;
     - `transitionBuilder` — `SlideTransition` по `direction` (вперёд: новое справа, старое влево; назад — зеркально);
     - `direction: none` и reduce motion — без анимации.
   - Перед сменой шага `FocusScope.unfocus()`, чтобы клавиатура не дёргала панель.
   - `PopScope(canPop: step == IntakeStep.first)`, `onPopInvokedWithResult(didPop: false)` → `BackRequested`.
   - Пока `status == opening` — фон темы без шапки, как сейчас.
   - Команды:
     - `SubmitStep` не обрабатывается здесь: её слушает тело шага;
     - `OpenSituation` → `router.openSituation`;
     - `Leave` → `router.leaveIntake`;
     - `CaseGone` — как сейчас.
   - `IntakeMotion`: длительность ~250 мс и кривая `easeOutCubic` — черновик, ⏳ дизайнер.

4. **Шаги S4.1–S4.5 — `modules/intake/lib/presentation/*`**
   - `shared/intake_step_scaffold.dart` → `IntakeStepBody`: колонка со скроллом (`_Body`, `isCentered` как сейчас). Шапки и панели нет.
   - Новый `shared/intake_step_chrome_reporter.dart`:
     - виджет-обёртка тела; по изменению `isSaving` и `action` отправляет `IntakeStepChromeChangedEvent`;
     - слушает `IntakeSubmitStepCommand` flow-блока и, если шаг совпадает, вызывает `onSubmit`.
   - `shared/intake_step_command_handler.dart`:
     - `Saved` → `IntakeStepSavedEvent`, `Finished` → `IntakeFinishedEvent` во flow-блок;
     - скролл к ошибке и тост остаются в шаге;
     - параметр `router` удаляется.
   - `*Screen` / `*View` пяти шагов:
     - без `router` и `IntakeStepScaffold`;
     - `onBack` / `actionLabel` / `onAction` → `IntakeStepChromeReporter` + `IntakeStepBody`.
   - `SubmissionsView`: `action = hasSubmissions ? toSituation : toSituationEmpty`, где `hasSubmissions` пока `false`.
   - Удалить `router/intake_step_router.dart`, убрать его из `intake.dart`.
   - `router/intake_flow_router.dart`:
     - убрать `openSteps`;
     - добавить `openSituation(context)`;
     - `leaveIntake` разделить на «после Дело удалено» (на список дел) и «назад с S4.1» (`maybePop` молча, SPEC §7.5): два метода `leaveToCases` и `close`.
   - DI (`intake_di_module.dart`) не меняется: блоки шагов по-прежнему фабрики, `IntakeSession` — одиночка скоупа. Скоуп открывает только `IntakeFlowScreen`, а `DiScopeWidget` в `*Screen` шагов остаётся ради счётчика ссылок — или убирается, если тело шага живёт внутри скоупа корня: проверить и упростить.

5. **S4.4 ОСП — `modules/intake/lib/presentation/enforcement/`**
   - `EnforcementField` получает `ospName` и `ospAddress`. В `EnforcementForm`:
     - `textOf` / `withText` для них;
     - `applyTo`: пустая или пробельная строка → `null`;
     - ни одно из двух полей не проверяется в `validate`.
   - `enforcement_view.dart`:
     - `PickerField` и `_pickOsp` удаляются;
     - два `IntakeTextField` вне `showsProceedings`, при всех статусах: название (`TextInputType.text`) и адрес (`streetAddress`);
     - ключи `_keys.of(...)`, контроллеры — как у остальных полей.
   - `EnforcementBloc`: правки идут существующим `EnforcementTextChangedEvent`, если он общий для полей, — проверить. Если нет, добавить.
   - `EnforcementDraft`: правится только doc-комментарий про заглушку. `withStatus` уже сохраняет ОСП — стирать по D47 нечего (закрыто).
   - ARB: `intakeEnforcementOspLabel` / `Hint` заменяются на `intakeEnforcementOspNameLabel` и `intakeEnforcementOspAddressLabel` (+ `hint`, если понадобится). Тексты — черновики, ⏳ дизайнер.
   - Тесты:
     - форма: пустое → `null`, текст → в `applyTo`;
     - блок: правка → `session.keep`;
     - вид: два поля при каждом статусе, ввод уходит в блок;
     - черновик: roundtrip в `intake_draft_repository_impl_test`, если ОСП там ещё не покрыт;
     - golden S4.4.

6. **Навигация — `modules/navigation`**
   - `routes/app_router.dart`: у `IntakeFlowRoute` убрать `children`, остаётся `fadeIn`. Doc-комментарий про вложенный флоу анкеты — переписать.
   - Удалить `screen_wrappers/intake_{parties,children,writ,enforcement,submissions}_screen_wrapper.dart`, `router_impls/intake_step_router_impl.dart` и `router_impls/intake_step_routes.dart`.
   - `screen_wrappers/intake_flow_screen_wrapper.dart`: без `AutoRouter`-ребёнка. `IntakeFlowScreen` больше не принимает `child`.
   - `router_impls/intake_flow_router_impl.dart`:
     - `openSituation` → `root.push(SituationRoute(args: SituationArgs.pending()))`, код из удаляемого `IntakeStepRouterImpl`;
     - `close` → `router.maybePop()`;
     - `leaveToCases` — как сейчас;
     - хак с `addPostFrameCallback` уходит.
   - Регенерировать `app_router.gr.dart` (`build_runner` по `docs/code_rules/navigation.md`).
   - Тесты:
     - `test/routes/intake_flow_test.dart`: вход → S4.1, восстановление на шаг N, S4.5 → S5 и назад на S4.5, «назад» с S4.1 → выход;
     - `app_router_test`: детей `/intake` нет.
   - Также проверить ссылки на удалённые роуты в `disclaimer_router_impl`, `account_created_router_impl` и `cases_stub_screen`.

7. **Дисклеймер — `modules/auth`, `packages/common_base`**
   - `app_ru.arb` `authDisclaimerText` дословно: «Приложение- помощник для взыскателей алиментов на стадии принудительного взыскания. Пошаговые алгоритмы, готовые документы, контроль пристава». Написание «Приложение- помощник» — как у клиента, не правим.
   - `domain/entities/consent.dart`: `currentDisclaimerVersion = 2`, обновить комментарий про Q25.
   - Тест: `Consent(version: 1).isCurrent == false`, стартовый роутинг с согласием v1 → S0.
   - Перегенерировать **только** `disclaimer_golden_test`, потому что текст изменился. Остальные падающие goldens auth — известный дрейф, не трогаем.

8. **Стена S5 — `modules/situation`**
   - `presentation/situation_dialogs.dart`: `showAccountWall` с `showClose: true`, `closeSemanticsLabel: locale.situationWallClose`. Новый ARB-ключ — черновик «Закрыть», ⏳ дизайнер.
   - Widget-тест: гость → «Разобрать ситуацию» → стена → крестик → S5, текст и чипсы на месте, роутер входа не вызван.
   - Golden стены с крестиком.

9. **Тесты анкеты — `modules/intake/test`**
   - support: `fake_routers.dart` (только `IntakeFlowRouter`), `pump_intake.dart` и `intake_harness.dart` — шаги пампятся внутри оболочки или с фейковым flow-блоком. `commands.dart` — под новые команды.
   - `flow/intake_flow_screen_test.dart`:
     - после «Дальше» `ScreenHeader` и `StickyActionBar` — тот же `Element`, а тело сменилось;
     - прогресс 1/5 → 2/5;
     - «назад» возвращает шаг с введённым текстом;
     - системная «назад» (`handlePopRoute`) делает то же;
     - восстановление на S4.3 без анимации;
     - «назад» с S4.1 → `router.close`;
     - невалидный шаг — шаг и прогресс не меняются;
     - двойной тап во время сохранения — один переход;
     - подпись кнопки на S4.5 — `intakeSubmissionsSkip`.
   - `*_view_test.dart` пяти шагов: вместо роутера шага — проверка событий во flow-блок (`Saved`, `Finished`) и реакции на `SubmitStep`.
   - Goldens пяти шагов переснимаются в оболочке, только светлая тема (D48).

10. **Docs** — в той же задаче, отдельным коммитом `[AG-0016] docs: …`
    - `docs/decisions.md` — **D55**: анкета — одна оболочка, шаг во `IntakeFlowBloc`, `/intake` без детей, минус свайпа на iOS; ОСП — ручной ввод двумя необязательными полями как временное решение до справочника (Q13).
    - `docs/code_rules/navigation.md` «Вложенные флоу»: анкета больше не пример вложенного флоу. Правило остаётся, абзац про «флоу, который сам решает, с какого шага начать» переписать или пометить историческим (AG-0010 → AG-0016).
    - `docs/design-documentation.md`: S0 (новое описание, версия 2), S4.1–S4.5 (одна оболочка, slide), S4.4 (два поля ОСП), S4.5 (две подписи кнопки), S5-guest (крестик).
    - `docs/open-questions.md`:
      - Q25 — описание утверждено клиентом;
      - Q13 — ручной ввод как временное решение;
      - **новый Q44** — регион должника / ОСП: `enforcement.region` уходит в модель, анкета его не собирает.
    - `docs/followups.md` §9 — справочник ОСП, ссылка на D55.
    - `.workflow/tasks/AG-0016/docs/questions-designer.md`: подписи и подсказки полей ОСП, вид и место крестика на стене, анимация шага анкеты (тайминги `IntakeMotion`).
    - `CLAUDE.md`: строка о AG-0016 в перечне сделанного, упоминание вложенного флоу `/intake` поправить.

## Затрагиваемые модули и файлы

- `modules/ui_kit`: `feedback/step_progress.dart`, `feedback/confirm_dialog.dart`, `gallery/sections/feedback_section.dart`, тесты и goldens.
- `modules/intake`:
  - `presentation/flow/*` (bloc, view, screen, новый `intake_motion.dart`);
  - `presentation/shared/{intake_step_scaffold → intake_step_body, intake_step_command_handler, + intake_step_chrome_reporter}.dart`;
  - `presentation/{parties,children,writ,enforcement,submissions}/*_screen.dart` и `*_view.dart`;
  - `presentation/enforcement/{enforcement_form,bloc/*}.dart`;
  - `router/intake_flow_router.dart` (правка), `router/intake_step_router.dart` (удаление), `intake.dart`, `domain/entities/enforcement_draft.dart` (комментарий);
  - `test/**`.
- `modules/navigation`: `routes/app_router.dart` и `app_router.gr.dart`, `router_impls/intake_flow_router_impl.dart`, `screen_wrappers/intake_flow_screen_wrapper.dart`; удаление 5 step-врапперов, `intake_step_router_impl.dart`, `intake_step_routes.dart`; `test/routes/{intake_flow_test,app_router_test}.dart`.
- `modules/auth`: `domain/entities/consent.dart`, тесты, golden S0.
- `modules/situation`: `presentation/situation_dialogs.dart`, тесты, golden стены.
- `packages/common_base/lib/localization/app_ru.arb` (+ регенерация локализации).
- Docs: `docs/decisions.md`, `docs/code_rules/navigation.md`, `docs/design-documentation.md`, `docs/open-questions.md`, `docs/followups.md`, `CLAUDE.md`, `.workflow/tasks/AG-0016/docs/questions-designer.md`.

## Вне scope

- Список подач S4.5 («Добавить подачу» остаётся заглушкой). Подпись «К описанию ситуации» заведена, но включится только со списком.
- Справочник ОСП (Q13) и сбор региона (новый Q44).
- Правки по ответам дизайнера и клиента из сводного пакета вопросов — отдельными задачами.
- Общие тайминги `NavigationMotion` (Q24): `IntakeMotion` локальный.
- Горизонтальный свайп между шагами на iOS.
- Контракт и `contract_version` — без изменений.

## Риски и запасные варианты

- **Регресс флоу анкеты.** Переделка задевает все 5 шагов, восстановление шага, выход и переход на S5. Страховка — регресс-тесты п.9 и п.6 до правки docs. Запасной вариант: если мост кнопки окажется хрупким, откатиться к урезанному B (кнопка в теле шага) — шапка и flow-блок при этом остаются.
- **Гонка `chrome` при анимации.** Уходящее тело шлёт `ChromeChanged` после смены шага. Лечится фильтром по `step` в блоке (п.2) и тестом на это.
- **Клавиатура и панель.** При смене шага с открытой клавиатурой панель может дёрнуться. Решение — `unfocus` перед сменой (п.3); проверить на устройстве.
- **Свайп на iOS.** Пропадает между шагами — принято, фиксируется в D55.
- **Версия дисклеймера 2** покажет S0 снова всем тестировщикам и в демо — предупредить в dev notes и PR.
- **Goldens.** Дрейф auth и ui_kit — известный, не от задачи. Перегенерируются только затронутые снимки: S0, S4.1–S4.5, `ConfirmDialog` с крестиком, стена.

## Критерии готовности

- **Анкета.** Переход S4.1 → S4.5 и обратно: шапка и панель стоят, прогресс плавно едет, тело уезжает влево (вперёд) или вправо (назад). Заголовок и подпись кнопки меняются на месте. «Назад» (стрелка и системная) возвращает шаг с введённым, с S4.1 — выход. Перезапуск посреди анкеты возвращает на тот же шаг без анимации. Валидация, черновик, отправка и S5 — как раньше.
- **S0.** Новое описание дословно. Согласие версии 1 → S0 показывается снова.
- **S4.4.** Два необязательных поля ОСП при всех статусах. Пустое → `null` в `enforcement.osp.*`. Хранятся в черновике.
- **Стена S5.** Крестик закрывает её, S5 остаётся с текстом и чипсами. Скрим не закрывает. Остальные `ConfirmDialog` без крестика.
- **Проверки.**
  - `fvm dart run melos run analyze` — чисто, включая `check_ui_kit`.
  - `fvm dart run melos run test` — зелёный, кроме известного дрейфа goldens auth и ui_kit.
  - Новые тесты из п.1, 2, 5, 7, 8, 9, 6 есть и проходят.
- **iOS-симулятор:** анкета туда и обратно, стена закрывается крестиком, S0 после обновления. **Android:** системная «назад» между шагами.
- **Docs** обновлены по п.10: D55, Q44, Q13, Q25, `navigation.md`, `design-documentation.md`, `followups.md`, `CLAUDE.md`.
