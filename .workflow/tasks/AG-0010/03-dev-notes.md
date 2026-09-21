# Заметки разработки — AG-0010

Ветка `feature/AG-0010` от `staging`, 13 коммитов по шагам плана (1–10) плюс коммит workflow.
Контракт, API, Mockoon и модель не менялись — коммита `contract:` нет.

## Что сделано

**Шаг 1 — `common_base`: разбор ввода**
- `DateInput.parse/format` — строго `дд.мм.гггг`; пусто/пробелы → `DateInputEmpty`, неполная,
  несуществующая (31.02, 29.02 в невисокосный) и нулевой год → `DateInputInvalid`.
- `AmountInput.parse/format/groupDigits` — пробел, NBSP и узкий NBSP — разделители; копейки,
  буквы, знак, переполнение `int` → `AmountInvalid`. 18 юнит-тестов.

**Шаг 2 — `ui_kit`: поля анкеты**
- `DateField` (маска с клавиатуры, точка ставится перед 3-й и 5-й цифрой — её можно стереть,
  курсор держится за цифрой), `AmountField` (группировка, нецифры не трогает, ≤ 12 цифр),
  `PickerField`, `UnknownAnswerField` («Не знаю» / «Ввести», ссылка по центру коробки поля),
  `IconAction`, `FieldLabel`, `AlgIcons.delete`; ARB `kitUnknown`, `kitUnknownEnter`, `kitDateHint`.
- Секция галереи «Поля анкеты» + снимок `form_fields_light.png`; 24 теста.

**Шаг 3 — `intake`: флоу анкеты**
- `IntakeFlowScreen` + `IntakeFlowBloc`: черновик → `IntakeSession` → команда открыть шаги
  до указателя; повтор отправки на входе и в `close()`; `SyncCaseGone` → диалог один раз →
  выход. `IntakeSession` — последний сохранённый черновик и несохранённые формы шагов.
- Общее для шагов: `IntakeStepForm`, `IntakeStepState`, `IntakeStepCommand`,
  `IntakeStepSaver` («Дальше» заменяет одну секцию поверх `session.draft`), `IntakeStepScaffold`,
  `IntakeFieldKeys` (прокрутка к первой ошибке), `IntakeError` + тексты, `IntakeDialogs`, тост.
- `Clock` в `intake` (свой, не из `auth`), роутеры `IntakeFlowRouter`, `IntakeStepRouter`.
- Обвязка тестов: `IntakeHarness`, `IntakeTestDiModule`, `pumpIntake` (402 × 874, светлая тема).

**Шаги 4–8 — экраны S4.1–S4.5** (у каждого: форма, блок, вид, экран, тесты формы/блока/вида,
светлые снимки 402 × 874)
- S4.1 «Стороны»: обязательны оба ФИО, адрес для корреспонденции, адрес регистрации; «Не знаю»
  у даты рождения должника и фактического адреса; телефон и e-mail пустые с TODO.
- S4.2 «Дети»: карточки со стабильным локальным id; возраст на дату заполнения («меньше года»,
  ICU-склонение, «18 лет · взыскивается только долг…»); «Доля по закону — …» одной строкой под
  списком при несовершеннолетних; удаление без подтверждения; первая пустая карточка на входе.
- S4.3 «Исполнительный документ»: лист → `court_decision`, приказ → `court_order` (TODO Q28),
  вид по умолчанию пишется в форму; доли чипами, твёрдая сумма + дата начала (необязательна),
  «смешанно» — доля и сумма (Q29); черновик через `WritDraft.withKind`.
- S4.4 «Производство и долг»: «Возбуждено» по умолчанию; состав полей по статусу через
  `EnforcementDraft.withStatus`; ОСП — `PickerField`-заглушка, не собирается; «Примерная» пишется
  только при сумме; чипы постановления → `YesNoUnknown`.
- S4.5: только пустое состояние, «Добавить подачу» без действия (TODO), липкая «Ничего
  не подавали — к ситуации» сохраняет шаг, указатель остаётся на S4.5.

**Шаг 9 — `navigation`**
- `/intake` — вложенный флоу под `AuthGuard`: `IntakeFlowScreenWrapper` (`AutoRouter`) и пять
  детей без `initial`; `/situation` — заглушка S5 под гвардом. `IntakeStub*`, `stubIntake*` удалены.
- `IntakeFlowRouterImpl` (стек до указателя одним `replaceAll`, повтор после кадра, если вложенный
  роутер не смонтирован; «дело удалено» → `root.navigate(CasesStubRoute)`),
  `IntakeStepRouterImpl(step)` (дальше / назад по шагам, с S4.1 — `root.maybePop()`, после S4.5 —
  `root.push(SituationStubRoute)`). S1.4 и заглушка S2 ведут в анкету.
- Тесты: `app_router_test`, `auth_flow_test` (S1.4 → S4.1), новый `intake_flow_test` на настоящем
  `IntakeDiModule` — 5 сценариев.

**Шаг 10 — доки:** D48 и `golden_tests.md`, `design.md` (§4, §5.2, `Toast`), `navigation.md`
(флоу без начального ребёнка), followups §9, Q24 (6), Q28/Q29, `CLAUDE.md`.

## Отклонения от плана
| Пункт плана | Что сделано вместо | Почему |
|---|---|---|
| Пять роутеров шагов `parties_router`…`submissions_router` | Один `IntakeStepRouter` (`goNext`, `goBack`), реализация `IntakeStepRouterImpl(step)` | Методы одинаковые; куда вести, знает реализация по шагу |
| «Помощник “Дальше”» держит весь цикл | `IntakeStepSaver` + общие `IntakeStepState`/`IntakeStepCommand`; в каждом блоке свой `_onSubmitted` (~15 строк) | `bloc_lint avoid_public_bloc_methods` бьёт по любому публичному методу у `*Bloc`, включая `@protected`, — базовый блок не пройдёт линтер |
| Все ARB-ключи анкеты — в шаге 3 | Ключи — вместе со своим экраном; `stubIntake*` удалены в шаге 9 | Коммиты чище; ключи заглушки жили до её удаления |
| «Назад» с S4.1 — `leaveIntake` (`navigate(CasesStub)`) | `root.maybePop()`; `leaveIntake` — только «дело удалено» | `navigation.md`: закрытие флоу — `root.maybePop()`; `navigate` увёл бы мимо S3, когда вход появится оттуда. Согласовано |
| Поля с «Не знаю» в парах `1fr 1fr` (дата рождения + адрес регистрации, пристав + начальник ОСП) | Своей строкой каждое | Со ссылкой поле из пары не вмещает дату уже на 402. Вариант A согласован, ⏳ дизайнеру (Q24 (6)) |
| `IntakeFlowScreen` — «единственный владелец скоупа» | Корень открывает скоуп первым и закрывает последним; экраны шагов — тоже `DiScopeWidget<IntakeDiModule>` (счётчик ссылок, скоуп один) | `di.md`: контейнер трогает только `_screen.dart` |
| Роут `IntakeRoute` | `IntakeFlowRoute`, шаги `IntakeParties/Children/Writ/Enforcement/SubmissionsRoute`, враппер на файл | Имена шагов в общем графе однозначны; `prefer-match-file-name` |
| — | `FieldLabel` вынесен, `AppTextField` переведён на него; `AppTextField.defaultHeight` публичный | Одна подпись на все поля; ссылка «Не знаю» и табы долга встают по центру коробки поля. Вид старых полей не изменился (число отличающихся пикселей на прежних снимках то же) |
| — | `AmountField` — не больше 12 цифр | Иначе переполнение `int` дало бы «Только цифры, без копеек» без копеек |
| — | `ChildrenForm.filledOn` — дата заполнения в форме | Возраст и доля считаются на неё; иначе пришлось бы расширять общее состояние или считать в `build` |
| — | `IntakeStepScaffold.isCentered` | `EmptyState` S4.5 по центру, как в макете |
| — | Вступления на S4.5 нет | В макете пустого состояния его нет — только у списка подач |
| — | `IntakeDraftRepositoryImpl.resetQueue()` (`@visibleForTesting`) | Статическая очередь записей живёт в fake-зоне первого `testWidgets`; второй тест с записью висел навсегда. В приложении зона одна |
| — | `IntakeFlowBloc.close()` шлёт повтор при любом статусе, кроме `caseGone` | Быстрый вход-выход до чтения черновика иначе не повторил бы отправку ни разу |

## Ключевые решения
- **«Назад» не пишет ничего; «Дальше» на шаге N пишет только секцию N.** Правки лежат
  в `IntakeSession` (по типу формы, `keep` по `runtimeType`), `session.draft` обновляется только
  после успешной записи. Поэтому стёртое на пройденном шаге без «Дальше» не уходит ни в хранилище,
  ни в снимок D44 — проверено `intake_flow_test`.
- **Формы — сырой ввод строками** (даты, суммы), разбор — `IntakeInput` поверх `DateInput`/
  `AmountInput`; пустая и пробельная строка — не заполнено. Поля с «Не знаю» — через
  `IntakeInput.textValue/dateValue` в три состояния `FieldValue`.
- **Контроллеры — в видах**, стартовый текст из формы блока. Смена вида назначения/статуса и
  «Не знаю» явно чистят контроллеры скрытых полей — иначе поле, появившись снова, показало бы
  стёртое (форма уже пустая).
- **Проверка по «Дальше»**: форма отдаёт ошибки в порядке экрана, блок кладёт их в состояние
  и шлёт `IntakeScrollToFieldCommand(первая)`; правка поля снимает его ошибку; удаление ребёнка —
  ошибки своей карточки; смена вида/статуса — ошибки зависимых полей.
- **Открытие шагов**: `context.innerRouterOf<StackRouter>(IntakeFlowRoute.name)?.replaceAll(...)` —
  навигатор создаётся сразу со всеми страницами; если вложенный `AutoRouter` ещё не смонтирован —
  один повтор после кадра.
- **Доступность кита**: `excludeSemantics` у `IconAction` и `PickerField` уносил действие «нажать»
  — скринридер видел кнопку, но не мог её нажать. Действие отдано в `Semantics(onTap:)`, есть тесты.
- **S4.2**: удаление снимает ошибки по `childId` — затенение переменной в паттерне стирало бы
  ошибки всех детей; поймано до коммита, закрыто регресс-тестом.
- **Имена «Не знаю»**: чип S4.4 — `intakeAnswerUnknown`, ссылка кита — `kitUnknown`: разные места,
  разные ключи.

## Затронутые файлы
- `packages/common_base`: `lib/src/utils/{date_input,amount_input}.dart`, `lib/utils.dart`,
  `lib/localization/app_ru.arb` (+ генерация), тесты `test/utils/`.
- `modules/ui_kit`: `lib/inputs/{date_field,amount_field,picker_field,unknown_answer_field,field_label}.dart`,
  `lib/buttons/icon_action.dart`, `lib/inputs/app_text_field.dart` (подпись → `FieldLabel`),
  `lib/theme/alg_icons.dart`, `lib/ui_kit.dart`, галерея (`form_fields_section.dart`,
  `ui_kit_gallery_screen.dart`), тесты `test/inputs/form_fields_*`, `test/buttons/icon_action_test.dart`,
  снимок `test/inputs/goldens/form_fields_light.png`.
- `modules/intake`: `lib/presentation/{flow,shared,parties,children,writ,enforcement,submissions}/**`,
  `lib/router/`, `lib/domain/services/clock.dart`, `lib/data/service/system_clock.dart`,
  `lib/di/intake_di_module.dart`, `lib/intake.dart`, `pubspec.yaml`; комментарии —
  `domain/entities/{enforcement_draft,parties_draft}.dart`; `data/repository/intake_draft_repository_impl.dart`
  (`resetQueue`); тесты `test/presentation/**`, `test/support/**`, `test/flutter_test_config.dart`,
  14 снимков в `test/presentation/*/goldens/`.
- `modules/navigation`: `lib/routes/app_router.dart` (+ `.gr.dart`), `lib/router_impls/intake_*`,
  `lib/screen_wrappers/intake_*`, `situation_stub_screen_wrapper.dart`, `lib/stubs/situation_stub_screen.dart`,
  правки `account_created_router_impl.dart`, `cases_stub_screen_wrapper.dart`, `auth_guard.dart`
  и `cases_stub_screen.dart` (комментарии), `pubspec.yaml`; тесты `app_router_test`,
  `auth_flow_test`, `intake_flow_test`, `support/pump_navigation.dart`.
  Удалены `stubs/intake_stub_screen.dart`, `screen_wrappers/intake_stub_screen_wrapper.dart`.
- Доки: `CLAUDE.md`, `docs/{decisions,design,followups,open-questions}.md`,
  `docs/code_rules/{golden_tests,navigation}.md`.

## Проверка
- `fvm dart run melos run analyze` — чисто (analyzer, DCL с метриками, bloc_lint, l10n, правило кита).
- `fvm dart run melos run test`: `alimony_core` 22, `core_contracts` 30, `network` 65, `case_data` 8,
  `common_base` 72, `tokens` 35, `debug_service` 76, `navigation` 37, `intake` 247 — зелёные;
  приложение (`fvm flutter test` в корне) 48 — зелёное. Красные только прежние снимки:
  `ui_kit` 244 / −24, `auth` 255 / −33 — расхождение ~0,01 % (рендер шрифтов на этой машине);
  на `staging` те же файлы с тем же числом пикселей (замерено), задача их не задела.
- Новые снимки (15) — светлая тема, D48; каждый открыт и сверен с макетом глазами.
- **На устройстве: не прогнано.** Шаг 11 плана (Mockoon, `FLAVOR=dev`) не выполнен, результатов
  нет — **для тестировщика это блокер**. Что прогнать: полный проход S1.4 → S4.1…S4.5 → S5
  (`POST`, затем `PATCH` со снимком); офлайн и ретрай на следующем шаге и на выходе;
  «дело удалено» (в Mockoon у ответа `201` на `POST /cases` поменять `id` на `gone` до первого
  «Дальше», следующий `PATCH` вернёт 404); стёртое обязательное поле + «назад» — в патче старое
  значение; смена вида назначения и статуса после «Дальше» — скрытые поля `null`; выход и быстрый
  повторный вход — один `POST`; 360 × 640, крупный шрифт, удвоенная длина строки.
- Харнесс: не запускался — задача не трогает промпт, валидатор, контракт и модель.

## Ревьюверу смотреть особо
- `IntakeSession` + `IntakeStepSaver` — правило «на сервер только проверенное» держится на том,
  что `session.draft` пишется только после записи; сценарий — последний тест `intake_flow_test`.
- `IntakeFlowRouterImpl.openSteps` — повтор после кадра один; если вложенный роутер не появился
  и тогда, шаги не откроются (на практике не воспроизводится, тесты зелёные).
- `IntakeFlowBloc.close()` — повтор отправки стартует до дропа скоупа (блок закрывается раньше
  `DiScopeWidget`), дальше сервис закрывает `outcomes`, запись исхода защищена `isClosed`.
- `IntakeDraftRepositoryImpl.resetQueue` — тестовый хук в коде AG-0009.
- `WritForm.fromDraft` / `EnforcementForm.fromDraft`: `unknown` из данных показывается первой
  вкладкой — после «Дальше» в черновик уйдёт `court_decision` / `active`. Из своего интерфейса
  `unknown` не приходит; станет актуально с новыми значениями контракта (Q28).
- `AppTextField` → `FieldLabel`: рефакторинг кита, пиксели старых снимков не изменились.
- Решения по текстам и раскладке, не взятые из макета (Q24 (6)): «Дата начала взыскания ·
  необязательно», «Окончено» у даты окончания, галка у «18 лет · …», поля с «Не знаю» своей
  строкой, две заливные кнопки на S4.5 (так в макете и ките).

## Известные ограничения / TODO
- Всё из followups §9: календарь в `DateField`, справочник ОСП (документы в ОСП — `missingFields`),
  своя доля, предзаполнение телефона и e-mail, подтверждение удаления ребёнка, список и форма
  подач, `editBlock`, красные снимки, `Clock` в `core_contracts`, гонка сохранения после
  `LocalDataReset`.
- Тексты на сверке у дизайнера и клиента — Q24 (6); юридические формулировки S4.2 — клиенту.
- Q28, Q29 открыты — S4.3 сделан по дизайну с `TODO`.
- Дата окончания производства не сверяется с датой возбуждения (правила нет в SPEC).
- Телефон в паре `1fr 1fr` обрезается на 402 (раскладка макета).
- Снимки — только 402 × 874, светлая тема; 360 × 640, крупный шрифт и удвоенная строка — руками.
