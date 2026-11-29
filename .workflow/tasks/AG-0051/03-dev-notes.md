# Заметки разработки — AG-0051

Ветка `feature/AG-0051`, не запушена. Коммиты задачи (поверх `eacd801` — анализ):

| Коммит | Что |
|---|---|
| `bf0535e` | `workflow:` — итоги стадий 01b и 02 (`task.md`, `01b-design.md`, `02-plan.md`) |
| `ea0fed5` | `ui_kit` + ARB — `BlockSheet`, удалены `BlockList` и `BlockRowState.inPlan`, галерея, тесты, снимок `special_blocks.png`; ARB `planAddBlock`, `planAddAnotherBlock`, удалены 4 ключа |
| `64fa865` | `plan` — шит в домене (`PlanBlocks.list` без блоков «в плане»), `PlanAddBlockTapped` → `PlanShowBlocksCommand`, кнопка на S8 и П9, тесты, снимки |
| `5c7919d` | `cases` — «Факты дела» на S3 сворачиваются, тесты, снимки `s3_menu*` |
| `83352e5` | `docs` — D85, D77 «пересмотрено», design-documentation (S7, S8, П9, S3), design.md, Q72 (16), `docs/design/plan-blocks/`, README пакетов, CLAUDE.md |
| `897bd25` | `cases` — свёртка фактов отдельным методом (метрика сложности `_onEvent`) |

## Что сделано
- **Шаг 1. Кит — `BlockSheet`** (`modules/ui_kit/lib/sheets/block_sheet.dart`) по образцу `OptionSheet` / `ActionMenuSheet`:
  `BlockSheet<T>({title, items, closeSemanticsLabel, onSelected?, onClose?})`, строка `BlockSheetItem<T>({value, title,
  subtitle?, isClosed})` → `BlockRowState.closed` / `notStarted`. Тело — `SheetFrame` → одна `GlassPanel` (без размытия,
  как в `ActionMenuSheet`: подложка листа непрозрачная) → `BlockRow` через волосяную линию `outlineVariant` (1 px, как
  было в `BlockList`). `show(context)` → `SheetFrame.show<T>`: строка — значение, крестик / скрим / «назад» — `null`.
  Экспорт в `ui_kit.dart`. Галерея: «не начатые → закрытые» и «конец списка с длинной причиной» (тексты — банк v4).
- **Шаг 2. Кит — удаление.** `lists/block_list.dart` и экспорт; `BlockRowState.inPlan` и его ветка (пилюля «В плане»
  и `arrowDownward`; иконка в `AlgIcons` осталась). Док `BlockRow`: линии рисует `BlockSheet`. Тесты `BlockList` убраны,
  тест `BlockRow` — «не начат — шеврон; закрыт — «Пройти заново»».
- **Шаг 3. ARB.** `planAddBlock` «Добавить спецблок» (наш текст, ⏳ Q72), `planAddAnotherBlock` «Добавить другой
  спецблок» (клиент, чат 24.11); удалены `planBlockInPlan`, `kitBlockInPlan`, `kitBlockListMore`,
  `kitBlockListCollapse`. `planBlocksTitle` — заголовок шита (описание обновлено). `melos run l10n`.
- **Шаг 4. Домен plan.** `PlanBlocks.list` отдаёт только блоки без шагов в плане: «не начат» → «закрыт», внутри —
  по `order` банка (сортировка по паре, как была). `PlanBlockState.inPlan` удалён; `PlanBlockLink.inPlan` остался
  («Перейти к блоку»). Доки `PlanScreenData.blocks` (строки шита, пусто — кнопки нет). `PlanGrouping` и `linkOf` —
  без изменений.
- **Шаг 5. Bloc.** `PlanAddBlockTapped` → `PlanShowBlocksCommand(items)`; нет данных, только чтение или пустой шит —
  ничего. В `_onBlockTapped` ветки `inPlan` нет: строка «в плане» в шит не попадает, `PlanBlockTapped` по блоку
  в плане — ничего. `_scrollToSection` остался для «Перейти к блоку». Доки класса, событий, `PlanScrollToBlockCommand`.
- **Шаг 6. Вид S8.** `BlockList` убран; после разделов, перед «Мои подачи», при `data.blocks.isNotEmpty` —
  `_AddBlockButton` (`AppButton secondary md50`, `leading: AlgIcons.add`), подпись по `data.sections.isNotEmpty`.
  П9 (`_NoActionContent`) — та же кнопка под `CalmState`, подпись всегда «Добавить спецблок». `_onCommand`:
  `PlanShowBlocksCommand` → `BlockSheet<String>(title: planBlocksTitle, …, closeSemanticsLabel: kitA11yClose)`,
  подпись строки — `closedReason` / `hint`; вернулся id и `mounted` → `PlanBlockTapped(id)`.
- **Шаг 7. S3.** `CaseHubState.factsExpanded: bool?` + `isFactsExpanded(data) => factsExpanded ?? data.plan == null`
  (в `copyWith` — `?? this`, сброса нет: новый вход — новый bloc), в `props`. Событие `CaseHubFactsToggled`,
  обработчик пишет `!isFactsExpanded(data)`; тихое перечитывание выбор не трогает. В `_Hub` — `CollapsibleSectionHeader`
  вместо `SectionCaps`, `FactList` под `if`. `_ArchivedHub` не тронут.
- **Шаг 8. Docs.** D85 (пересмотр D77), отметка в D77; design-documentation — S7 (вход «из строки шита»), S8 (первая
  фраза, спецблоки, порядок AG-0044, «Перейти к блоку», новый абзац AG-0051), П9, S3; design.md — `BlockRow` без
  `inPlan`, `BlockSheet<T>` вместо `BlockList`; `docs/design/plan-blocks/` — `SPEC.md`, `screens.html`, `support.js`
  побайтно (`cmp` — совпадают); строка в «Пакеты модулей» с тем, что пакет отменяет в `plan/`; Q72 (16); CLAUDE.md —
  строка AG-0051, D1–D85.
- **Шаг 9. Тесты** — по плану, см. «Проверка».

## Отклонения от плана
| Пункт плана | Что сделано вместо | Почему |
|---|---|---|
| П9 при «Возбуждено» — тесты в `plan_view_test.dart` | В группе П9 `plan_step_details_view_test.dart` | Все тесты П9 живут там; `PlanHarness.noAction` получил `facts` и `bank` |
| Удалить тест «в плане — раздел раскрыт, прокрутка» и blocTest «свёрнутый раздел раскрывается до прокрутки» | Первый удалён; blocTest переведён на `PlanGoToBlockTapped` в блок в плане | Раскрытие раздела до прокрутки осталось у «Перейти к блоку» — покрытие не терять |
| Снимок кита — «в `special_blocks_golden_test.dart`» | Отдельного снимка нет: два кадра `BlockSheet` — в галерее, снимок секции `special_blocks.png` обновлён | Снимок секции и есть снимок этого файла; отдельный дублировал бы галерею |
| `case_hub_view_test`: «при плане «Открыть план» видна» | Проверка на экране 402 × 874 (`pumpHub(size:)`, новый параметр харнесса) | На стандартных 1400 px тест прошёл бы и без свёртки |
| — | `CaseHubBloc._toggleFacts` — отдельный метод | `_onEvent` уже выше порога DCL по сложности (19), чтобы не росла на 2 |

## Ключевые решения
- **Пустой шит ⇔ нет кнопки** — одно правило вместо перечня. «Не возбуждено» / «Окончено», архив и завершённое дело уже
  отсекает `showList` в `PlanGrouping`; «все блоки в плане» и «банк не загрузился» дают пустой список сами. S8-stop —
  отдельный `_StopContent`, кнопки там нет по построению.
- **Шит — через команду bloc**, а не напрямую из вида: проверка «только чтение / пусто / нет данных» в одном месте
  и покрыта `blocTest`. Выбор строки возвращается обычным `PlanBlockTapped`, путь S7 блока не менялся.
- **`BlockSheet<T>` generic** по образцу `OptionSheet` / `ActionMenuSheet`; экран передаёт `String` (`block_id`).
- **S3:** правило по умолчанию — `data.plan == null`, то есть ровно «есть карточка «Текущий план»». Дело «план есть
  + идёт разбор» — свёрнуты (карточка плана есть), по SPEC §6.
- **Отступы S3:** у `CollapsibleSectionHeader` своя тач-зона 48, поэтому `titleGapTop` под заголовком — только когда
  факты раскрыты (как `margin-top: -4px` у списка в макете); свёрнутые — `screenGap` до «ИСТОРИИ».

## Затронутые файлы
- `modules/ui_kit`: `lib/sheets/block_sheet.dart` (новый), `lib/lists/block_row.dart`, `lib/lists/block_list.dart`
  (удалён), `lib/ui_kit.dart`, `lib/gallery/sections/special_blocks_section.dart`; `test/sheets/block_sheet_test.dart`
  (новый), `test/patterns/special_blocks_test.dart`, `special_blocks_golden_test.dart`, `goldens/special_blocks.png`.
- `packages/common_base`: `lib/localization/app_ru.arb`, сгенерированная локализация.
- `modules/plan`: `lib/domain/plan_blocks.dart`, `entities/plan_block_item.dart`, `entities/plan_screen_data.dart`,
  `lib/presentation/bloc/plan_bloc.dart`, `plan_event.dart`, `plan_command.dart`, `lib/presentation/plan_view.dart`;
  тесты `domain/plan_blocks_test.dart`, `presentation/plan_bloc_test.dart`, `plan_blocks_view_test.dart` (переписан),
  `plan_step_details_view_test.dart`, `support/plan_harness.dart`; снимки `plan_blocks.png`, `plan_blocks_sheet.png`
  (новый), `plan_sections.png`, `plan_sections_overdue.png`.
- `modules/cases`: `lib/presentation/hub/bloc/case_hub_state.dart`, `case_hub_event.dart`, `case_hub_bloc.dart`,
  `lib/presentation/hub/case_hub_view.dart`; тесты `case_hub_bloc_test.dart`, `case_hub_view_test.dart`,
  `support/cases_harness.dart`; снимки `s3_menu.png`, `s3_menu_analyzing.png`.
- Docs: `docs/decisions.md`, `docs/design-documentation.md`, `docs/design.md`, `docs/open-questions.md`,
  `docs/design/README.md`, `docs/design/plan-blocks/` (новая), `CLAUDE.md`.

## Проверка
- `fvm dart run melos run analyze` — зелёный (exit 0): analyzer, DCL, bloc_lint, `analyze:l10n` (генерация совпадает
  с ARB), `analyze:ui` (898 файлов, хардкода нет). Метрики DCL — прежние предупреждения; `CaseHubBloc._onEvent` —
  сложность 20 (было 19, +1 за новый `case`).
- `fvm dart run melos run test` — exit 1 **только из-за заранее падающих снимков `auth` и `ui_kit`**:
  - чистый Dart: `core_contracts` +30, `network` +83, `alimony_core` +146 — зелёные;
  - Flutter: `app_update` +15, `history` +71, `common_base` +105, `debug_service` +76, `case_data` +240,
    `documents` +120, **`cases` +241** (было 232), `reference` +84, `profile` +60, `tokens` +51, `situation` +122,
    `submissions` +66, **`plan` +401** (было 389), `navigation` +129, `turn` +240, `intake` +823 — зелёные;
  - **`ui_kit` +452 −19** (было +449 −19): 19 падений — те же снимки, что до задачи (сверено по именам с прогоном
    на `eacd801`: «Блоки каркаса», «Кнопки», «Списки», «Навигация», «Обратная связь», «Тема», «Статусы»,
    `SubmissionCard`, «шрифты и иконки поднимаются в тестах»); свои — `block_sheet_test` (6) и `special_blocks*` зелёные;
  - **`auth` +283 −27**: 27 снимков S1.1–S1.5 — те же, что на `eacd801` (прогон `auth` с `ui_kit` и `common_base`
    до задачи, список совпал); `auth` в задаче не тронут;
  - приложение (`fvm flutter test` в корне; цепочка `melos run test` до него не доходит из-за `&&`) — +49, зелёное.
- На устройстве: **не прогонялось** — в этой сессии нет устройства и Mockoon. Для тестировщика это блокер; сценарии
  (шаг 10 плана), против Mockoon:
  - демо-дело `blk-*`: S8 начинается с резюме и раздела, внизу «Добавить другой спецблок» → шит → блок → S7 → ход →
    новый раздел; шит снова открывается без этого блока;
  - дело с основными шагами без разделов: «Добавить спецблок» после последнего шага;
  - П9 при «Возбуждено»: кнопка под сутью, над липкой «Ситуация изменилась»;
  - завершённое дело и S8 в архиве (с S10) — без кнопки; «Не возбуждено» / «Окончено» — без кнопки;
  - шит: длинный список прокручивается, крестик / скрим / свайп / «назад» — без действия; закрытый блок — S7 «Пройти
    заново»;
  - «Перейти к блоку» в шаге — как раньше (блок в плане — раскрыть и прокрутить);
  - S3: при плане факты свёрнуты, «Открыть план» в первом экране → раскрыть → S8 → назад — раскрыты; новый вход
    с S2 — снова свёрнуты; черновик / идёт разбор без плана — раскрыты.
- Харнесс: не нужен — промпт, валидатор и контракт не тронуты.

## Ревьюверу смотреть особо
- `PlanBlocks.list` — блоки «в плане» исключаются по шагам с `block_id` (как раньше определялось «в плане»), а не по
  `Plan.blocks`: блок «закрыт» в `Plan.blocks`, но с шагами — раздел, в шит не идёт (тест есть).
- `_PlanViewState._showBlocks`: `await` шита, затем `mounted` → `add(PlanBlockTapped)`. Экран закрыли с открытым
  шитом — ничего.
- `CaseHubState.copyWith(factsExpanded:)` не умеет вернуть `null` — намеренно: выбор живёт до конца жизни bloc.
- Снимки обновлены точечно (`--update-goldens --plain-name`), PNG просмотрены: ui_kit `special_blocks.png`; plan
  `plan_blocks.png`, `plan_blocks_sheet.png` (новый), `plan_sections.png`, `plan_sections_overdue.png`; cases
  `s3_menu.png`, `s3_menu_analyzing.png`. `plan_sections_archive`, `plan_no_action`, `plan_step_details`,
  `plan_step_help`, `plan_admin_claim` не изменились.

## Известные ограничения / TODO
- Подписи «Добавить спецблок» и слово «спецблок» — на согласовании клиенту (⏳ Q72 (16)), меняется только ARB.
- Строка «рекомендуем» (AG-0040) — теперь в шите, планировщику AG-0040.
- `docs/design/plan/SPEC.md` (AG-0044) не правился — пакеты руками не правят; что отменено — в `docs/design/README.md`.
- Клиент увидит изменения только после передеплоя Render и новой сборки.

## Исправления по ревью/тестам (итерация 1)
По `04-review.md`: одно важное и два незначительных замечания, код продакшена не менялся.

- **Тесты-циклы → отдельные `testWidgets`** (важное). Повторный `pumpWidget` в одном тесте не пересоздаёт
  `DiScopeWidget` / `BlocProvider`, поэтому цикл проверял только первый случай. Теперь каждый случай — свой тест:
  - `plan_blocks_view_test`: «Не возбуждено» и «Окончено» — два теста;
  - `plan_step_details_view_test`: П9 «статуса нет», «Окончено», «дело завершено», «прежняя версия» — четыре теста
    с общим помощником `expectNoAddBlock`; у прежней версии теперь ещё `PlanHarness.archiveTarget`, как в соседнем
    тесте архива; помощник проверяет, что на экране П9 («Действий не требуется»), — без этого тест мог бы пройти
    на пустом экране;
  - `case_hub_view_test`: «черновик», «идёт разбор», «stop» без плана — три теста с помощником `expectExpanded`
    (ещё и `isExpanded` у `CollapsibleSectionHeader`, плюс маркер состояния: «Идёт разбор», «Разбор остановлен»).
- **Как убедился, что каждый случай ловится** — мутации продакшена по одной (скрипт в scratchpad, файл всегда
  откатывался через `git checkout`, итоговый diff по `lib/` пуст):

  | Мутация | Какие тесты упали (только настоящие `TestFailure`) |
  |---|---|
  | `PlanGrouping` `showList`: `status == active` → `status != notOpened` | S8 «Окончено»; П9 «статуса нет», «Окончено» |
  | `showList` без `archivedAt == null` | S8 «дело завершено»; П9 «дело завершено» |
  | `showList` без `archive == null` | S8 «в архиве»; П9 «прежняя версия» |
  | `CaseHubState.isFactsExpanded`: `… && !data.isProcessing` | S3 «идёт разбор» |
  | `isFactsExpanded`: `… && kind != stop` | S3 «stop» |
  | `isFactsExpanded`: `… && kind != draft` | S3 «черновик» (и прежний «черновик — «Плана пока нет»») |

  Контраст на старых тестах из HEAD: мутация `!= notOpened` — S8-цикл прошёл («Окончено» не ловился), П9-цикл упал
  только на первом случае; мутация `!isProcessing` — S3-цикл прошёл целиком.
  Побочное наблюдение: если виджет-тест S8 падает, следующий тест файла падает каскадом
  (`Scope "PlanTestDiModule" is not launched` в `dispose` старого дерева после `resetLaunchedScopes` в `setUp`).
  На зелёном прогоне не проявляется, в задаче не трогал.
- **D85** (незначительное): «первые четыре случая уже отсекает `showList`» → архив, завершённое дело, «Не возбуждено»
  и «Окончено» отсекает `showList`; S8-stop — отдельный экран (`_StopContent` без `PlanScreenData`).
- **`CollapsibleSectionHeader`** (незначительное): «Факты дела» на S3 без счётчика (AG-0051, D85) — в колонке «Где»
  строки `CaseCard` в `docs/design.md` и в док-комментарии виджета.
- Проверка:
  - `fvm dart run melos run analyze` — exit 0: analyzer — No issues found; DCL — предупреждения метрик прежние (`CaseHubBloc._onEvent` — 20, как в ревью); `bloc lint` — 0 issues; `analyze:l10n` — генерация совпадает с ARB; `analyze:ui` — 898 файлов чисто;
  - `fvm flutter test`: `modules/plan` — +405 (было +401: +1 S8, +3 П9), `modules/cases` — +243 (было +241),
    `modules/ui_kit` — +452 −19 (те же 19 чужих снимков, что в ревью). Снимки не обновлялись.
  - Мутационные прогоны — с `--no-pub`: `pub get` один раз повис на сети к pub.dev.
  - На устройстве не проверялось — блокер тестировщику остаётся (сценарии — в «Тестировщику» `04-review.md`).
