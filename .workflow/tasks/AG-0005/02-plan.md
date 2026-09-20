# План реализации — AG-0005

## Подход
Кит `modules/ui_kit` переносится из `olamiz/modules/ui_kit` копией с механическим переименованием
(`Olz*` → `Alg*`, `olz_*.dart` → `alg_*.dart`, `olz-ignore` → `alg-ignore`), затем идёт отбор.
Переносим только нужные компоненты и их внутренние зависимости. Новое пишется поверх: тоны статусов,
`AlgLayout`, общие блоки из SPEC §5. Галерея и проверка правила кита — тоже по образцу olamiz.

Почему так:
- Код olamiz уже покрыт тестами и снимками, дизайнер строил спеку по его именам, автор у обоих проектов один.
- Переписывать с нуля дольше, риск разъехаться со спекой выше.

Отвергнуто:
- **Общий пакет для olamiz и alimentgo.** Продукты и циклы релизов разные. Каждое изменение пришлось бы
  согласовывать между двумя проектами, это дороже, чем растущее расхождение копий.
- **Генератор токенов из `tokens.json`.** Значения правят редко, генератор — лишняя поддержка
  (решение анализа).

Отклонение от анализа (решение владельца на стадии плана): **варианты компонентов вне SPEC §4 остаются в коде.**
Пример — `ButtonVariant` сверх `primaryGlow/primary/secondary/text`, `InfoBanner.warning`.
- Галерея и golden-снимки показывают только варианты из SPEC.
- У вариантов вне SPEC — doc-комментарий «в alimentgo не используется (SPEC §4 / §7)», у `warning` — ссылка на правило 3.
- Физически вырезать можно позже, отдельной задачей, если ревью экранов покажет, что их берут.
- В D40 это записывается явно.

Ветка — `feature/AG-0005` от `main`, коммиты `[AG-0005] …`, squash при мерже. Снимки goldens эталонные
для macOS: сверяются локально, CI нет, допуск сравнения не вводим.

## Шаги
Каждый шаг — отдельный коммит, после каждого `melos run analyze` и `melos run test` зелёные.

1. **Каркас пакета и тема** — `[AG-0005] ui_kit: каркас, шрифты, тема Alg*`
   - `modules/ui_kit` по образцу `olamiz/modules/ui_kit/pubspec.yaml`: те же пины
     (`material_symbols_icons: 4.2960.0`, `equatable: 2.1.0`, `mocktail: 1.0.5`), `resolution: workspace`,
     зависимость от `common_base`. `analysis_options.yaml` — как у соседних модулей.
   - Добавить в `workspace:` и в `dependencies` корневого `pubspec.yaml`.
   - Проверить сборкой на Flutter 3.47.2 из `.fvmrc`: `fvm flutter build apk --debug` или запуск на устройстве.
   - Шрифты: `assets/fonts/` из olamiz (Manrope 400–800, Inter 400–700, `OFL-*.txt`), блок `fonts:` 1:1.
   - `lib/theme/`: `alg_colors.dart`, `alg_typography.dart`, `alg_shapes.dart`, `alg_icons.dart`,
     `alg_theme.dart` (включая движение — там же, где у olamiz), `alg_theme_context.dart` (`context.alg`).
     Примитивы — из кода olamiz 1:1.
   - Семантика статусов (`tertiary/onTertiary`, `tint*/border*`, `accentText`, `neutralTintFill` и т. п.)
     берётся из `tokens.json` (`colors.light/dark`). Нет в `OlzColors` — добавить поле, в `lerp`, в `props`.
     Тинты — только через шкалу альф `tokens/README.md`.
   - `alg_layout.dart` — `abstract final class AlgLayout` с константами из `tokens.json.layout`:
     `screenPaddingX 20`, `gap 12`, отступы шапки/корневой шапки, `progressGapTop 10`,
     отступы липкой панели без нижних 42 (см. риски), `twoUpGap 10`, `minTouch 48`.
     Не `ThemeExtension`: значения от темы не зависят.
   - `lib/ui_kit.dart` — барель без галереи.
   - Тесты — перенос `olz_colors_test`, `olz_theme_test`, `olz_icons_test`:
     - `lerp(t: 1) == other` для каждого расширения;
     - контраст текст/фон ≥ 4.5 для пар из SPEC §2.1 в обеих темах;
     - `fonts_smoke_golden_test`.
   - `test/flutter_test_config.dart` (шрифты `packages/ui_kit/…` + `MaterialSymbolsRounded`,
     `AppDateFormat.ensureInitialized`) и `test/support/pump_kit.dart` — из olamiz.

2. **Кнопки и обратная связь** — `[AG-0005] ui_kit: кнопки и feedback`
   - `buttons/app_button.dart`, `buttons/icon_circle_button.dart`.
   - `feedback/`: `info_banner`, `empty_state`, `toast`, `alert_card`, `spinner`, `step_progress`,
     `pulsing_dot` — только если нужен кому-то из перечисленных.
   - Общая зависимость — `cards/glass_panel.dart`.
   - `EmptyState`: действие — обязательный параметр (`required`), как требует SPEC §4.
   - Строки Semantics — ARB в `common_base` (`kit*`, пока 2–5 ключей), затем `melos run l10n`.
   - `MediaQuery.disableAnimations`: шиммер, тост, `PulsingDot` не движутся, состояние ставится сразу.
   - Тесты: `buttons_golden_test`, `feedback_golden_test` — light/dark + `textScale` для feedback.
     Widget-тесты: `disabled` у кнопки (нет `onTap`, тач ≥ 48), `error` у `AlertCard` (два действия),
     тост без анимации при `disableAnimations`.

3. **Ввод, списки, чипы, навигация** — `[AG-0005] ui_kit: inputs, lists, chips, header`
   - `inputs/app_text_field.dart` (56/16, `default`/`error`), `inputs/otp_field.dart` (6 ячеек).
   - `lists/checklist_row.dart`, `lists/list_row.dart` (база для `LinkRow`), `controls/app_radio.dart`,
     `controls/app_checkbox.dart`.
   - `SheetOptionRow` в olamiz живёт в `sheets/bottom_sheet_scaffold.dart`. Вынести в `lists/sheet_option_row.dart`
     без самого шита: шит в SPEC не заявлен.
   - `chips/filter_pill.dart`, `chips/segmented_tabs.dart` (2–3 сегмента, `assert`).
   - `navigation/screen_header.dart`: вариант `back` с подзаголовком и `StepProgress` снизу.
     `LocationPickerVariant` и прочее доменное olamiz не переносим.
   - Тесты: goldens `inputs`, `lists`, `navigation` (light/dark, `navigation` + `textScale`).
     Widget-тесты: `focused` и `error` у поля и OTP, `selected` у `FilterPill`/`SegmentedTabs`/`SheetOptionRow`/`ChecklistRow`,
     тач-зона ≥ 48 у строк 40.

4. **Статусы и общие блоки** — `[AG-0005] ui_kit: тоны статусов и общие блоки`
   - `badges/alg_status_tone.dart` — `enum AlgStatusTone { awaitingOtherSide, needsUser, inProgress, done, deadEnd }`
     + расширение «тон → заливка/граница/текст» по SPEC §2.1.
   - `badges/status_pill.dart` — `StatusPill(label, tone, size: StatusPillSize.s24|s28)`,
     геометрия по `olamiz/.../status_badge.dart` и SPEC §2.4. Капс — `label.toUpperCase()` в виджете,
     подпись приходит снаружи.
   - `badges/wait_badge.dart` — `WaitBadge(label)`, иконка `schedule` 14, `tertiary`.
     Единственный жёлтый в ките, в doc-комментарии — правило 1 SPEC §7.
   - `sheets/sticky_action_bar.dart` — адаптация `sticky_bottom_bar`:
     - `containerLow` 94 % + грань сверху + blur 20;
     - одна `AppButton primaryGlow lg54` и `caption` по центру под ней;
     - низ — `MediaQuery.viewPadding.bottom` + собственный отступ панели.
   - `lists/section_caps.dart` (из `section_header`, стиль `caps`, счётчик через точку).
   - `lists/link_row.dart` (h 48, `rowTitle accentText`, мета, `chevron_right` 20, флаг `muted`).
   - `lists/key_value_list.dart` — ключ слева, значение ≤ 62 % справа, линии с отступом 14,
     значение может быть виджетом (под `WaitBadge`).
   - `cards/metric_strip.dart` — 2–3 метрики, волосяные разделители, «—» подставляет вызывающий.
   - `chips/form_choice_chips.dart` — «чипы формы 48»: `containerHigh` / `primary` при выборе, single-select.
   - Тесты: goldens `badges` и `blocks` (light/dark/`textScale`). Widget-тесты:
     - пилюля капсит подпись, но не меняет строку;
     - `StickyActionBar` учитывает `viewPadding`;
     - `selected` у чипов формы;
     - 360 × 640 и удвоенная строка без overflow у `KeyValueList` и `LinkRow`.

5. **Галерея, тема приложения, дебаг-меню** — `[AG-0005] ui_kit: галерея; тема и пункт дебаг-меню в приложении`
   - `lib/gallery.dart` + `lib/gallery/` из olamiz: `ui_kit_gallery_screen.dart`, `gallery_section.dart`,
     секции `theme` (все токены цвета/типографики/формы/`AlgLayout`) · `buttons` · `feedback` · `inputs` ·
     `lists` · `navigation` · `badges` · `blocks`.
   - В секциях только варианты из SPEC. Демо-тексты — хардкод ru.
   - Переключатель «Авто / Светлая / Тёмная» собран на голом Material, не на ките (как в olamiz).
   - Секции золотых тестов шагов 2–4 — это те же виджеты секций. Если секции появляются раньше галереи,
     они создаются в своих шагах, а здесь только собираются в экран.
   - `lib/alimentgo_app.dart`:
     - `theme: AlgTheme.light()`, `darkTheme: AlgTheme.dark()`, `themeMode: ThemeMode.system`;
     - поправить комментарии класса и `_StartupFailedScreen` (D23/D30 → D40);
     - на `Colors.white`/`TextStyle` выше `MaterialApp` — `// alg-ignore: выше MaterialApp темы нет`.
   - `lib/app_bootstrap.dart`: `_debugEntries(navigatorKey)` → `DebugMenuEntry("Галерея кита", builder: UiKitGalleryScreen)`
     по образцу `olamiz/lib/app_bootstrap.dart:137`. Передаётся в `DebugOverlay(entries: …)` только при `_isDebugAvailable`.
     Убрать комментарий-заглушку. `debug_service` от кита не зависит.
   - Тесты: `test/gallery/ui_kit_gallery_screen_test.dart` — смоук в обеих темах, переключатель темы.
     В приложении: тест «при `isDebugAvailable` есть пункт «Галерея кита»» — если `_debugEntries` вынести
     в тестируемую функцию. Иначе — проверка на устройстве (см. критерии).

6. **Проверка правила кита** — `[AG-0005] tool: check_ui_kit в analyze`
   - `tool/check_ui_kit.dart` из olamiz:
     - исключения `modules/ui_kit/`, `modules/debug_service/`;
     - подавление `// alg-ignore: причина`, без причины подавление не работает.
   - Правило «голый Material» остаётся в коде за константой `_banMaterialWidgets = false`
     с комментарием «включается с первым экраном по дизайну (D40)».
   - `pubspec.yaml`: скрипт `analyze:ui` (`fvm dart tool/check_ui_kit.dart`, без `dart run` — как `analyze:l10n`),
     добавить в цепочку `analyze`.
   - Проверить руками: временный `Color(0xFF…)` в `lib/` — `analyze` падает; с `alg-ignore: …` — проходит.

7. **Документация** — `[AG-0005] docs: D40, design.md, токены, CLAUDE.md`
   - `docs/decisions.md` — D40:
     - кит на базе Olamiz DS, префикс `Alg*`, компоненты под именами SPEC;
     - пересматривает D30, уточняет D23 (Material под `AlgTheme`, проверка пока только цвет и шрифт);
     - варианты вне SPEC оставлены в коде;
     - источник истины токенов — Dart.
     - У D30 и D23 пометки «пересмотрено/уточнено D40».
   - `docs/open-questions.md`:
     - Q23 — словарь статусов (дизайнер vs `architecture.md` §7.1);
     - пометка у Q20;
     - пункт дизайнеру про тач 44 у `FactExpanded`.
   - `docs/design.md` — из `SPEC.md` под именами `Alg*`: основания, тоны, каркас, правила применения, чек-лист.
     §2.2–2.3 (DocStatus/CaseStatus) — со ссылкой на Q23, не как решение.
   - `docs/design/tokens.json` (+ `README.md` про шкалу альф) — справочник с пометкой «источник истины — `modules/ui_kit/lib/theme`».
   - `CLAUDE.md`:
     - стек «Дизайн»;
     - состав `ui_kit` в структуре репо — актуальный список;
     - доменные паттерны — «появляются в задачах фич».
   - `.workflow/roles/_project.md` — та же строка про D30.
   - `docs/followups.md` §5 — закрыть: кит есть. Остаются доменные паттерны и включение запрета Material.
   - `docs/code_rules/golden_tests.md` — убрать «появится с дизайном», указать темы light/dark и что эталоны — macOS.
   - Отчёт сверки токенов: `.workflow/tasks/AG-0005/docs/tokens-diff.md` — расхождения `tokens.json`
     с кодом по группам (тёмная тема, интерлиньяж, shimmer, outline, альфы) для дизайнера.

## Затрагиваемые модули и файлы
- **Новые:**
  - `modules/ui_kit/**` (theme, buttons, feedback, inputs, lists, chips, navigation, badges, cards, sheets, gallery, test, assets/fonts);
  - `tool/check_ui_kit.dart`;
  - `docs/design.md`, `docs/design/tokens.json`, `docs/design/README.md`.
- **Правка:**
  - `pubspec.yaml` (workspace, dependency, `analyze:ui`);
  - `lib/alimentgo_app.dart`, `lib/app_bootstrap.dart`;
  - `packages/common_base` ARB + сгенерированная локализация;
  - `CLAUDE.md`, `.workflow/roles/_project.md`;
  - `docs/decisions.md`, `docs/open-questions.md`, `docs/followups.md`, `docs/code_rules/golden_tests.md`.
- **Переиспользуем из olamiz:** `modules/ui_kit/lib/**` (см. шаги), `test/support/pump_kit.dart`,
  `test/flutter_test_config.dart`, `tool/check_ui_kit.dart`, `lib/app_bootstrap.dart:137` (подключение галереи).
- **Не трогаем:** `modules/debug_service` (API `DebugMenuEntry`/`DebugOverlay.entries` уже есть), `modules/tokens`
  (это auth-токены, к дизайну не относится).

## Вне scope
- Доменные паттерны SPEC §5: `CaseCard`, `CaseSummaryCard`, `FactRow`, `FactExpanded`, `HistoryTimeline`, `CallToPlan`,
  `SituationField`, `PlanSkeleton`, `QuestionCard`, `StepCard`, `DocRow`, `DocPreviewCard`, `SubmissionCard`,
  `RequirementsCard`, `RuleChips`, `PickerField`, условный шаг. Они делаются в задачах фич, но кладутся в `ui_kit`.
- Enum `DocStatus`/`CaseStatus` и маппинг статус → тон — в фичах, после Q23.
- Перевод экранов предпроекта на кит: D23 в силе.
- Включение запрета голых Material-виджетов.
- Шиты (`bottom_sheet_scaffold`, `expandable_sheet_scaffold`), таб-бар, календарь, медиа, карточки каталога olamiz.
- Физическое удаление вариантов вне SPEC.
- Генератор токенов, CI для goldens.

## Риски и запасные варианты
- **Объём (~25 виджетов + снимки).** Каждый шаг — свой коммит, его можно ревьюить отдельно. Если шаг 4 разрастается —
  разбить: сначала статусы, потом блоки.
- **Варианты вне SPEC в коде** — соблазн для фич взять `warning` или лишнюю кнопку. Держат doc-комментарии,
  галерея их не показывает, на ревью фич — чек-лист SPEC §9. Если начнут протекать — удалить отдельной задачей.
- **Непокрытый код:** снимков на варианты вне SPEC нет. Их ломка не видна, пока их никто не использует — это приемлемо.
- **Расхождение `tokens.json` с кодом olamiz.** Правило анализа: примитивы — код, семантика — json.
  Всё спорное — в `tokens-diff.md` дизайнеру, без блокировки.
- **Goldens зависят от macOS** (рендер шрифтов). Эталоны генерирует и сверяет только мак. Если появится CI на Linux —
  отдельные эталоны или теги, отдельной задачей.
- **Блюр `StickyActionBar`/стекла на слабых Android.** В olamiz `BackdropFilter` уже живёт.
  Если на устройстве проседает — флаг без блюра при `disableAnimations`/низкой производительности, заливка 94 % читаема и без блюра.
- **Нижний отступ 42 — это рамка макета.** В коде: `viewPadding.bottom` + 12. Проверить на Android с кнопочной
  навигацией и на iPhone с home-индикатором и без него.
- **Пины `material_symbols_icons` и шрифтов** на Flutter 3.47.2 — проверяются сборкой на шаге 1.
  В olamiz та же версия Flutter — риск низкий.
- **Проверка текстом, а не AST**, пропускает цвет через переменную — ловится на ревью (как в olamiz).

## Критерии готовности
- `fvm dart run melos run analyze` чистый, включая новый `analyze:ui`. Временный `Color(0xFF…)` в `lib/` его роняет,
  `// alg-ignore: причина` — пропускает.
- `fvm dart run melos run test` зелёный:
  - goldens всех секций в light и dark, `textScale` у feedback/navigation/badges/blocks, шрифты из пакета;
  - `lerp(t: 1) == other` у всех расширений;
  - контраст по SPEC §2.1;
  - widget-тесты `disabled` / `error` / `focused` / `selected`;
  - тач-зона ≥ 48;
  - 360 × 640 и удвоенная строка без overflow;
  - `disableAnimations`;
  - смоук галереи в обеих темах.
- Каждый публичный виджет кита есть в галерее; в галерее только варианты из SPEC.
- На устройстве (`FLAVOR=dev`, debug и release `dev`), iOS и Android:
  - дебаг-меню → «Галерея кита» открывается, переключатель темы работает;
  - смена системной темы на лету перерисовывает приложение без потери состояния;
  - `StickyActionBar` не залезает под системную навигацию.
  - Release `prod`: пункта нет.
- Экраны приложения (пока пустой `Scaffold`) получают фон и шрифты `AlgTheme`.
- Документация: D40 записан, у D23/D30 пометки, Q23 заведён; `design.md`, `docs/design/tokens.json`, CLAUDE.md,
  `_project.md`, followups §5, `golden_tests.md` обновлены; `tokens-diff.md` лежит в папке задачи.
