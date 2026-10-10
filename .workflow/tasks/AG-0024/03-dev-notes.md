# Заметки разработки — AG-0024

## Что сделано
- **Шаг 1, контракт** (`12723ff`, отдельный коммит `contract:`): в `openapi.yaml` у `facts.debt` новое поле `calc_requested` — `yes | no | null`, `x-pii: false`. `contract_version` не поднимали: по D44 `contract/` ещё нет. Запись — в D64. В architecture §7.2 у полей S4.4 снята пометка «AG-0024».
- **Шаг 2, ядро `alimony_core`:**
  - новая модель `Period { from, to? }` (`to: null` — «по сегодня»);
  - `Enforcement` + `region`, `inFsspDatabase`;
  - `Debt` + `period`, `calcDate`, `calcRequested`;
  - `RuRegion` и `RuRegions`: 89 субъектов, коды ФНС, `byCode`, `search` (подстрока названия без учёта регистра и `ё`/`е`, начало кода).
- **Шаг 3, кит `ui_kit`:**
  - `PickerField.onClear` и `clearLabel` — крестик сброса;
  - `AppSwitch`;
  - иконки `AlgIcons.map` и `AlgIcons.subdirectoryArrowRight`;
  - сверх плана: `FollowUpBlock` и `DateField.hint` (см. отклонения).
  - Всё с образцами в галерее, тестами и снимками.
- **Шаг 4, черновик `EnforcementDraft`:**
  - поля `region`, `inFsspDatabase`, `debtPeriodFrom`, `debtPeriodTo`, `debtPeriodToToday`, `calcDate`, `calcRequested`;
  - геттер `debtPeriod`;
  - `withStatus` стирает ответ о ФССП при «не возбуждено» и вызывает `withCalcOrder`, который стирает скрытую ветку постановления (D47).
- **Шаг 5, форма `EnforcementForm`:**
  - новые поля и методы: `withRegion`, `withFsspChecked`, `withPeriodToToday`, `withCalcRequested`; `withCalcOrder` теперь чистит скрытое;
  - геттеры видимости `showsFsspCheck`, `showsCalcDate`, `showsCalcRequested`;
  - проверки: обязательная сумма (`debtAmountRequired`), правила периода (`periodFromMissing`, `periodToMissing`, `periodOrder`), дата постановления.
- **Шаг 6, маппер фактов:** в патч уходят `enforcement.region`, `enforcement.in_fssp_database`, `debt.period`, `debt.calc_date`, `debt.calc_requested`. Скрытое — явный `null`.
- **Шаг 7, блок и вид S4.4:**
  - четыре новых события;
  - вид по макету: «Проверяли на сайте ФССП?», группа «Отдел судебных приставов» (регион, затем ОСП вручную), период со строкой «По сегодня», ветка постановления в `FollowUpBlock`.
- **Шаг 8, экран выбора региона** `presentation/region_picker/`: блок без юзкейса, вид, экран, роутер `RegionPickerRouter`, регистрация в `IntakeDiModule`.
- **Шаг 9, навигация:**
  - метод `IntakeFlowRouter.pickRegion(context, currentCode:)` → `Future<String?>`;
  - роут `RegionPickerRoute` с путём `/intake/region`, враппер, `RegionPickerRouterImpl` (возвращает код через `maybePop`).
- **Шаг 10, ARB:** строки S4.4 и экрана региона. Черновые помечены «Черновик, ⏳ Q55».
- **Шаг 11, тесты:** форма, блок, вид, маппер, черновик и старый JSON, блок и вид выбора региона, навигация (роут и выбор региона поверх анкеты). Снимки — см. «Проверка».
- **Шаг 12, документы:**
  - D64 — пункт S4.4 переписан по итогам разработки;
  - `design-documentation.md` — S4.4 и новый экран S4.4-region;
  - `design.md` — `PickerField`, `DateField`, `AppSwitch`, `FollowUpBlock`;
  - Q44 обновлён, в Q55 добавлены пункты (15) и (16);
  - `CLAUDE.md`.

## Отклонения от плана
| Пункт плана | Что сделано вместо | Почему |
|---|---|---|
| `RuRegions` — порядок по Конституции, ст. 65 | По алфавиту без «Республика» в начале (Адыгея, Алтай, Алтайский край…) | Так в макете: «все субъекты по алфавиту ключевого слова» |
| Перенос `AppSwitch` из Olamiz DS | Написан с нуля по спеке из `_ds_bundle.js`: 48×29, бегунок 23, 160 мс | Flutter-исходника Olamiz на диске нет, есть только веб-бандл DS |
| Кит: `PickerField.onClear`, `AppSwitch`, иконка `map` | Плюс `FollowUpBlock`, `DateField.hint`, `AlgIcons.subdirectoryArrowRight` | В макете зависимый вопрос — отдельная подложка со стрелкой, а «По» при «По сегодня» показывает «Сегодня». Цвета в экране задавать нельзя (`check_ui_kit`), поэтому это пошло в кит |
| Вид S4.4: поля встраиваются в текущий порядок | Пристав и начальник ОСП подняты выше группы ОСП. Добавлен капс «Отдел судебных приставов» | Порядок и группировка как в макете |
| Крестик в `PickerField` — внутри строки поля | Крестик лежит поверх поля в `Stack` | Внутри `excludeSemantics` поля крестик пропадал для скринридера, а без `excludeSemantics` подпись поля отрывалась от нажатия |
| `EnforcementForm.copyWith` с новыми полями | Ответы-переключатели (ФССП, «запрашивали», «по сегодня», постановление) собираются полным конструктором | `copyWith` вышел за метрику `cyclomatic-complexity: 15`. Кроме того, у nullable-ответа `copyWith` не отличит «снять» от «не менять» |

## Ключевые решения
- **Период в черновике хранится тремя полями** («с», «по», флаг «по сегодня»), а не готовым `Period`. Черновик сохраняется и без проверки, и незаконченный ввод периода не должен теряться. `Period` собирает геттер `debtPeriod`, его же берёт маппер.
- **«По сегодня» по умолчанию выключен:** на пустом кадре макета `swOff`.
- **`debt.period.to: null` в merge-patch (RFC 7396) удаляет ключ.** При чтении `Period.to` это тот же `null`, то есть «по сегодня», так что смысл сохраняется. Комментарий есть в маппере.
- **Неизвестный код региона** (например, после правки списка) показывается в поле кодом, без названия, и не падает.
- **Ответы «да / нет»** (`in_fssp_database`, `calc_requested`) используют `YesNoUnknown`, но экран предлагает только два чипа — `unknown` не ставится.
- **Список регионов — константа в ядре,** а не в `intake`: связка «код → название» понадобится S9, плану и бэкенду.

## Затронутые файлы
- **Контракт и документы:**
  - `docs/api/openapi.yaml`
  - `docs/decisions.md` (D64)
  - `docs/architecture.md` (§7.2)
  - `docs/design-documentation.md`
  - `docs/design.md`
  - `docs/open-questions.md` (Q44, Q55)
  - `CLAUDE.md`
- **`modules/alimony_core`:**
  - `models/period.dart` (новый), `models/enforcement.dart`, `models/debt.dart`
  - `domain/ru_region.dart`, `domain/ru_regions.dart` (новые)
  - `alimony_core.dart`
  - тесты: `models/period_test.dart`, `domain/ru_regions_test.dart`, `models/facts_test.dart`
- **`modules/ui_kit`:**
  - `inputs/picker_field.dart`, `inputs/date_field.dart`
  - `controls/app_switch.dart`, `cards/follow_up_block.dart` (новые)
  - `theme/alg_icons.dart`, `ui_kit.dart`
  - галерея: `form_fields_section.dart`, `inputs_section.dart`
  - тесты: `inputs/form_fields_test.dart`, `inputs/app_switch_test.dart`, снимки `inputs_light.png`, `form_fields_light.png`
- **`modules/intake`:**
  - `domain/entities/enforcement_draft.dart`
  - `presentation/enforcement/*`
  - `presentation/region_picker/*` (новый)
  - `presentation/shared/intake_error*.dart`
  - `presentation/flow/intake_flow_view.dart`
  - `router/intake_flow_router.dart`, `router/region_picker_router.dart` (новый)
  - `data/mapper/facts_patch_mapper.dart`
  - `di/intake_di_module.dart`, `intake.dart`
  - тесты и `test/support/*`
- **`modules/navigation`:**
  - `router_impls/intake_flow_router_impl.dart`, `router_impls/region_picker_router_impl.dart` (новый)
  - `screen_wrappers/region_picker_screen_wrapper.dart` (новый)
  - `routes/app_router.dart` и `.gr.dart`
  - тесты `routes/app_router_test.dart`, `routes/intake_flow_test.dart`
- **`packages/common_base`:** `localization/app_ru.arb` и сгенерированная локализация.

## Проверка
- **`fvm dart run melos run analyze`** — чисто: analyzer, `check_l10n`, `check_ui_kit` (611 файлов), `bloc lint`. Метрики `dart_code_linter` выдают предупреждения, которые были до задачи (`PlanGrouping`, `SubmissionForm._copy` и др.); от этой задачи новых нет.
- **`fvm dart run melos run test`** — зелёный везде, кроме `auth` и `ui_kit`. Это известный дрейф рендера goldens, к задаче не относится: в `ui_kit` до задачи было `+298 -16`, после — `+317 -16`.
  - Счётчики по пакетам, затронутым задачей:

    | Пакет | Результат |
    |---|---|
    | `alimony_core` | `+77` |
    | `intake` | `+527` (до последней правки формы) |
    | `navigation` | `+84` |
    | `enforcement` после последней правки | `+63` |

- **Снимки, обновлённые осознанно:**
  - `ui_kit/test/inputs/goldens/inputs_light.png` и `form_fields_light.png` — новые образцы; поверхность `inputs` — 3230 по высоте;
  - `intake/.../enforcement/goldens/` — пересняты: `opened`, `closed`, `not_opened` и новый `debt_required`, все на поверхности 402×1900, потому что шаг длиннее экрана;
  - `intake/.../region_picker/goldens/` — новые: `list`, `search`, `empty`.
- **На устройстве не прогонялось.** Ни против Mockoon, ни в каком `APP_MODE` — в этой сессии нет устройства. Для тестировщика это блокер. Пройти:
  - S4.4 в трёх статусах;
  - переключить ответ о постановлении туда и обратно и убедиться, что скрытое значение не возвращается;
  - выбрать, сменить и сбросить регион;
  - включить и выключить «По сегодня»;
  - нажать «Дальше» с пустой суммой, в том числе в деле, сохранённом до задачи;
  - проверить в инспекторе, что патч `facts` уходит на сервер с новыми ключами.
- **Харнесс не запускался и не нужен:** промпт, валидатор и контракт хода не менялись. Новые поля уйдут в модель, когда появятся `Pseudonymizer` и `PromptBuilder`.

## Ревьюверу смотреть особо
- `PickerField`: крестик в `Stack` поверх поля — проверить семантику и то, что тап по крестику не открывает выбор. Тесты на это есть.
- `EnforcementForm`: ответы собираются полным конструктором в нескольких методах — длинно, но каждое поле задано явно. Проверить, что ни одно поле не потерялось; тест «из черновика и обратно» покрывает все поля.
- `EnforcementDraft.withStatus` теперь вызывает `withCalcOrder`. Черновик со старым `hasCalcOrder` без ответа на ветку стирает обе ветки — это ожидаемо.
- Правила периода в `_periodErrors`: сначала ошибки формата, затем неполнота, затем порядок дат.
- Список `RuRegions`: состав и коды не подтверждены клиентом.
- Анкета теперь требует сумму долга. Тесты флоу и навигации, проходившие S4.4 пустым, получили черновик с суммой.

## Известные ограничения / TODO
- **Ждут ответов клиента (Q55):**
  - К2 — обязательность региона и поле «район»;
  - К13 — формат периода (возможно, уберём «По» или «По сегодня»);
  - (15) — состав и коды субъектов;
  - (16) — адрес ссылки «Проверить в базе ФССП», до ответа ссылки нет.
- **Черновые тексты в ARB (⏳ Q55, Д-75):** «Выберите регион», «Сбросить регион», «Период задолженности · необязательно», «По сегодня», ошибки суммы и периода, подпись крестика поиска.
- **Риск валидатора:** пропустит вопрос q1_2 при `status: not_opened`, потому что `in_fssp_database: null`. Защищают только правила клиента (из анализа).
- **Шапка «шаг N из 6» и S4.6** — AG-0025; анкета пока «из 5».
- **Справочника ОСП нет** (D55): регион ОСП не фильтрует и не сбрасывает, в отличие от макета.

## Исправления по ревью/тестам (итерация 1)
Исправлено только критичное замечание — по просьбе владельца. Незначительные не трогал.

- **[x] Обход обязательной суммы через черновик на S4.5** (`c7a911a`). Исправлено по варианту 1 из ревью.
  - В `IntakeDraft` добавлен геттер `resumeStep`: если черновик стоит дальше S4.4, а `enforcement.debtAmount == null`, анкета открывается на S4.4. В остальных случаях — на `step`, как раньше.
  - `IntakeFlowBloc._onStarted` открывает анкету на `draft.resumeStep`.
  - До S4.5 и ситуации теперь можно дойти только через «Дальше» на S4.4, а там сумма проверяется.
  - Указатель `step` в черновике не переписывается: обновится, когда человек сохранит S4.4.
  - Тесты:
    - `IntakeDraft.resumeStep` (`intake_draft_test`);
    - вход флоу-блока с черновиком на S4.5 без суммы → S4.4 (`intake_flow_bloc_test`);
    - флоу-экран: старый черновик на S4.5 без суммы открывается на S4.4, «Дальше» показывает ошибку, ситуация не открывается (`intake_flow_screen_test`).
  - Тестовая обвязка:
    - `IntakeHarness.pumpStep` для шагов после S4.4 подставляет в черновик сумму, чтобы тесты S4.5 не скатывались на S4.4; `fillDebtAmount: false` — проверить сам возврат;
    - фикстуры с черновиком на S4.5 в `intake_flow_bloc_test` и `navigation/test/routes/intake_flow_test.dart` получили сумму.
  - Документ: в `design-documentation.md` (S4.4) дописано правило возврата на S4.4.

- **Не исправлял (незначительные, вне просьбы):**
  - [ ] `calc_requested: 'unknown'` из битого черновика уходит на сервер — из интерфейса не получить.
  - [ ] Шрифт и цвет в `_Question` и `_SwitchRow` заданы в экране, а не через кит.
  - [ ] Шум перегенерированного `submission.g.dart`.

- **Проверка:**
  - `fvm dart run melos run analyze` — чисто;
  - `fvm dart run melos run test` — падают только `auth` и `ui_kit`: известный дрейф goldens, к задаче не относится;
  - `intake` `+532`, `navigation` `+84`.
- **На устройстве не прогонялось.** Сценарий для тестировщика: дело, сохранённое до задачи на S4.5 без суммы → «Изменить» → анкета должна открыться на S4.4, и «Дальше» без суммы не пропускает.

