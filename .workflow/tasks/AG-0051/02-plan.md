# План реализации — AG-0051

## Подход
Только клиент: контракт, API, банк и ход модели не меняются. Решения, согласованные на стадии плана:

- **S8.** Список `BlockList` уходит из ленты. После разделов блоков стоит кнопка «Добавить (другой) спецблок», она
  открывает шит `BlockSheet` (новый в ките) со строками не начатых и закрытых блоков.
  - Состав шита считает домен: `PlanBlocks.list` больше не отдаёт блоки «в плане», `PlanBlockState.inPlan` удаляется.
  - `PlanScreenData.blocks` — строки шита. Пусто — кнопки нет. Так сами закрываются случаи «все блоки в плане»,
    «банк не загрузился», «только чтение» и «не «Возбуждено»»: последние два уже отсекает `showList` в `PlanGrouping`.
  - Подпись кнопки — по `data.sections.isNotEmpty`.
- **Шит открывает bloc командой** (`PlanAddBlockTapped` → `PlanShowBlocksCommand`), как шит юриста на S8 и «Действия
  с делом» на S3. Проверка «только чтение» — в одном месте, нажатие покрыто `blocTest`. Не напрямую из view, как
  `HowToSheet`: логика расползается между bloc и view.
- **`BlockList`, `BlockRowState.inPlan` и их ключи ARB удаляются.** Других мест у них нет. «Рекомендуем» (AG-0040)
  будет рисоваться уже в шите. История — в git.
- **S3.** «Факты дела» — `CollapsibleSectionHeader`. Выбор пользователя — `bool?` в `CaseHubState`. Пока выбора нет,
  раскрытие следует за делом: есть план — свёрнуты, нет — раскрыты. Если план появился при тихом перечитывании, а
  пользователь не трогал факты, они свернутся сами — это ожидаемо. Выбор живёт, пока bloc S3 в стеке.
- **Пакет дизайна** — побайтно в новую папку `docs/design/plan-blocks/`. Пакеты в `docs/design/` руками не правят
  (README), поэтому `docs/design/plan/` (AG-0044) остаётся как есть. В README отмечено, какие его места пакет AG-0051
  отменяет. Это расходится с SPEC AG-0051 §10 («поправить `docs/design/plan/SPEC.md` §1») — в пользу правила README.

## Шаги
1. **Кит — `BlockSheet`.** Новый файл `modules/ui_kit/lib/sheets/block_sheet.dart`, по образцу `ActionMenuSheet`
   и `OptionSheet`.
   - Конструктор: `BlockSheet<T extends Object>({title, items, closeSemanticsLabel, onSelected?, onClose?})`.
   - Строка: `BlockSheetItem<T>({value, title, subtitle?, isClosed})`. Из `isClosed` берётся `BlockRowState.closed`
     или `notStarted`.
   - Тело: `SheetFrame` → одна `GlassPanel` → строки `BlockRow` через волосяную линию `outlineVariant` (как сейчас
     в `BlockList`). Без `SectionCaps`, без «Ещё N».
   - `show(context)` → `SheetFrame.show<T>`. Нажата строка — закрыть со значением. Крестик, скрим, «назад» — `null`.
   - Экспорт в `modules/ui_kit/lib/ui_kit.dart`.
   - Галерея `gallery/sections/special_blocks_section.dart`: кадры «не начатые + закрытые» и «длинная причина».
2. **Кит — удаление.**
   - `modules/ui_kit/lib/lists/block_list.dart` и его экспорт.
   - `BlockRowState.inPlan` и его ветка (`StatusPill` «В плане» + `arrowDownward`) в `lists/block_row.dart`.
     В доке `BlockRow`: линии рисует `BlockSheet`, а не `BlockList`.
   - Убрать удалённое из галереи, `test/patterns/special_blocks_test.dart` и `special_blocks_golden_test.dart`.
3. **ARB** (`packages/common_base/lib/localization/app_ru.arb`).
   - Добавить `planAddBlock` «Добавить спецблок» (наш текст, ⏳ Q72) и `planAddAnotherBlock` «Добавить другой
     спецблок» (клиент, чат 24.11). В `@`-описаниях — откуда текст.
   - Удалить `planBlockInPlan`, `kitBlockInPlan`, `kitBlockListMore`, `kitBlockListCollapse`.
   - `fvm dart run melos run l10n`.
   - `planBlocksTitle` «Что ещё можно сделать» остаётся заголовком шита.
4. **Plan — домен.**
   - `modules/plan/lib/domain/plan_blocks.dart`: `list` отдаёт только не начатые и закрытые блоки. Порядок «не начат →
     закрыт», внутри — по `order` банка, сортировка по паре, как сейчас. Обновить док-комментарий.
   - `domain/entities/plan_block_item.dart`: удалить `PlanBlockState.inPlan`, поправить доки. `PlanBlockLink.inPlan`
     остаётся (для «Перейти к блоку»).
   - `domain/entities/plan_screen_data.dart`: док `blocks` — строки шита «Что ещё можно сделать», пусто — кнопки нет.
   - `PlanGrouping` (условие `showList`) и `PlanBlocks.linkOf` не меняются.
5. **Plan — bloc.**
   - `plan_event.dart`: `PlanAddBlockTapped`. Обновить док `PlanBlockTapped`: строка шита — «не начат» или «закрыт».
   - `plan_command.dart`: `PlanShowBlocksCommand(List<PlanBlockItem> items)`.
   - `plan_bloc.dart`:
     - обработчик `PlanAddBlockTapped`: `data == null`, только чтение или `blocks` пуст — ничего, иначе — команда;
     - в `_onBlockTapped` убрать ветку `inPlan`;
     - `_scrollToSection` остаётся для `_onGoToBlockTapped`.
6. **Plan — view** (`modules/plan/lib/presentation/plan_view.dart`).
   - `_PlanContent`: убрать `BlockList`. После цикла `BlockSection`, перед `_SubmissionsEntry`, при
     `data.blocks.isNotEmpty`:
     - `AppButton(variant: secondary, size: md50, leading: AlgIcons.add)`;
     - подпись `planAddAnotherBlock`, если `data.sections` не пуст, иначе `planAddBlock`;
     - нажатие → `PlanAddBlockTapped`.
   - `_NoActionContent`: та же кнопка под `CalmState`, подпись всегда `planAddBlock`.
   - `_onCommand`: `PlanShowBlocksCommand` → `BlockSheet(title: planBlocksTitle, items: …, closeSemanticsLabel:
     kitA11yClose).show(context)`. Строка — `subtitle`: у закрытого `closedReason`, у не начатого `hint`. Вернулся id
     и `mounted` → `add(PlanBlockTapped(id))`.
   - `_blockSubtitle` без `inPlan`. Док-комментарии класса и `_sectionKeys` («Раздел ниже» больше нет).
7. **S3** (`modules/cases/lib/presentation/hub/`).
   - `bloc/case_hub_state.dart`: поле `factsExpanded: bool?` (выбор пользователя; `null` — не выбирал) и
     `isFactsExpanded(CaseHubData data) => factsExpanded ?? data.plan == null`. В `copyWith` — через `ValueWrapper`
     или просто `bool?` без сброса; в `props`.
   - `bloc/case_hub_event.dart`: `CaseHubFactsToggled`.
   - `bloc/case_hub_bloc.dart`: по событию записать `!state.isFactsExpanded(data)`. Тихое перечитывание выбор
     не трогает. Дописать док класса.
   - `case_hub_view.dart`, `_Hub`: `SectionCaps(casesHubFactsCaps)` →
     `CollapsibleSectionHeader(title: casesHubFactsCaps, isExpanded:, onTap: () => onEvent(CaseHubFactsToggled()))`.
     `FactList` и отступ под ним — под `if`. Набор `expanded` подсекций не меняется. Порядок S3 не меняется.
     `_ArchivedHub` не трогаем.
8. **Docs.**
   - `docs/decisions.md` — **D85**, пересмотр D77:
     - список блоков уходит из ленты S8 за кнопку и шит `BlockSheet`, «Раздел ниже» убран;
     - кнопка на П9 при «Возбуждено»;
     - когда кнопки нет;
     - S3: факты сворачиваются, правило по умолчанию, сколько живёт выбор;
     - `BlockList` и `inPlan` удалены из кита.
     В D77 — отметка «пересмотрено D85».
   - `docs/design-documentation.md`: строки S8 (кнопка, шит, П9) и S3 (свёртка фактов).
   - `docs/design.md`: строку `BlockList` убрать, `BlockSheet` добавить, у `BlockRow` убрать `inPlan`.
   - `docs/design/plan-blocks/`: побайтно `SPEC.md`, `screens.html` (из `AG-0051 Экраны.dc.html`) и `support.js` из
     `.workflow/design/project/tasks/AG-0051/`. Строка в таблице «Пакеты модулей» `docs/design/README.md`: пакет
     отменяет §1 п. 3, «Раздел ниже» в §2 и §6 пакета `plan/`.
   - `docs/open-questions.md`, Q72: «Добавить спецблок» без «другой» и слово «спецблок» на кнопке — на согласование.
   - `CLAUDE.md`: строка AG-0051 в перечне задач, D85 в списке решений (D1–D85).
9. **Тесты.**
   - `modules/plan/test/domain/plan_blocks_test.dart`: в списке нет блоков с шагами, порядок «не начат → закрыт»,
     `showList: false` — пусто, все в плане — пусто.
   - `modules/plan/test/presentation/plan_bloc_test.dart`:
     - удалить «в плане — раздел раскрыт, прокрутка»;
     - добавить `PlanAddBlockTapped` → `PlanShowBlocksCommand` с составом;
     - только чтение, пустые `blocks`, нет данных — ничего.
     - Тесты «не начат» и «закрыт» через `PlanBlockTapped` — без изменений.
   - `modules/plan/test/presentation/plan_blocks_view_test.dart` переписать:
     - кнопка после последнего раздела и перед «Мои подачи»;
     - «Добавить другой спецблок» при разделах, «Добавить спецблок» без разделов;
     - шит: заголовок, состав (нет блоков «в плане»), порядок «не начат → закрыт»;
     - нажатие на не начатый → `router.blocks` `(id, false)`, на закрытый → `(id, true)`, крестик → пусто;
     - кнопки нет при «Не возбуждено», завершённом деле, все блоки в плане, `bank: null`.
     - Тесты «Раздел ниже» удалить. «Перейти к блоку» в блок в плане (прокрутка без лишнего касания) — оставить.
     - Снимок `plan_blocks.png` — кнопка вместо списка. Новый снимок `plan_blocks_sheet.png` — открытый шит.
   - `plan_view_test.dart`: П9 при «Возбуждено» — кнопка «Добавить спецблок» и шит. Без статуса и в архиве —
     без кнопки.
   - `plan_step_details_view_test.dart:155`: `find.byType(BlockList)` → нет кнопки «Добавить …».
   - `plan_golden_test.dart`: перепроверить `plan_sections*.png` и `plan_no_action.png`, обновить только изменившиеся.
   - Кит: widget-тест `BlockSheet` (строки, нажатие → значение, крестик → `null`, у закрытого «Пройти заново»), снимок
     в `special_blocks_golden_test.dart`.
   - `modules/cases/test/presentation/case_hub_bloc_test.dart`:
     - по умолчанию свёрнуты при плане и раскрыты в черновике;
     - `CaseHubFactsToggled` переключает;
     - выбор переживает `CaseHubRefreshed`.
   - `case_hub_view_test.dart`:
     - при плане факты свёрнуты, «Открыть план» видна;
     - нажатие на заголовок раскрывает;
     - черновик — раскрыты.
     - В тестах «факт раскрывается», «Не возбуждено», «Окончено» (стр. 161, 172, 199) — сначала раскрыть факты.
     - Перепроверить снимки `s3_menu*.png`.
10. **Проверка.**
    - `fvm dart run melos run analyze` и `fvm dart run melos run test` зелёные.
    - На устройстве против Mockoon:
      - демо-дело `blk-*`: S8 начинается с раздела, кнопка «Добавить другой спецблок» → шит → блок → S7 → ход →
        новый раздел;
      - дело с основными шагами без разделов: «Добавить спецблок»;
      - П9;
      - завершённое дело и S8 в архиве — без кнопки;
      - S3: факты свёрнуты → раскрыть → S8 → назад — раскрыты; новый вход с S2 — снова свёрнуты.

## Затрагиваемые модули и файлы
- `modules/ui_kit`:
  - `lib/sheets/block_sheet.dart` (новый), `lib/lists/block_row.dart`, `lib/lists/block_list.dart` (удалить),
    `lib/ui_kit.dart`, `lib/gallery/sections/special_blocks_section.dart`;
  - `test/patterns/special_blocks_test.dart`, `special_blocks_golden_test.dart` + снимки.
- `packages/common_base`: `lib/localization/app_ru.arb` + сгенерированная локализация.
- `modules/plan`:
  - `lib/domain/plan_blocks.dart`, `lib/domain/entities/plan_block_item.dart`,
    `lib/domain/entities/plan_screen_data.dart`;
  - `lib/presentation/bloc/plan_bloc.dart`, `plan_event.dart`, `plan_command.dart`;
  - `lib/presentation/plan_view.dart`;
  - тесты `test/domain/plan_blocks_test.dart`, `test/presentation/plan_bloc_test.dart`, `plan_blocks_view_test.dart`,
    `plan_view_test.dart`, `plan_step_details_view_test.dart`, `plan_golden_test.dart` + снимки.
- `modules/cases`:
  - `lib/presentation/hub/bloc/case_hub_state.dart`, `case_hub_event.dart`, `case_hub_bloc.dart`,
    `lib/presentation/hub/case_hub_view.dart`;
  - тесты `test/presentation/case_hub_bloc_test.dart`, `case_hub_view_test.dart` + снимки.
- Docs:
  - `docs/decisions.md`, `docs/design-documentation.md`, `docs/design.md`, `docs/open-questions.md`;
  - `docs/design/README.md`, `docs/design/plan-blocks/` (новая), `CLAUDE.md`.

## Вне scope
- Подсказки о подаче на S8 (текст о сроке ответа, 13 рабочих дней) и долги мока — AG-0053.
- Содержательные правки блоков 5.35.1, 157 УК, Ареста, Иска — AG-0054.
- Демо «один должник — одно дело» — отложено, витрина 13 дел (AG-0050).
- Строка «рекомендуем» в шите — AG-0040.
- Контракт, API, моки Mockoon, банк вопросов, ход модели.
- Вариант Б кнопки (строка-карточка, `#trigger`) — не делаем.

## Риски и запасные варианты
- **Дрейф goldens кита.** Снимки auth и ui_kit дрейфуют, их не трогаем. Обновлять только `special_blocks` и новые
  снимки, точечно (`--update-goldens --plain-name '…'`). Общий `--update-goldens` по пакету не запускать. Снимки
  plan и cases — тоже только изменившиеся, с просмотром диффа.
- **Тесты прокрутки AG-0044 держались на двух входах** («Раздел ниже» и «Перейти к блоку»). Остаётся один.
  Ветка `_scrollTo` с `ensureVisualUpdate` по-прежнему покрыта тестом «Перейти к блоку» в блок в плане — его не
  удалять.
- **Подписи на согласовании** (⏳ Q72): «Добавить спецблок» и само слово «спецблок». Клиент может попросить другое —
  меняется только ARB.
- **Блоки труднее найти за кнопкой**, особенно в деле без разделов. Это принято в анализе: решение клиента,
  наблюдаем по обратной связи.
- **Клиент увидит изменения** только после передеплоя Render и новой сборки (AG-0052 смержен, банк на месте).

## Критерии готовности
- На S8 списка блоков нет ни в одном состоянии.
- Кнопка показывается ровно по SPEC AG-0051 §2 и §7:
  - подпись по разделам;
  - есть при «Возбуждено», не только чтение и непустом шите;
  - нет в архиве, у завершённого дела, на S8-stop, при «Не возбуждено» / «Окончено», когда все блоки в плане
    и когда банк не загрузился.
- Шит:
  - не начатые → закрытые, без блоков «в плане»;
  - нажатие ведёт в S7 блока (закрытый — «Пройти заново»);
  - закрытие шита — без действия.
- П9 при «Возбуждено» с кнопкой «Добавить спецблок».
- «Перейти к блоку» в шаге работает как раньше.
- S3:
  - при плане (в том числе устаревшем) факты свёрнуты, «Открыть план» в первом экране;
  - без плана факты раскрыты;
  - выбор переживает возврат с S8, S5, S10 и тихое перечитывание;
  - новый вход с S2 — по умолчанию.
- `BlockSheet` в ките с галереей, тестом и снимком; `BlockList` и `BlockRowState.inPlan` удалены, ARB без висящих
  ключей.
- `melos run analyze` (вместе с `analyze:l10n`, `analyze:ui`) и `melos run test` зелёные; каждое новое состояние S8,
  шита и S3 — с widget-тестом или снимком.
- D85, `design-documentation.md`, `design.md`, Q72, README пакетов, `docs/design/plan-blocks/` и CLAUDE.md обновлены.
