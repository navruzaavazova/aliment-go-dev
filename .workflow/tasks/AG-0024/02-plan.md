# План реализации — AG-0024

## Подход
Доращиваем существующий шаг S4.4. Новое ядро не пишем, архитектуру не меняем: черновик `EnforcementDraft`, форма `EnforcementForm`, вид и `FactsPatchMapper` получают новые поля. Скрытые ответы чистятся существующим механизмом D47: `withStatus` дополняем, а для ветки постановления о расчёте заводим такой же `withCalcOrder`. Сумма долга становится обязательной через существующий `IntakeInput.amountError(whenEmpty:)`.

- **Контракт.** Добавляется одно новое поле — `debt.calc_requested`. `contract_version` не поднимаем: по D44, пока нет `contract/`, схема правится на месте. Так же сделано в D59, D61 и D63. Изменение — правка схемы `facts` в `openapi.yaml`, запись в D64 и отдельный коммит `contract:`. Остальные поля в схеме уже есть, но в моделях ядра их нет: в `Enforcement` не хватает `region` и `inFsspDatabase`, в `Debt` — `period` и `calcDate`. Их добавляем вместе с моделью `Period`.
- **Список регионов — константа `RuRegions` в `alimony_core`.** Это чистый Dart по образцу календаря из D54. Связку «код → название» позже понадобится S9, плану и бэкенду, а из `intake` её пришлось бы выносить. Коды — ФНС: Москва `77`, Санкт-Петербург `78`, Севастополь `92`, ДНР `93`, ЛНР `94`, Запорожская `90`, Херсонская `95`. Байконур не включаем: он не субъект. Состав и коды подтверждаем у клиента.
- **Выбор региона — отдельный экран поверх анкеты**, по образцу каталога S4.5a (D60). Свой блок с поиском, `SearchField`, пустая выдача со сбросом поиска. Вход — `IntakeFlowRouter.pickRegion`, роут и реализация роутера — в `navigation`. В поле S4.4 — `PickerField` с крестиком сброса: регион необязателен, и выбранный нужно уметь снять.
- **Ответы да/нет** (`in_fssp_database`, `calc_requested`) используют существующий `YesNoUnknown`, но `unknown` интерфейс не предлагает. Заводить отдельный enum ради двух полей не стоит, а схема `calc_requested` (`yes | no | null`) так не нарушается.
- **Период.** Для неполного периода выбрали вариант А — ошибку у поля:
  - «по» без «с» → ошибка у «с»;
  - «с» без «по» при выключенном «по сегодня» → ошибка у «по».
  - Тексты ошибок — черновики в ARB.

  В макете «по сегодня» — `AppSwitch` из Olamiz DS. В ките его нет, переносим в `ui_kit`.

Отвергнуто:
- регионы в `intake` — придётся выносить при втором потребителе;
- шит вместо экрана — длинный список с поиском уже решён экраном в S4.5a;
- молча отбрасывать неполный период — человек не узнает, что ввод потерян.

## Шаги
1. **Контракт** — отдельный коммит `[AG-0024] contract: debt.calc_requested`.
   - `docs/api/openapi.yaml`, схема `facts.debt`: `calc_requested: { type: [string, 'null'], enum: ['yes', 'no', null], x-pii: false }`.
   - `docs/decisions.md`, D64: строка «Контракт» — новое поле `debt.calc_requested`, без `contract_version` по D44.
   - `docs/architecture.md` §7.2: у полей S4.4 снять пометку «проект AG-0024».
2. **Ядро `alimony_core`.**
   - `models/period.dart`: `Period { DateTime from; DateTime? to }`, даты через `DateOnlyJson`; `to: null` — по сегодня.
   - `Enforcement` + `region` (`String?`), `inFsspDatabase` (`YesNoUnknown?`, `unknownEnumValue`).
   - `Debt` + `period`, `calcDate`, `calcRequested`.
   - `domain/ru_regions.dart`: `RuRegion { code, name }`, `RuRegions.all` (89 субъектов в порядке Конституции, ст. 65), `byCode(String)`, `search(String query)` — без учёта регистра, `ё/е`, по подстроке названия и по началу кода.
   - Экспорт из `alimony_core.dart`, регенерация `*.g.dart`.
   - Тесты: JSON `Period`, `Enforcement` и `Debt` (новые поля, старый JSON без ключей читается); `RuRegions` — 89 записей, коды уникальны, `byCode('77')`, поиск по названию, коду, `ё`, пустой запрос.
3. **Кит `ui_kit`.**
   - `PickerField` + необязательный `onClear`. Если он задан и значение есть — справа крестик (`AlgIcons.close`, зона ≥ `minTouch`) вместо `expand_more`; нажатие на поле по-прежнему открывает выбор.
   - Перенос `AppSwitch` из Olamiz DS в `controls/` под темой `Alg*`.
   - Если в `AlgIcons` нет иконки `map` — добавить.
   - Галерея кита, golden-снимки `PickerField` с крестиком и `AppSwitch` (вкл., выкл., недоступен).
4. **Черновик `intake`** — `domain/entities/enforcement_draft.dart`.
   - Новые поля: `region`, `inFsspDatabase`, `debtPeriodFrom`, `debtPeriodTo`, `debtPeriodToToday` (bool), `calcDate`, `calcRequested`.
   - `withStatus`: при «не возбуждено» `inFsspDatabase = null`.
   - `withCalcOrder(YesNoUnknown)`: «да» → `calcRequested = null`; «нет» / «не знаю» → `calcDate = null`.
   - Старые черновики без ключей читаются, тест есть.
5. **Форма** — `presentation/enforcement/enforcement_form.dart`.
   - Поля `EnforcementField`: `debtPeriodFrom`, `debtPeriodTo`, `calcDate`; состояние: `region`, `inFsspDatabase`, `isPeriodToToday`, `calcRequested`.
   - Методы: `withRegion(String?)`, `withFsspChecked(YesNoUnknown)`, `withPeriodToToday(bool)` (включили — «по» стирается), `withCalcRequested(YesNoUnknown)`; `withStatus` и `withCalcOrder` чистят скрытое.
   - Геттеры видимости: `showsFsspCheck`, `showsCalcDate`, `showsCalcRequested`.
   - `validate`: сумма — `amountError(whenEmpty: IntakeError.debtAmountRequired)`; даты периода и `calcDate` — `IntakeInput.dateError`; правила периода из варианта А, плюс «с» ≤ «по».
   - `toDraft` / `fromDraft`.
   - `IntakeError` + `debtAmountRequired`, `periodFromMissing`, `periodToMissing`, `periodOrder`, тексты в `intake_error_text.dart`.
6. **Маппер** — `data/mapper/facts_patch_mapper.dart`, `_enforcement`.
   - `enforcement.region`, `enforcement.in_fssp_database`.
   - `debt.period` — `{from, to}` или `null`.
   - `debt.calc_date`, `debt.calc_requested`.
   - На пройденном шаге скрытое уходит `null` явно (D44).
7. **Блок и вид S4.4** — `enforcement_bloc.dart`, `enforcement_event.dart`, `enforcement_view.dart`.
   - События: регион выбран или сброшен, ФССП, «по сегодня», ответ о расчёте.
   - Вид:
     - «Проверяли на сайте ФССП?» — `IntakeChoiceChips` да/нет в блоке производства, при `showsFsspCheck`; ссылки на базу нет.
     - Регион — `PickerField` (`map`, название и код) первым полем блока ОСП, `onClear` → сброс; нажатие → `router.pickRegion(currentCode:)`.
     - Сумма, затем период: две `DateField` и строка «По сегодня» с `AppSwitch`, при включённом «по» недоступно.
     - После вопроса о постановлении: `DateField` даты или чипсы да/нет «запрашивали помесячный расчёт».
   - Прокрутка к первой ошибке — существующий `IntakeScrollToFieldCommand`.
8. **Экран выбора региона** — `modules/intake/lib/presentation/region_picker/`.
   - Блок: `query` → `RuRegions.search`; без юзкейса и data — данные статические.
   - `region_picker_screen.dart`, `region_picker_view.dart`, `router/region_picker_router.dart` (`pick(context, code)`, `close(context)`).
   - Вид: `SearchField`, список строк «название + код», отметка у текущего; `EmptyState` «ничего не нашлось» с кнопкой сброса поиска, как в S4.5a.
   - Если для блока нужен DI-модуль — по образцу `document_picker`.
9. **Навигация** — `modules/navigation`.
   - `IntakeFlowRouter.pickRegion(BuildContext, {String? currentCode}) → Future<String?>`; `null` — ушли «назад».
   - `RegionPickerRoute` и врапер экрана; `RegionPickerRouterImpl` возвращает код через `maybePop`.
   - Реализация в `intake_flow_router_impl.dart`, регистрация в графе, `build_runner`.
10. **Строки** — `packages/common_base/lib/localization/app_ru.arb`.
    - Подписи, подсказки, ошибки S4.4 и экрана региона.
    - Тексты клиента (вопросы) — как в ТЗ. Черновые помечаем `@…` описанием «черновик, Q55». Ошибка суммы — «Укажите сумму, можно примерную».
    - Регенерация локализации.
11. **Тесты `intake`.**
    - `enforcement_form_test`: видимость по статусу и ответу о расчёте; сброс скрытых значений; обязательная сумма; правила периода; включение «по сегодня» стирает «по».
    - `facts_patch_mapper_test`: новые ключи, скрытое — `null`, период `to: null`.
    - `enforcement_bloc_test`: новые события, «Дальше» с пустой суммой → ошибка и прокрутка.
    - `enforcement_view_test`: открытие выбора региона, крестик.
    - `region_picker_bloc_test` и `region_picker_view_test`.
    - Draft JSON: старый черновик читается.
    - Golden-снимки (светлая тема, D48): S4.4 возбуждено + постановление «да» + «по сегодня»; окончено + «нет» → «запрашивали»; не возбуждено + регион не выбран; ошибка суммы; выбор региона — список, поиск, пусто.
12. **Документы.**
    - D64: S4.4 уточнить по анализу — регион необязателен до К2, ОСП вручную (D55 в силе), ссылка ФССП скрыта, коды регионов ФНС, неполный период — ошибка, крестик у региона.
    - `docs/design-documentation.md` S4.4 и экран выбора региона.
    - `docs/design.md`: `PickerField.onClear`, `AppSwitch`.
    - `docs/open-questions.md`: Q44 — регион собирается на S4.4, обязательность ждёт К2; в Q55 — подтвердить состав и коды субъектов и адрес ссылки ФССП.
    - `CLAUDE.md`: строка AG-0024 в перечне сделанного; в таблице Q44 — «список субъектов на S4.4, необязателен».
13. **Проверка.** `fvm dart run melos run analyze` и `fvm dart run melos run test` зелёные (известные падения golden-снимков auth и ui_kit — не наши); прогон на устройстве против Mockoon.

## Затрагиваемые модули и файлы
- `docs/api/openapi.yaml`, `docs/decisions.md`, `docs/architecture.md`, `docs/design-documentation.md`, `docs/design.md`, `docs/open-questions.md`, `CLAUDE.md`
- `modules/alimony_core`: `models/period.dart` (новый), `models/enforcement.dart`, `models/debt.dart`, `domain/ru_regions.dart` (новый), `alimony_core.dart`, тесты
- `modules/ui_kit`: `fields/picker_field.dart`, `controls/app_switch.dart` (новый), `AlgIcons`, галерея, golden-снимки
- `modules/intake`:
  - `domain/entities/enforcement_draft.dart`
  - `presentation/enforcement/*`
  - `presentation/shared/intake_error.dart`, `intake_error_text.dart`
  - `presentation/region_picker/*` (новый)
  - `router/intake_flow_router.dart`, `router/region_picker_router.dart` (новый)
  - `data/mapper/facts_patch_mapper.dart`
  - `intake.dart`, тесты
- `modules/navigation`: `intake_flow_router_impl.dart`, роут и врапер выбора региона, `region_picker_router_impl.dart`, граф
- `packages/common_base/lib/localization/app_ru.arb`

## Вне scope
- Шапка «шаг N из 6» и S4.6 — AG-0025; S4.5b и S9, ГУФССП — AG-0026; `QuestionCard` — AG-0027.
- Справочник ОСП по региону и сброс ОСП при смене региона: ОСП вводится вручную (D55).
- Ссылка «Проверить в базе ФССП» — до адреса от клиента.
- Поле «район» (К2) и обязательность региона.
- `Pseudonymizer` и `TurnValidator` (их ещё нет): новые поля `x-pii: false` и уйдут в модель, когда появится ядро хода. Харнесс не трогаем.
- Mockoon: эндпоинты не меняются, `facts` в моках хранятся как есть.

## Риски и запасные варианты
- **Ответы на Q55 (К2, К13) могут поменять поля.** Регион станет обязательным → добавляется одна ошибка в `validate`. Период окажется только «с — по» → убираем `AppSwitch` и `to: null`. Схема покрывает оба варианта, вторая правка контракта маловероятна.
- **Коды и состав субъектов не подтверждены клиентом.** Список — одна константа, правится в одном месте.
- **`AppSwitch` из Olamiz DS может не перенестись как есть** (зависимости, токены). Запасной вариант — `AppCheckbox` «По сегодня» из кита с пометкой в Q55 для дизайнера.
- **Обязательная сумма блокирует «Дальше» в старых черновиках без суммы.** Это требование (ответ 17). Человеку достаточно ввести примерную сумму, и ошибка это подсказывает.
- **Валидатор пропустит q1_2 при `status: not_opened`** (`in_fssp_database: null`). Защищают только правила клиента — отмечено в анализе.

## Критерии готовности
- S4.4 по макету:
  - регион первым полем блока ОСП: выбор на отдельном экране с поиском и пустой выдачей, крестик сбрасывает;
  - «Проверяли на сайте ФССП?» только при «Возбуждено» и «Окончено»;
  - период с «по сегодня»;
  - ветка постановления — дата или «запрашивали помесячный расчёт».
- Пустая сумма → «Укажите сумму, можно примерную», «Дальше» не проходит, экран прокручивается к полю.
- Неполный или перевёрнутый период → ошибка у поля.
- Патч фактов содержит `enforcement.region`, `enforcement.in_fssp_database`, `debt.period`, `debt.calc_date`, `debt.calc_requested`; скрытое ветвлением уходит `null`, не пропадает из патча.
- Старые черновики и дела открываются без ошибок, новые поля пустые.
- Новые строки только в ARB, черновые помечены «черновик, Q55»; `check_ui_kit` чист.
- Тесты шага 11 и тесты ядра зелёные, golden-снимки новых состояний сняты.
- `fvm dart run melos run analyze` и `fvm dart run melos run test` зелёные.
- Контракт — отдельный коммит `contract:`, D64, `openapi.yaml`, `architecture.md`, `design-documentation.md` и `CLAUDE.md` обновлены.
- На устройстве (Mockoon): пройти S4.4 в трёх статусах; переключить ответ о постановлении туда и обратно — скрытое значение не возвращается; сменить и сбросить регион.
