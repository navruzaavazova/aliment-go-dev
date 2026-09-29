# Заметки разработки — AG-0016

Ветка `feature/AG-0016`, 6 коммитов поверх `staging`: `e6bcd2c` ui_kit → `8f84198` auth →
`80f93e5` situation → `492fb30` intake (ОСП) → `eb23e58` intake + navigation (оболочка) → `fe23e4a` docs.

## Что сделано
- **П.1 — кит.**
  - `ConfirmDialog`: параметры `showClose` (по умолчанию `false`), `onClose` и `closeSemanticsLabel` (assert: без подписи крестик не включить). Крестик — `IconAction` с `AlgIcons.close` в правом верхнем углу карточки, тап-зона 48. В `show()` закрывает с `null`, скрим по-прежнему не закрывает.
  - `StepProgress`: полоса дорастает до нового значения за `StepProgress.motion` (250 мс, `easeOutCubic`). Первое значение ставится сразу, при «уменьшить движение» — всегда сразу. API не менялся.
  - В галерею добавлен образец «account с крестиком».
- **П.2–4 — анкета одним экраном** (D55). `/intake` — один роут без детей.
  - `IntakeFlowBloc` хранит `step`, `direction`, `chrome` (`isSaving`, `action`) и `visit`. События: `ActionTapped`, `BackRequested`, `StepSaved`, `Finished`, `StepChromeChanged`. Команды: `SubmitStep`, `OpenSituation`, `Leave`, `CaseGone`. Команда `IntakeOpenStepsCommand` удалена.
  - `IntakeFlowView` — оболочка: `ScreenHeader` с прогрессом, тело шага в `AnimatedSwitcher` со slide, `StickyActionBar`. `PopScope` на S4.2–S4.5 превращает системную «назад» в шаг назад. При смене шага клавиатура закрывается.
  - Шаги рисуют только тело: `IntakeStepScaffold` превратился в `IntakeStepBody`. Связь с оболочкой — новый `IntakeStepChromeReporter`. `handleIntakeStepCommand` шлёт `Saved` / `Finished` во flow-блок, а не в роутер.
  - S4.5 выбирает подпись кнопки: `toSituationEmpty` или `toSituation`. Признак подач пока константа `false`, новый ARB-ключ `intakeSubmissionsToSituation` заведён.
  - `IntakeStepRouter` удалён. В `IntakeFlowRouter` теперь `openSituation`, `close`, `showCaseGone` и `leaveToCases`.
- **П.5 — ОСП на S4.4.**
  - В `EnforcementField` добавлены `ospName` и `ospAddress`. В форме это `String`, в `toDraft` они идут через `IntakeInput.text`: пусто или одни пробелы → `null`. Проверки у полей нет, смена статуса их не стирает.
  - На экране `PickerField` и заглушка `_pickOsp` заменены двумя `IntakeTextField`, видны при любом статусе. У адреса клавиатура `streetAddress`.
  - ARB: `intakeEnforcementOsp{Label,Hint}` удалены, вместо них `intakeEnforcementOsp{Name,Address}Label` — черновики, ⏳ дизайнер.
- **П.6 — навигация.**
  - Удалены 5 step-врапперов, `intake_step_router_impl.dart` и `intake_step_routes.dart`.
  - `IntakeFlowRouterImpl` делает `push(SituationRoute)` и `maybePop`. Хак с `addPostFrameCallback` ушёл.
  - `app_router.gr.dart` перегенерирован. Хелпер `intakeStackOf` в тестах заменён на `intakeStepOf(tester)`: он читает шаг по подзаголовку «Анкета · шаг N из 5».
- **П.7 — дисклеймер.** `authDisclaimerText` дословно в редакции клиента: «Приложение- помощник…», без точки в конце. `currentDisclaimerVersion` поднят до 2. Добавлен тест: согласие версии 1 больше не действует.
- **П.8 — стена S5.** В `showAccountWall` включены `showClose: true` и `closeSemanticsLabel: locale.situationWallClose` («Закрыть», черновик, ⏳ дизайнер).
- **П.9 — тесты анкеты.**
  - `IntakeHarness.pumpStep(tester, step, …)` пампит всю оболочку (`IntakeFlowScreen`) на нужном шаге через `readDraft`.
  - `FakeIntakeStepRouter` удалён.
  - Тесты шагов проверяют переход через `harness.stepOf(tester)`.
- **П.10 — docs.**
  - D55;
  - Q13, Q25, новый Q44;
  - `followups.md` §9;
  - `design-documentation.md`: новая строка S4, правки S0, S4.4, S4.5 и S5-guest;
  - `code_rules/navigation.md`;
  - `CLAUDE.md`;
  - пакеты вопросов в `docs/`: `questions-designer.md` (Д-74…Д-76 с текущими значениями), `questions-client.md` (пункт 9 — только отметки), `open-questions-all.md` (Q25, Q13, Q44).

## Отклонения от плана
| Пункт плана | Что сделано вместо | Почему |
|---|---|---|
| П.1: `ConfirmDialog.showClose` | `showClose` + `onClose` + `closeSemanticsLabel` | Карточка рисуется и как виджет (галерея, снимки), нужен колбэк, как у `onAction`. |
| П.2: состояние `step` / `direction` / `chrome` | Добавлен `visit` — номер захода на шаг, и `IntakeStepActivity` | При быстрых «назад» → «дальше» на экране два тела одного шага. Оба слушали бы `SubmitStep`, а уходящее тело, закрывшись посреди сохранения, оставляло бы `isSaving: true` навсегда. Уходящее тело помечено неактивным: не принимает нажатий, не шлёт `ChromeChanged`, не отвечает на `SubmitStep`. |
| П.3: `direction: none` и reduce motion → «без анимации» через длительность | Длительность `AnimatedSwitcher` всегда `IntakeMotion.step`. «Без движения» — `AlwaysStoppedAnimation(Offset.zero)` плюс `Offstage` для уходящего тела | `AnimatedSwitcher` задаёт длительность контроллеру тела при его появлении. У тела, открытого при входе с нулевой длительностью, уход тоже был мгновенным — поймал тест «движение». Обёртки одинаковые в обоих режимах, иначе тело теряло бы состояние. |
| П.3: маппинг `IntakeStep` → ARB | Два файла: `intake_step_title.dart` и `intake_action_label.dart` | `dart_code_linter prefer-match-file-name` требует одно расширение на файл. |
| П.4: убрать `DiScopeWidget` из `*Screen` шагов (если получится) | Оставлен | `_screen.dart` — единственное место, где можно обращаться к контейнеру. Скоуп считает ссылки, лишний `DiScopeWidget` почти ничего не стоит. |
| П.4: `leaveIntake` делится на два метода | `close` и `leaveToCases` | Как в плане, фиксирую имена. |
| П.8: тест «текст и чипсы на месте» | Проверяется только текст | Чипсов на S5 в коде нет. |
| П.9: переснять goldens пяти шагов | Не пересняты — все проходят как есть | Оболочка рисует шапку, тело и панель пиксель в пиксель как старый каркас. Для вёрстки это заодно регресс-проверка. |
| П.7: переснять `disclaimer_golden_test` | Пересняты все 6 снимков S0, включая 2 тёмных | Тёмные лежали в репозитории и упали бы на новом тексте. Новых тёмных не заводил. |

## Ключевые решения
- **Кнопка у оболочки, отправка у шага.** Нажатие превращается в `IntakeSubmitStepCommand(step)` во flow-блоке. `UiCommands` — broadcast, поэтому команду слышит и оболочка (игнорирует её), и тело текущего шага, которое отправляет её своему блоку. Блоки шагов, формы в `IntakeSession`, валидация и черновик не менялись.
- **Отчёт кнопки фильтруется по шагу в блоке** (`StepChromeChanged` только от `state.step`) **и по активности в виде** (`IntakeStepActivity`). Первое защищает от отчёта ушедшего шага, второе — от второго тела того же шага.
- **Защита от двойных нажатий в блоке:** при `chrome.isSaving` «Дальше» и «Назад» игнорируются; пока анкета не открыта (`opening`), «Дальше» тоже не уходит. `StepSaved` чужого шага игнорируется.
- **«Назад» с S4.1.** Стрелка → `IntakeLeaveCommand` → `router.close` (`maybePop`). Системная «назад» на S4.1 снимает роут сама (`PopScope.canPop == true`).
- **При смене шага `chrome` сбрасывается** на кнопку нового шага (`IntakeStepChrome.of(step)`): подпись S4.5 верная ещё до отчёта тела.
- **Длительности — черновики:** `IntakeMotion.step` и `StepProgress.motion` по 250 мс (⏳ дизайнер Д-74). `NavigationMotion` (Q24) не трогал.

## Затронутые файлы
- `modules/ui_kit`: `feedback/confirm_dialog.dart`, `feedback/step_progress.dart`, `gallery/sections/feedback_section.dart`; тесты `feedback/confirm_dialog_test.dart`, `inputs/inputs_test.dart`, `feedback/feedback_golden_test.dart` (увеличена высота окна) и снимки `feedback_{light,large_text}.png`.
- `modules/auth`: `domain/entities/consent.dart`, `test/domain/entities/consent_test.dart`, 6 снимков `disclaimer_*.png`.
- `modules/situation`: `presentation/situation_dialogs.dart`, `test/presentation/situation_view_test.dart`, снимок `situation_wall.png`.
- `modules/intake`:
  - `presentation/flow/`: `bloc/*`, `intake_flow_screen.dart`, `intake_flow_view.dart`, новые `intake_motion.dart`, `intake_step_title.dart`, `intake_action_label.dart`;
  - `presentation/shared/`: `intake_step_scaffold.dart` → `intake_step_body.dart`, новые `intake_step_chrome_reporter.dart` и `intake_step_activity.dart`, `intake_step_command_handler.dart`;
  - пять `*_screen.dart` и `*_view.dart` шагов, `enforcement/enforcement_form.dart`;
  - `domain/entities/enforcement_draft.dart` (комментарий), `router/intake_flow_router.dart`, `intake.dart`, `di/intake_di_module.dart` (комментарий);
  - удалён `router/intake_step_router.dart`;
  - тесты: `support/{fake_routers,intake_harness}.dart`, `presentation/flow/*`, view-тесты пяти шагов, `enforcement_{form,bloc,golden}_test.dart`, `domain/entities/intake_draft_test.dart`, снимки `enforcement_*.png`.
- `modules/navigation`:
  - `routes/app_router.dart` и `app_router.gr.dart`, `router_impls/intake_flow_router_impl.dart`, `screen_wrappers/intake_flow_screen_wrapper.dart`;
  - удалены 5 `intake_*_screen_wrapper.dart`, `intake_step_router_impl.dart`, `intake_step_routes.dart`;
  - тесты: `support/pump_navigation.dart`, `routes/{app_router,auth_flow,intake_flow,situation_flow}_test.dart`.
- `packages/common_base`: `localization/app_ru.arb` и сгенерированная локализация.
- Docs: `docs/decisions.md`, `docs/open-questions.md`, `docs/followups.md`, `docs/design-documentation.md`, `docs/code_rules/navigation.md`, `CLAUDE.md`; `docs/questions-designer.md`, `docs/questions-client.md`, `docs/open-questions-all.md` в папке задачи.

## Проверка
- `fvm dart run melos run analyze` — чисто: analyzer, dart_code_linter, bloc_lint 0 issues, `check_l10n` ок, `check_ui_kit` — 485 файлов без нарушений.
- `fvm dart run melos run test`:

  | Пакет | Результат |
  |---|---|
  | intake | +295 |
  | navigation | +69 |
  | situation | +96 |
  | turn | +120 |
  | plan | +62 |
  | case_data | +62 |
  | alimony_core | +46 |
  | common_base | +73 |
  | core_contracts | +30 |
  | debug_service | +76 |
  | network | +69 |
  | reference | +25 |
  | tokens | +35 |
  | приложение (`fvm flutter test` в корне) | +49 |
  | **auth** | +271 −27 |
  | **ui_kit** | +295 −16 |

  - **auth и ui_kit** — известный дрейф снимков: S1.1–S1.5 и S1.4 в auth; badges, blocks, buttons, lists, navigation и theme в ui_kit. Список падений в ui_kit я сверил через `git stash`: до и после моих правок он одинаковый, если не считать `feedback`, который переснят осознанно. В auth по памяти проекта падающие снимки не трогаю. Тесты S0 и `consent_test` зелёные.
- **Новые тесты:**
  - `ConfirmDialog` с крестиком — 6;
  - `StepProgress` — 2;
  - flow-блок — 20;
  - оболочка — 15: элементы шапки и панели не пересоздаются, прогресс, «назад» стрелкой и системный с введённым, выход с S4.1, невалидный шаг, двойной тап, «назад» во время сохранения, направление slide вперёд и назад, «назад» и сразу «дальше», дело удалено, повтор отправки;
  - ОСП — форма 3, блок 1, вид 2;
  - стена — 1 в situation и 1 в navigation;
  - навигация: системная «назад» между шагами, S4.4 → S4.5 в том же роуте.
- **На устройстве не прогонял ничего** — ни iOS-симулятор, ни Android, ни в каком режиме. **Для тестировщика это блокер:**
  - iOS-симулятор: анкета S4.1 → S4.5 и обратно (slide, прогресс, клавиатура при смене шага), крестик на стене S5, повторный показ S0 после обновления;
  - Android: системная «назад» и predictive back между шагами, с S4.1 — выход.
- **Харнесс не запускался — не нужен:** промпт, валидатор и контракт хода не менялись. ОСП пишется в существующие поля с `x-pii`, контракт не тронут.

## Ревьюверу смотреть особо
- **`_StepSwitcher` в `intake_flow_view.dart`.**
  - Опознание входящего и уходящего тела по `ValueKey(visit)`.
  - `transitionBuilder` пересобирается на каждый build: замыкание новое, и `AnimatedSwitcher` обновляет переходы уходящих тел. На этом держится правильная сторона сдвига.
  - Структура обёрток `IntakeStepActivity → IgnorePointer → Offstage → SlideTransition` должна оставаться одинаковой во всех режимах.
- **`IntakeStepChromeReporter._report` зовётся из `didChangeDependencies`** (`context.read` + `add`). Тесты это покрывают, но место неочевидное.
- **Порядок `StepSaved` и `ChromeChanged(isSaving: false)`** от тела шага. Блок принимает `Saved`, не глядя на `isSaving`, а отчёт ушедшего шага отбрасывает. Сценарий покрыт тестом «отчёт ушедшего шага кнопку не трогает».
- **Уходящее тело при «уменьшить движение»** 250 мс живёт в `Offstage`: его блок жив, но оно неактивно.
- **Потеря свайпа от края между шагами на iOS** — принятый минус, D55.
- **`intakeStepOf` в тестах навигации** определяет шаг по тексту подзаголовка. Если поменяется формат «Анкета · шаг N из 5», хелпер нужно будет поправить.

## Известные ограничения / TODO
- **Версия дисклеймера 2 покажет S0 снова** всем, кто уже принял согласие, включая тестировщиков и демо. Упомянуть в PR.
- **S4.5 «К описанию ситуации»** не показывается, пока нет списка подач: `SubmissionsView._hasSubmissions = false`, followups §9.
- **Тексты-черновики, ⏳ дизайнер:** подписи полей ОСП (Д-75), вид и подпись крестика (Д-76), тайминги `IntakeMotion` и `StepProgress.motion` (Д-74).
- **Регион не собирается** — ⏳ Q44. **Справочник ОСП** — ⏳ Q13, followups §9. Опечатка в названии ОСП попадёт в шапку документа — принято.
- **Файлы `.workflow/tasks/AG-0016/*` не закоммичены** (анализ, план, пакеты вопросов, эти заметки). Закоммитить отдельно, как `[AG-0015] workflow: …`.
