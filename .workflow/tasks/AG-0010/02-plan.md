# План реализации — AG-0010

Вторая половина модуля анкеты: `presentation` пяти шагов S4.1–S4.5 поверх домена и данных AG-0009,
поля анкеты в ките, вложенный флоу `/intake` в `modules/navigation` и снятие заглушки. Контракт,
API и модель не меняются. Требования — `01-analysis.md`, пакет дизайна — `docs/SPEC.md`
и `docs/AG-0009 Экраны.dc.html`.

## Подход

**Анкета — вложенный флоу, а не пять плоских роутов.** Родитель `/intake` (враппер с `AutoRouter()`)
несёт `AuthGuard`, дети — `/intake/parties`, `/children`, `/writ`, `/enforcement`, `/submissions`,
без `initial`-ребёнка: пустой вложенный стек рисует фон экрана (`AutoRouteNavigator.placeholder`).
Так устроены флоу по `docs/code_rules/navigation.md` §«Вложенные флоу». Корень флоу —
`IntakeFlowScreen` в модуле `intake` — единственный владелец:
- скоупа `IntakeDiModule` (и с ним — единственного `IntakeSyncService`);
- чтения черновика: по указателю он собирает вложенный стек `[S4.1..S4.N]` одним `replaceAll` —
  Navigator создаётся сразу с этими страницами, без анимации; «Назад» с шага N сам ведёт на N−1,
  с S4.1 — выход из флоу;
- `SyncIntakeDraftUseCase` на входе и на выходе (`close()` блока флоу);
- подписки на `IntakeSyncService.outcomes`: `SyncCaseGone` → диалог через роутер → список дел.

Плоские роуты отвергнуты: вызывающим (S1.4, заглушка S2) пришлось бы читать черновик до перехода,
а у скоупа, ретрая и подписки было бы пять владельцев.

**Введённое не теряется, на сервер — только проверенное.** В скоупе флоу живёт `IntakeSession` —
простой держатель, не блок: `draft` (последний сохранённый черновик) и несохранённые формы шагов.
Блок шага пишет свою форму в сессию на каждую правку; «Назад» в хранилище не пишет ничего.
«Дальше» на шаге N сохраняет `session.draft`, в котором заменена **только секция N**, — стёртое
обязательное поле на пройденном шаге N+1 не попадает ни в хранилище, ни в снимок (D44).
Отвергнуто: локальная запись на «Назад» (снимок D44 отправил бы стёртое `null`) и один блок на всю
анкету (разрастается и противоречит «bloc-тест на каждый шаг»).

**Шаг = блок + форма.** Форма (`PartiesForm`, `ChildrenForm`, `WritForm`, `EnforcementForm`) —
чистый Dart с сырым вводом: даты и суммы — строками, иначе `12.0` и вставленные нецифры
не отличить от пустого поля. У формы `fromDraft`, `toDraft` и `validate(today)` — упорядоченный
по экрану список `(поле, ошибка)`; пустая и пробельная строка — не заполнено. Блок держит карту
ошибок (правка поля снимает её ошибку), прокрутку к первой ошибке отдаёт командой `UiCommand`,
вид держит `GlobalKey` на поле и зовёт `Scrollable.ensureVisible`. Общую часть «Дальше»
(проверка → команда прокрутки → сохранение → переход или тост) держит один помощник, а не пять копий.

**Кит.** Три поля из анализа — `PickerField`, `DateField`, `AmountField` — и два компонента,
без которых экран задавал бы числа сам: обёртка «Не знаю / Ввести» (в макете ссылка стоит справа
от поля со сдвигом на высоту подписи) и иконка-действие без кружка (корзина 20, тач 48).
Разбор и формат `дд.мм.гггг` и «15 000» — чистые функции в `packages/common_base`: блок их зовёт,
а от кита не зависит.

**Решения стадии плана** (согласованы с владельцем):

| Вопрос | Решение |
|---|---|
| Где показать «Не удалось сохранить черновик…» | `Toast` с иконкой `error`, как «сервер не ответил» в `auth`; строка `Toast` в `design.md` расширяется |
| Пилюля «РЕБЁНОК N» (`pill-primary`) | `StatusPill` тоном `needsUser` — единственный тон с primary-тинтом; своего цвета не заводим |
| Кит сверх анализа | `UnknownAnswerField`, `IconAction`, `AlgIcons.delete` |
| «Смешанно» — что обязательно | И доля, и сумма; ошибка та же «Выберите долю или укажите сумму — без этого не посчитать долг» |
| Строка доли под списком S4.2 | «Доля по закону — 1/4» (⏳ дизайнеру и клиенту 🔒, как «меньше года») |
| Пустая ОСП-заглушка | Над полем — подпись из макета «Отдел судебных приставов · из справочника», в поле — приглушённое «Выберите отдел» (⏳ дизайнеру) |
| Подсказка у полей даты | «дд.мм.гггг», в ките (⏳ дизайнеру) |
| `fixed_since` | Необязательна; проверка как у дат S4.4 — такая дата есть и не позже сегодняшней |
| S4.2 при первом входе | Сразу одна пустая карточка «РЕБЁНОК 1», как в макете; удалили — карточек ноль, ошибка на «Дальше» |
| «Сегодня» для проверок и возраста | Свой `Clock` в `intake` (в `auth` он свой, зависеть от `auth` нельзя); подъём в `core_contracts` — followup |
| Заглушка S5 | На корне поверх флоу: флоу жив, «назад» с S5 → S4.5 |

Режим `editBlock` в этой задаче не подключается: блоки шлют `IntakeMode.survey`, кнопка «Сохранить»
и возврат на S3 — задача модуля «Дело».

Ветка `feature/AG-0010` от `staging`, коммиты `[AG-0010] …`, squash при мерже (`docs/git.md`).
Контракт не меняется — отдельного коммита `contract:` нет.

## Шаги

После каждого шага `fvm dart run melos run analyze` чист, тесты тронутых пакетов зелёные;
каждый шаг — отдельный коммит.

### 1. `packages/common_base` — разбор ввода — `[AG-0010] common_base: разбор даты и суммы`

- `lib/src/utils/date_input.dart`: `DateInput.format(DateTime)` → `дд.мм.гггг`;
  `DateInput.parse(String)` → sealed `DateInputEmpty | DateInputInvalid | DateInputValid(DateTime)`.
  Несуществующая и неполная дата — `invalid`; дата без времени (локальная полночь).
- `lib/src/utils/amount_input.dart`: `AmountInput.format(int)` → «15 000»;
  `AmountInput.parse(String)` → `empty | invalid | valid(int)`. Пробелы и NBSP — разделители,
  всё прочее (в том числе `,50`) — `invalid`.
- Экспорт из `lib/utils.dart`.
- Юнит-тесты: `12.0`, `31.02.2024`, 29.02 в високосный и обычный год, пустая и пробельная строка,
  «15 000», «15 000» с NBSP, «15 000,50», буквы, переполнение `int`.

### 2. `modules/ui_kit` — поля анкеты — `[AG-0010] ui_kit: поля анкеты`

- `lib/inputs/date_field.dart` — `DateField`: `AppTextField` + маска `дд.мм.гггг`
  (`TextInputFormatter`: только цифры, точки ставит маска, не больше 8 цифр), цифровая клавиатура,
  подсказка `kitDateHint`. Календаря нет — `TODO(календарь)`, иконки нет, чтобы не было мёртвой кнопки.
  Голый `showDatePicker` запрещён.
- `lib/inputs/amount_field.dart` — `AmountField`: группировка цифр пробелами, цифровая клавиатура.
  Если во вводе есть нецифры (вставка), формат не трогает текст — его поймает «Дальше»
  («Только цифры, без копеек»), а не молчаливая обрезка.
- `lib/inputs/picker_field.dart` — `PickerField` (`design.md` §5.2): вид `AppTextField`, иконка
  слева, две строки (`fieldFilled` + `caption`), `expand_more`, подпись над полем, пустое
  состояние — приглушённая подсказка; нажимается всё поле, зона ≥ 48.
- `lib/inputs/unknown_answer_field.dart` — `UnknownAnswerField`: обёртка поля со ссылкой
  `TextLink` «Не знаю» справа; в состоянии «не знаю» вместо поля — `AppTextField(readOnly)`
  с приглушённой подсказкой «Не знаю» и ссылкой «Ввести». Ссылка выравнивается по коробке поля,
  а не по подписи — не ломается от крупного шрифта и строки ошибки. Тач-зона ссылки ≥ 48.
- `lib/buttons/icon_action.dart` — `IconAction`: иконка 20 `onSurfaceMuted` без кружка,
  тач-зона `AlgShapes.minTouch`, `semanticLabel` обязателен.
- `AlgIcons.delete`.
- ARB (`packages/common_base`): `kitUnknown` «Не знаю», `kitUnknownEnter` «Ввести»,
  `kitDateHint` «дд.мм.гггг».
- Галерея: новая секция «Поля анкеты» (`gallery/sections/form_fields_section.dart`), подключение
  в `UiKitGalleryScreen`. Существующую секцию `inputs` и её снимки не трогаем.
- Тесты: widget — маска и вставка в `DateField`, группировка и вставка нецифр в `AmountField`,
  `PickerField` (нажатие, пустое и заполненное), оба состояния `UnknownAnswerField`, тач-зоны ≥ 48
  у ссылки и `IconAction`; снимок секции — только `goldens/form_fields_light.png` (D48).

### 3. `modules/intake` — каркас флоу — `[AG-0010] intake: флоу анкеты`

- `pubspec.yaml`: + `ui_kit`; dev — `bloc_test: 10.0.0` (как в `auth`); `uses-material-design: true`.
- `lib/domain/services/clock.dart` (`DateTime now()`) + `lib/data/service/system_clock.dart`.
- `lib/presentation/flow/intake_session.dart` — `IntakeSession`: `draft` (последний сохранённый),
  формы шагов (типизированно, по полю на шаг), `keep(form)`, `commit(draft)`.
- `lib/presentation/flow/bloc/` — `IntakeFlowBloc` (event / state / command):
  - `Started` → `ReadIntakeDraftUseCase` → `session.draft` (`null` — пустой черновик) →
    команда `IntakeOpenStepsCommand(pointer)` → `SyncIntakeDraftUseCase` фоном;
  - подписка на `IntakeSyncService.outcomes`: `SyncCaseGone` → `IntakeCaseGoneCommand`,
    остальные исходы не показываются;
  - `close()`: отписка и `SyncIntakeDraftUseCase` без `await` — ретрай на выходе.
- `lib/presentation/flow/intake_flow_screen.dart` — `DiScopeWidget<IntakeDiModule>` +
  `BlocProvider` + слушатель команд; вложенный роутер приходит `child` из враппера (модуль
  про `auto_route` не знает).
- `lib/router/intake_flow_router.dart`: `openSteps(context, IntakeStep upTo)`,
  `showCaseGone(context)`, `leaveIntake(context)`.
- `lib/presentation/shared/`:
  - `intake_step_scaffold.dart` — `ScreenHeader back` (заголовок шага, «Анкета · шаг N из 5»,
    `progress: step.progress`) + скролл с `ScrollController` + `StickyActionBar`
    (`primaryGlow lg54`, `isLoading` на время сохранения). Образец — `AuthScaffold`;
  - `intake_field_error.dart` — enum ошибок и их тексты из ARB (SPEC §5 и решение 7 анализа);
  - `intake_dialogs.dart` — `IntakeDialogs.showCaseGone`: `ConfirmDialog error` «Дело удалено» /
    «Его удалили на другом устройстве. Заполненные данные анкеты не сохранились.» / [Понятно];
  - тост «Не удалось сохранить черновик. Проверьте подключение» (`Toast`, иконка `error`);
  - помощник «Дальше» — общий для пяти блоков: проверка формы → ошибки и команда прокрутки
    к первой → `SaveIntakeStepUseCase(SaveIntakeStepParams(draft: session.draft с секцией шага,
    step: <шаг>))` → `session.commit` и команда перехода либо команда тоста и `idle`.
    Повторное нажатие во время сохранения игнорируется.
- `lib/di/intake_di_module.dart`: `Clock`, `IntakeSession` (`lazySingleton` в скоупе флоу),
  `IntakeFlowBloc` и пять блоков шагов (`factory`).
- ARB (`packages/common_base`): все тексты анкеты с префиксом `intake*` — заголовки шагов,
  подзаголовок «Анкета · шаг {n} из {total}», капсы групп, подписи и подсказки полей из макета,
  вступления S4.2 и S4.5, подписи табов, строк и чипов, тексты ошибок, возраст (ICU plural,
  «меньше года · несовершеннолетний», «{n} лет · взыскивается только долг за прошлые годы»),
  «Доля по закону — {share}», «Выберите отдел», пустое состояние S4.5, подписи липких кнопок,
  диалог «дело удалено», тост; a11y — `intakeA11yRemoveChild`. Удалить `stubIntake*`, добавить
  `stubSituation*` (тексты черновые, как у заглушки S2).
- Тесты: `IntakeFlowBloc` (указатель → `OpenSteps`, `null` → S4.1, `sync` на входе и на `close`,
  `SyncCaseGone` → команда, `SyncDeferred` / `SyncSynced` игнорируются); `IntakeSession`;
  `test/support/` — обвязка `pumpIntake` (402 × 874, тема, локаль, `disableAnimations`,
  `textScale`), моки юзкейсов, фейковые роутеры и `Clock`, `flutter_test_config.dart`.

### 4. S4.1 Стороны — `[AG-0010] intake: S4.1 стороны`

- `lib/presentation/parties/`: `parties_screen.dart`, `parties_view.dart`, `bloc/`, `parties_form.dart`;
  `lib/router/parties_router.dart` (`goNext`, `goBack`).
- Группы «ВЗЫСКАТЕЛЬ — ВЫ» (ФИО, адрес для корреспонденции, телефон + e-mail `1fr 1fr`) и «ДОЛЖНИК»
  (ФИО, дата рождения + адрес регистрации в строку, фактический адрес · необязательно).
- Обязательны оба ФИО, адрес для корреспонденции, адрес регистрации должника.
- Дата рождения должника и фактический адрес — `UnknownAnswerField` над `FieldValue`.
  Дата рождения — формат и «не позже сегодняшней».
- Телефон (`TextInputType.phone`) и e-mail (`emailAddress`) пустые, `TODO(предзаполнение из
  профиля или /me)`, формат не проверяется. Цепочка фокуса `next`.
- Тесты:
  - форма: пробельное ФИО, три состояния `FieldValue`, неполная и будущая дата, `toDraft`/`fromDraft`;
  - bloc: правка снимает ошибку поля; «Дальше» с ошибками → команда прокрутки к первой;
    «Дальше» ок → `SaveIntakeStepParams(step: parties)` c секцией `parties` поверх `session.draft`;
    сбой сохранения → тост и `idle`; форма лежит в сессии после правки;
  - widget: каждое состояние, тексты ошибок буква в букву, тач-зона «Не знаю» / «Ввести»;
  - снимки (светлая, 402 × 874): пусто, ошибки, «Не знаю» проставлено.

### 5. S4.2 Дети — `[AG-0010] intake: S4.2 дети`

- `lib/presentation/children/` + `lib/router/children_router.dart`.
- Вступление из макета. Карточка на ребёнка — `GlassPanel`: `StatusPill(needsUser)` «РЕБЁНОК N»,
  `IconAction(AlgIcons.delete)` справа, ФИО, `DateField`, строка возраста под полями
  (`ChildAge` из `alimony_core` + `Clock`): «8 лет · несовершеннолетний»,
  «меньше года · несовершеннолетний», «18 лет · взыскивается только долг за прошлые годы».
  Ниже — `AppButton secondary md50 add` «Добавить ребёнка».
- У формы ребёнка **стабильный локальный id**: контроллеры и `GlobalKey` привязаны к нему,
  а не к индексу — иначе удаление первой карточки перепутает поля. Порядок — порядок ввода.
- Первый вход с пустым списком — одна пустая карточка. Удаление — без подтверждения,
  `TODO(подтверждение удаления)`; удалили последнюю — карточек ноль.
- Доля по закону — `legalShareForChildren` один раз под списком, только при несовершеннолетних:
  «Доля по закону — 1/4».
- Ошибки: ФИО — «Без ФИО документ не примут»; дата пустая — «Нужна, чтобы посчитать долю»;
  неверная — «Проверьте дату: такой нет»; будущая — «Проверьте дату: она позже сегодняшней»;
  детей нет — «Добавьте хотя бы одного ребёнка — на него взыскиваются алименты» под кнопкой
  добавления, прокрутка к ней.
- Тесты: форма (добавить / удалить, порядок, пробельное ФИО, доля на границе 18 лет, недозаполненная
  карточка не считается); bloc (как у S4.1 + удаление снимает ошибки удалённой карточки); widget
  (каждое состояние, доля видна / скрыта, тач-зона корзины); снимки: один ребёнок с долей,
  двое (один совершеннолетний), ошибка «нет детей».

### 6. S4.3 Исполнительный документ — `[AG-0010] intake: S4.3 исполнительный документ`

- `lib/presentation/writ/` + `lib/router/writ_router.dart`.
- «ЧТО У ВАС НА РУКАХ» — `SegmentedTabs`: «Исполнительный лист» → `WritType.courtDecision`,
  «Судебный приказ» → `WritType.courtOrder`, `// TODO ⏳ Q28`. Первое значение по умолчанию
  **пишется в форму**, а не только подсвечивается.
- «Кем выдан»; «Дата» + «Номер» в строку `1fr 1fr`. Номер формат не проверяет.
- «АЛИМЕНТЫ НАЗНАЧЕНЫ» — три `SheetOptionRow`, по умолчанию ничего не выбрано; значение доли
  в строке не дублируется (SPEC §7.2).
- Доли — чипы `FilterPill form` 1/6 · 1/4 · 1/3 · 1/2, `TODO(своя доля)`; при «В долях» и «Смешанно».
- «В твёрдой сумме» — `AmountField` «Сумма в месяц, ₽» + `DateField` «Дата начала взыскания»
  (необязательна, формат и «не позже сегодняшней»). «Смешанно» — чипы и сумма; `mixed_variant`
  не трогается, `fixed_since` уходит `null` (Q29, D47).
- `toDraft()` всегда проходит через `WritDraft.withKind`; смена вида в форме чистит сырой ввод
  скрытых полей.
- Обязательны: вид документа (всегда выбран), кем выдан («Нужен для шапки заявления»), дата
  («Нужна для шапки заявления», будущая — «Дата не может быть позже сегодняшней»), вид назначения
  и размер — доля, сумма или обе при «Смешанно» («Выберите долю или укажите сумму — без этого
  не посчитать долг»); сумма с нецифрами — «Только цифры, без копеек».
- Тесты: форма (матрица «вид × размер», `withKind` стирает скрытое, `mixed_variant` не заполняется,
  подписи табов → значения enum); bloc; widget (каждое состояние, состав полей по виду); снимки:
  доли, твёрдая сумма, смешанно, ошибки.

### 7. S4.4 Производство и долг — `[AG-0010] intake: S4.4 производство и долг`

- `lib/presentation/enforcement/` + `lib/router/enforcement_router.dart`.
- Статус — `SegmentedTabs` «Возбуждено · Не возбуждено · Окончено», по умолчанию «Возбуждено»
  (пишется в форму); смена — через `EnforcementDraft.withStatus`, сырой ввод скрытых полей чистится.
- «Номер ИП» + «Возбуждено» (дата) — `AlgLayout.numberFieldFlex : dateFieldFlex`; при «Окончено» —
  дата окончания. «Не возбуждено» оставляет ОСП и долг.
- ОСП — `PickerField` (`location_on`, подпись «Отдел судебных приставов · из справочника»,
  пусто — «Выберите отдел»); нажатие — no-op с `TODO(справочник ОСП)`, в факты ОСП не пишется.
- «Пристав» + «Начальник ОСП» в строку; начальник — `UnknownAnswerField`.
- «ЗАДОЛЖЕННОСТЬ»: `AmountField` «Сумма, ₽» + `SegmentedTabs` «Точная · Примерная»;
  `debtApproximate` пишется только при введённой сумме.
- «Есть постановление о расчёте задолженности?» — чипы «Да · Нет · Не знаю» → `YesNoUnknown`,
  по умолчанию не выбрано.
- Обязателен только статус; даты — формат и «не позже сегодняшней», сумма — «Только цифры, без копеек».
- Комментарии домена «ОСП вводится руками» (`enforcement_draft.dart` и соседи) → «ОСП не собирается
  до справочника».
- Тесты: форма (`withStatus` по трём статусам, `debtApproximate` без суммы, чипы → enum); bloc;
  widget (состав полей по статусу, тач-зоны); снимки: возбуждено, не возбуждено, окончено.

### 8. S4.5 Что уже подавалось — `[AG-0010] intake: S4.5 подачи`

- `lib/presentation/submissions/` + `lib/router/submissions_router.dart` (`goToSituation`, `goBack`).
- Вступление из макета, `EmptyState search` «Ничего не подавали?» + текст из макета + «Добавить
  подачу» — no-op с `TODO(форма подачи)`.
- Липкая кнопка «Ничего не подавали — к ситуации»: `SaveIntakeStepParams(step: submissions)` →
  `goToSituation`. Указатель остаётся на S4.5 — повторный вход открывает его.
- Тесты: bloc (сохранение шага, сбой → тост); widget; снимок пустого состояния.

### 9. `modules/navigation` — роуты анкеты — `[AG-0010] navigation: флоу анкеты`

- `pubspec.yaml`: + `intake`.
- `screen_wrappers/`: `IntakeFlowScreenWrapper` (`@RoutePage`, `IntakeFlowScreen(router: …,
  child: const AutoRouter())`) и пять врапперов шагов.
- `router_impls/`:
  - `IntakeFlowRouterImpl.openSteps` — `context.innerRouterOf<StackRouter>(IntakeRoute.name)
    ?.replaceAll([…до upTo])`; `showCaseGone` — `IntakeDialogs.showCaseGone`;
    `leaveIntake` — `context.router.root.navigate(const CasesStubRoute())` (снимает флоу и всё,
    что над ним, в том числе заглушку S5);
  - роутеры шагов — `context.router` вложенного стека: `goNext` — `push` следующего шага,
    «назад» с S4.1 — `leaveIntake`, с остальных — `maybePop`; S4.5 `goToSituation` —
    `root.push(SituationStubRoute())`.
- `stubs/situation_stub_screen.dart` + враппер: `/situation` с `AuthGuard`, «назад» → S4.5, `TODO`
  до модуля «Ситуация».
- `routes/app_router.dart`: `/intake` (`CustomRoute`, `fadeIn`, `guards: [authGuard]`) с пятью
  детьми, `/situation`; удалить `IntakeStubRoute`, `intake_stub_screen.dart` и его враппер;
  перегенерировать `app_router.gr.dart` (`fvm dart run melos run gen`). Переход между шагами —
  платформенный по умолчанию: своего в `NavigationMotion` нет (⏳ Q24).
- `AccountCreatedRouterImpl.goToIntake` → `[CasesStubRoute, IntakeRoute]`,
  `CasesStubScreenWrapper` → `push(IntakeRoute())`; комментарии в `app_router.dart`, `AuthGuard`,
  `cases_stub_screen.dart` про «заглушку анкеты» привести к реальности.
- Тесты:
  - `app_router_test` — гвард на `/intake`, дети под ним, `/situation`;
  - `auth_flow_test` — S1.4 → S4.1;
  - новый `test/routes/intake_flow_test.dart` на настоящем `IntakeDiModule` поверх хранилищ
    в памяти из `pump_navigation.dart` (+ `UuidGenerator` в корне, `RestClientService` — мок):
    пустой черновик → S4.1; указатель `writ` → стек `[1, 2, 3]`, «назад» ×3 → список дел;
    S4.5 → S5 → «назад» → S4.5; повторный вход после S4.5 → S4.5; «дело удалено»
    (`case_not_found`) → диалог → список дел; гость → вход; «назад» после стирания
    обязательного поля на пройденном шаге — в хранилище старое значение.

### 10. Доки — `[AG-0010] docs: …`

- `docs/decisions.md` — **D48**: golden-снимки только в светлой теме для всего проекта; уже снятые
  тёмные снимки остаются до своих задач. `docs/code_rules/golden_tests.md` — правило, пример теста.
- `docs/design.md`: строка `Toast` — ещё и «Не удалось сохранить черновик»; §4 / §5.2 —
  `DateField`, `AmountField`, `PickerField` (✅ AG-0010), `UnknownAnswerField`, `IconAction`.
- `docs/followups.md`: календарь в `DateField`; справочник ОСП; своя доля на S4.3; предзаполнение
  телефона и e-mail; подтверждение удаления ребёнка; форма и список подач; красные снимки `auth`
  и `ui_kit`; `Clock` → `core_contracts`; гонка «сохранение шага после `LocalDataReset`».
- `CLAUDE.md`: экраны анкеты есть (AG-0010), заглушки `/intake` нет.
- `modules/intake/lib/intake.dart` — барель: убрать «экранов в модуле пока нет», экспортировать
  экраны флоу и интерфейсы роутеров.
- Тексты «Доля по закону — …», «Выберите отдел», «дд.мм.гггг» — в список на сверку дизайнеру
  рядом с текстами из анализа.

### 11. Ручная проверка на устройстве против Mockoon

- Полный проход S1.4 → S4.1…S4.5 → S5; в Mockoon `POST`, затем `PATCH` со снимком.
- Офлайн: анкета проходится целиком, после сети — ретрай на следующем шаге и на выходе.
- `case_id = gone` → диалог «Дело удалено» → список дел, черновик стёрт.
- «Назад» после стирания обязательного поля на пройденном шаге — в патче старое значение.
- Смена вида назначения и статуса после «Дальше» — скрытые поля уходят `null`.
- Выход и быстрый повторный вход — один `POST` на дело.
- 360 × 640, крупный шрифт, удвоенная длина строки (снимками не покрыты).

Итог — в `03-dev-notes.md`.

## Затрагиваемые модули и файлы

**Новое:**
- `packages/common_base/lib/src/utils/{date_input,amount_input}.dart` + тесты.
- `modules/ui_kit/lib/inputs/{date_field,amount_field,picker_field,unknown_answer_field}.dart`,
  `lib/buttons/icon_action.dart`, `lib/gallery/sections/form_fields_section.dart`, тесты и снимок.
- `modules/intake/lib/presentation/{flow,shared,parties,children,writ,enforcement,submissions}/`,
  `lib/router/`, `lib/domain/services/clock.dart`, `lib/data/service/system_clock.dart`,
  `test/presentation/**`, `test/support/**`, `test/flutter_test_config.dart`.
- `modules/navigation/lib/screen_wrappers/intake_*`, `lib/router_impls/intake_*` и роутеры шагов,
  `lib/stubs/situation_stub_screen.dart` + враппер, `test/routes/intake_flow_test.dart`.

**Правится:**
- `packages/common_base/lib/utils.dart`, `lib/localization/app_ru.arb` (+ сгенерированные локализации).
- `modules/ui_kit/lib/ui_kit.dart`, `lib/theme/alg_icons.dart`, `lib/gallery/ui_kit_gallery_screen.dart`.
- `modules/intake/pubspec.yaml`, `lib/di/intake_di_module.dart`, `lib/intake.dart`,
  `lib/domain/entities/enforcement_draft.dart` (только комментарии).
- `modules/navigation/pubspec.yaml`, `lib/routes/app_router.dart` (+ `.gr.dart`),
  `lib/router_impls/account_created_router_impl.dart`, `lib/screen_wrappers/cases_stub_screen_wrapper.dart`,
  `lib/guards/auth_guard.dart` и `lib/stubs/cases_stub_screen.dart` (комментарии),
  `test/routes/{app_router_test,auth_flow_test}.dart`, `test/support/pump_navigation.dart`.
- `docs/decisions.md`, `docs/code_rules/golden_tests.md`, `docs/design.md`, `docs/followups.md`, `CLAUDE.md`.

**Удаляется:** `modules/navigation/lib/stubs/intake_stub_screen.dart`,
`lib/screen_wrappers/intake_stub_screen_wrapper.dart`, ключи `stubIntake*`.

**Переиспользуется без изменений:** `ScreenHeader(progress:)`, `StickyActionBar`, `SegmentedTabs`,
`SheetOptionRow`, `FilterPill(variant: form)`, `GlassPanel`, `StatusPill`, `EmptyState`,
`ConfirmDialog`, `Toast`, `TextLink`, `AppTextField`, `AlgLayout` (`twoUpGap`, `numberFieldFlex`,
`dateFieldFlex`); `ChildAge` (`alimony_core`); `legalShareForChildren`, `WritDraft.withKind`,
`EnforcementDraft.withStatus`, `FieldValue`, четыре юзкейса и `IntakeSyncService` (AG-0009);
`BaseBloc`, `UiCommands`, `UiCommandsConsumer`, `DiScopeWidget`; обвязка тестов по образцу `auth`.

## Вне scope

- S4.5 со списком подач и форма подачи.
- Справочник ОСП — поле-заглушка.
- Календарь в поле даты, своя доля на S4.3.
- Предзаполнение телефона и e-mail — источника нет.
- Режим `editBlock`, вход из S2/S3 по существующему делу, возврат на S3 — модуль «Дело».
- Экран S5 — заглушка.
- Контракт, API, Mockoon, модель, `Pseudonymizer`, харнесс: анкета ничего не шлёт в модель.
- Тёмные снимки новых экранов и компонентов (D48); починка красных снимков `auth` и `ui_kit`.
- Q28 и Q29 — ждём клиента; экран сделан по дизайну с `TODO`.

## Риски и запасные варианты

- **Вложенный стек не готов к `openSteps`.** `innerRouterOf` вернёт `null`, если `AutoRouter` ещё
  не смонтирован. Команда уходит после асинхронного чтения черновика, когда он уже есть; запасной
  вариант — `postFrameCallback` в слушателе. Покрыто `intake_flow_test`.
- **Два экземпляра сервиса отправки.** Выход и быстрый повторный вход: старый сервис ещё летит,
  новый скоуп создал второй. Дубль дела закрыт `createSent` + `Idempotency-Key` (AG-0009);
  проверяется руками на шаге 11.
- **Гонка с концом сессии.** Сохранение шага, закончившееся после `LocalDataReset`, воскресит
  черновик с ПДн. Вероятность низкая, код AG-0009; — в followup.
- **Строки с «Не знаю» на 360.** Дата рождения должника (в строке с адресом регистрации)
  и начальник ОСП (в строке с приставом) могут не влезть. Запасной вариант — поле отдельной
  строкой, согласовать с дизайнером.
- **Тексты на сверке** («Доля по закону — …», «Выберите отдел», «дд.мм.гггг», «меньше года», тексты
  решения 7 анализа) — правка ARB, если дизайнер или клиент поменяет.
- **Из анализа, остаются:** статус по умолчанию «Возбуждено», лист → `court_decision` (Q28),
  ОСП не собирается — документы в ОСП уйдут в `missingFields`, регресс тёмной темы не ловится.
- **Указатель AG-0009:** «Дальше» после возврата на ранний шаг двигает указатель назад —
  повторный вход откроет не самый дальний шаг. Так задумано в домене; при жалобах — правка
  `SaveIntakeStepUseCase`, не экранов.

## Критерии готовности

- `fvm dart run melos run analyze` чист, включая правило кита: в экранах нет чисел цвета, кегля,
  радиуса и отступа, нет голого Material.
- `fvm dart run melos run test` зелёный, кроме прежних красных снимков `auth` и `ui_kit`; ни одна
  новая группа снимков их не задевает.
- У каждого из пяти шагов: bloc-тест, юнит-тест формы, widget-тест на каждое состояние, светлые
  снимки 402 × 874 ключевых состояний; у флоу — тест блока и `intake_flow_test`.
- Тексты ошибок совпадают с SPEC §5 и решением 7 анализа буква в букву — проверено widget-тестами.
- Стёртое на пройденном шаге и не подтверждённое «Дальше» не попадает в хранилище — тест
  навигации и ручная проверка.
- `/intake` и `/situation` под `AuthGuard`; `IntakeStub*` и `stubIntake*` в репозитории не осталось.
- D48 записан, `golden_tests.md`, `design.md`, `followups.md`, `CLAUDE.md` обновлены.
- Ручной прогон шага 11 выполнен и записан в `03-dev-notes.md`.
