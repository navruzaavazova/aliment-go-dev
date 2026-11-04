# План реализации — AG-0038

Раздел AG-c плана `../AG-0035/02-plan.md`. **Начинать после AG-0036**: `PlanStep.warnings` / `checklist_id` / `links` / `alternatives`, `StepLink`, `PlanAlgorithm.no_action`, `QuestionBank.blocks[].checklists` уже есть.

## Шаги
1. `modules/ui_kit`: бейдж «ПОДАТЬ ДО» тоном primary (макет v2); в `StepCard` — плашка юриста, госпошлина нейтральным `InfoBanner`, чек-лист только для чтения, инструкция с «Открыть сайт», варианты «или»; блок состояния «Действий не требуется»; галерея.
2. `modules/plan`: вид срока по виду шага — в `PlanStepItem` (`domain/entities/plan_screen_data.dart`); `PlanLinks` (интерфейс + реализация по образцу `modules/documents/.../document_links*`) — `StepLink` → адрес; чек-лист — из справочника по `checklist_id`; `PlanNoAction` в `PlanOutcome` — суть модели и «Ситуация изменилась».
3. ARB (`packages/common_base`) — строки по макету; «наш текст» — комментарием со ссылкой на Q72.
4. `docs/design-documentation.md` (S8 «Действий не требуется», содержимое шага), `docs/design.md` (бейдж «ПОДАТЬ ДО», плашки шага).

## Затрагиваемые модули
- `modules/ui_kit` — `StepCard`, бейдж, состояние «Действий не требуется», галерея
- `modules/plan` — вид срока, `PlanLinks`, чек-лист, `PlanNoAction`
- `packages/common_base` — ARB

## Вне scope
- Список блоков, метка, S7 блока — AG-0037.
- Развилка после ответа — AG-0039.
- Блокировка шагов до даты (Q72 (1)), шаблоны документов блоков.

## Риски
- `StepCard` правят и AG-0037 (метка, второе действие), и эта задача — конфликт в ките; согласовать порядок.
- Чек-лист с id вне справочника — шаг без чек-листа, без падения (валидатор описан в AG-0036, кода его нет).

## Критерии готовности
- `fvm dart run melos run analyze` и `fvm dart run melos run test` зелёные.
- Unit: вывод вида срока (`wait` → «ОТВЕТ ДО», иначе «ПОДАТЬ ДО», без отсчёта — относительная строка); `PlanLinks` на каждый `StepLink` и `unknown`; `PlanOutcome` для `no_action`.
- Golden (светлая тема, D48): каждое новое состояние `StepCard` (юрист, госпошлина, чек-лист, «Открыть сайт», «или», «ПОДАТЬ ДО»), «Действий не требуется».
- Widget: S8 «Действий не требуется» и «Ситуация изменилась».
- На устройстве против Mockoon: шаги Э2, Э3 и `no_action`.
