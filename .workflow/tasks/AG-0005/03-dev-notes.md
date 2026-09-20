# Заметки разработки — AG-0005

Ветка `feature/AG-0005` от `tech/AG-0004`. В `main` AG-0004 ещё не влита, а без неё нет `DebugMenuEntry`
и `DebugOverlay.entries`. После мержа AG-0004 ветку нужно перебазировать (rebase) на `main`.
Коммиты по шагам плана:

| Коммит | Шаг |
|---|---|
| `d5e96ee` | 1 — каркас, шрифты, тема `Alg*` |
| `8475d6f` | 2 — кнопки и feedback |
| `3ce55d7` | 2+ — `AlertCard` и текстовая кнопка при крупном шрифте |
| `b546115` | 3 — поля, списки, чипы, шапка |
| `c029083` | 4 — тоны статусов и общие блоки |
| `a0c1a4e` | 5 — галерея, тема и пункт дебаг-меню в приложении |
| `3ac9402` | 6 — `check_ui_kit` в analyze |
| `9668409` | 7 — доки |

Diff для ревью: `git diff tech/AG-0004..feature/AG-0005`.

## Что сделано
- **Шаг 1. Каркас и тема.**
  - `modules/ui_kit`: пины как в olamiz (`material_symbols_icons` 4.2960.0, `equatable` 2.1.0, `mocktail` 1.0.5), модуль добавлен в `workspace:` и `dependencies` корня.
  - Шрифты Manrope 400–800 и Inter 400–700 с лицензиями OFL лежат в пакете.
  - Тема: `AlgColors` (light/dark, `ThemeExtension`), `AlgTypography`, `AlgShapes`, `AlgIcons`, `AlgLayout`, `AlgTheme`, доступ через `context.alg`.
  - Тесты: `lerp` и `copyWith`; тема; контраст пар SPEC §2.1 ≥ 4.5 в обеих темах; smoke-снимок шрифтов.
  - Сборка отладочного APK на Flutter 3.47.2 прошла, пины рабочие.
- **Шаг 2. Кнопки и обратная связь.** `AppButton`, `IconCircleButton`, `GlassPanel`, `InfoBanner`, `EmptyState` (действие обязательно), `Toast`, `AlertCard` (оба действия обязательны), `Spinner`, `StepProgress`.
  - Секции галереи «Кнопки» и «Обратная связь», снимки в двух темах и feedback с `textScale 1.3`.
- **Шаг 3. Поля, списки, чипы, шапка.**
  - Компоненты: `AppTextField`, `OtpField` (по умолчанию 6 ячеек), `SheetOptionRow` (вынесен из шита olamiz в отдельный файл), `ChecklistRow`, `AppRadio`, `AppCheckbox`, `FilterPill`, `SegmentedTabs` (2–3 сегмента, `assert`), `ScreenHeader` (`back` + `progress`).
  - ARB: четыре ключа `kitA11y*` в `common_base` — «Назад», «Закрыть», «Код подтверждения», «Убрать фильтр». Владелец согласовал.
  - Снимки `inputs`, `lists`, `navigation` (у навигации ещё с `textScale`).
- **Шаг 4. Статусы и блоки.**
  - Статусы: `AlgStatusTone` + `paletteOf`, `StatusPill` 24/28, `WaitBadge`.
  - Блоки: `StickyActionBar`, `SectionCaps`, `LinkRow`, `KeyValueList`, `MetricStrip`, `ButtonPair`.
  - `AlgShapes.radiusBadge = 6`.
  - Снимки `badges` и `blocks` в двух темах и с `textScale`.
- **Шаг 5. Галерея и приложение.**
  - `UiKitGalleryScreen`, барель `gallery.dart`, 8 секций (секция «Тема» включает `AlgLayout`) и переключатель «Авто / Светлая / Тёмная».
  - `AlimentgoApp`: `theme` / `darkTheme` = `AlgTheme`, режим по системе. Три `// alg-ignore` выше `MaterialApp`, комментарии про D23/D30 переписаны на D40.
  - Пункт «Галерея кита» вынесен в `lib/debug/app_debug_entries.dart` и попадает в `DebugOverlay` только при `_isDebugAvailable`.
  - Тесты: smoke галереи в двух темах, снимок секции «Тема», тема приложения по системе, пункт меню открывает галерею.
- **Шаг 6. Проверка кита.**
  - `tool/check_ui_kit.dart` из olamiz: `alg-ignore`, исключены `ui_kit` и `debug_service`, запрет голого Material за `banMaterialWidgets = false`.
  - Скрипт `analyze:ui` в цепочке `analyze`.
  - `test/tool/check_ui_kit_test.dart` проверяет правило в обоих положениях запрета.
- **Шаг 7. Документация.**
  - `decisions.md`: D40; пометки у D23, D30, D26.
  - `open-questions.md`: Q23 (словарь статусов), Q24 (дизайнеру), пометка у Q20.
  - Новое: `docs/design.md`, `docs/design/tokens.json` + `README.md`.
  - Правки: CLAUDE.md, README.md, followups (§5 закрыт, §1), `golden_tests.md`, `codestyle_and_instruments.md`, `architecture.md`, `install.md`, `design-documentation.md`.
  - Вне git: `_project.md`, `tester.md` и отчёт `docs/tokens-diff.md` в папке задачи.

## Отклонения от плана
| Пункт плана | Что сделано вместо | Почему |
|---|---|---|
| Ветка `feature/AG-0005` от `main` | От `tech/AG-0004` | В `main` нет AG-0004 (`DebugMenuEntry`, `DebugOverlay.entries`); согласовано с владельцем, вариант (б) |
| `AlgColors` = все поля `OlzColors` + семантика из json | Без 10 токенов сплеша и 6 фото/ползунка (`photo*`, `onPhoto`, `thumbShadow`); новых полей нет | Сплеш и фото — olamiz; ни один компонент их не берёт. Семантические тинты json = `tintOf`/`borderOf` по шкале альф, отдельные поля не нужны |
| `AlgTypography` 1:1 | Без `price*`, `fieldCompact*`, `tileLabel`, `searchQuery`, `tabLabel`, `splash*`, `cardTitle` | Olamiz-специфика. `cardTitle` у olamiz (Inter 13) и у дизайнера (Manrope 15/700) — разные стили под одним именем; решить в задаче `CaseCard` (Q24) |
| `AlgLayout`: `screenPaddingX`, `gap`, `minTouch` | Ссылки на `AlgShapes.screenPadding/gridGap/minTouch`, своих констант нет | Не дублировать значения. «Нижний запас 60–80» в токен не вынесен — это диапазон, а не значение |
| Движение «там же, где у olamiz» | `AlgMotion` нет, длительности — константы компонентов | В olamiz так и сделано |
| Перенос `olz_icons_test` | Не перенесён | Он тестирует только таблицу категорий olamiz, которой в `AlgIcons` нет |
| Строки Semantics в шаге 2 | В шаге 3 | Компонентам шага 2 строки не понадобились |
| `lists/list_row.dart` — база для `LinkRow` | `ListRow` не перенесён, `LinkRow` — самостоятельный виджет | `ListRow` тянет `AppSwitch` и параметры шитов olamiz; в SPEC его нет |
| `chips/form_choice_chips.dart` | Не создан: «чипы формы 48» = `FilterPill(variant: ChipVariant.form)` | В olamiz этот вариант уже есть и совпадает со SPEC: 48, `containerHigh`/`primary`, без свечения |
| Переключатель темы галереи «на голом Material» | Свой виджет на токенах, без компонентов кита — как в olamiz | Цель та же: галерея открывается при сломанном компоненте |
| Тест «при `isDebugAvailable` есть пункт» | Тест `appDebugEntries()` (пункт есть и открывает галерею) | Сам гейт — одна строка в `AppBootstrap._buildApp`, в изоляции не тестируется; проверка на устройстве |
| `StickyActionBar`: низ `viewPadding.bottom + 12` | Так и сделано | Отличается от olamiz (там `max(12, viewPadding)`) и от макета (42): на iPhone низ панели 46. Отмечено в `tokens-diff.md` |
| — (не в плане) | `ButtonPair`, раскладка «рядом / столбиком» в `AlertCard` и `StickyActionBar` | При `textScale 1.3` подписи обрезались («Изменить фа…», «Скачать .do…»); выбор владельца, вариант (б) |
| — (не в плане) | `AppButton sm46`: вид 46, тач-зона 48 прозрачными полями | Требование анализа «тач ≥ 48, в том числе у визуально меньших» |
| — (не в плане) | `SegmentedTabs`: тач-зона 48 (вид — пилюля 36), `inMutuallyExclusiveGroup` | Тач ≥ 48 и корректная семантика группы |
| — (не в плане) | У `ButtonVariant.text` поля 12 вместо 26 | При крупном шрифте «Открыть сохранённые» в `EmptyState` обрезалась; у текстовой кнопки поле — только зона нажатия |
| — (не в плане) | Число в `MetricStrip` не переносится — ужимается (`FittedBox`) | «320 / 000 ₽» на двух строках читалось как два числа |
| — (не в плане) | `analysis_options`: `alg_colors.dart` в `metrics-exclude`, `ui_kit/lib/gallery/**` в `no-empty-block.exclude` | Как в olamiz: `copyWith` на 40 `??` — ложная тревога метрики; `_noop` в галерее пусты по смыслу |
| — (не в плане) | `common_base/color_extension.dart`: `olz-ignore` → `alg-ignore` | Хвост переноса AG-0003, всплыл, когда включилась проверка |

## Ключевые решения
- **Варианты вне SPEC остаются в коде** — решение владельца на стадии плана. У каждого варианта doc-комментарий «В alimentgo не используется (SPEC §4): галерея и снимки его не показывают, в экранах не брать». Умолчания переведены на варианты из SPEC: `InfoBanner` → `info`, `Toast` → `neutral`, `IconCircleButton`/`ScreenHeader` → `surface`/`back`.
- **Капс — свойство вида.** `StatusPill`, `WaitBadge` и `SectionCaps` делают `toUpperCase()` у себя; `Semantics(label: исходная строка, excludeSemantics: true)`, чтобы скринридер не читал капс по буквам.
- **`StickyActionBar` принимает `AppButton`, а не `Widget`**: на уровне типов нельзя поставить в панель что-то вне кита. `companion` — только сопровождение, в столбике главное действие встаёт сверху (`ButtonPair.isEndOnTop`).
- **`ButtonPair` меряет подписи по самим кнопкам** (`label`, `labelStyle ?? size.textStyle`, `textScaler`) через `TextPainter`: отдельного списка строк нет, и он не может разойтись с кнопками.
- **`Toast` при `disableAnimations` появляется сразу** (длительность ноль); запуск перенесён из `initState` в `didChangeDependencies`, иначе появление успевало начаться с полной длительностью. В olamiz при этом была анимация на 80 мс.
- **Проверки `MetricStrip`** (2–3 метрики, не больше одного акцента) стоят в `build`, а не в конструкторе: полосу собирают `const`, а `list.length` в константном `assert` недоступен.
- **`ScreenHeader` сам применяет `AlgLayout.headerPadding`.** В olamiz горизонтальные поля задавал экран. Вариант `home` не перенесён (он доменный: `LocationPicker`, колокол), `modal` оставлен как вариант вне SPEC.
- **Галерея держит свою тему и не отдаёт выбор приложению**: `AppThemeBloc` в alimentgo нет, тема приложения системная.
- **Подпись «Код подтверждения», а не «Код из SMS», как в olamiz**: в alimentgo код приходит на почту (SPEC §4). Согласовано.

## Затронутые файлы
- **Новые:**
  - `modules/ui_kit/**`: `lib/theme`, `buttons`, `feedback`, `cards`, `inputs`, `lists`, `controls`, `chips`, `navigation`, `badges`, `sheets`, `gallery`, `gallery.dart`, `ui_kit.dart`; `assets/fonts`; `test/**` со снимками;
  - `lib/debug/app_debug_entries.dart`;
  - `tool/check_ui_kit.dart`;
  - `test/debug/app_debug_entries_test.dart`, `test/tool/check_ui_kit_test.dart`;
  - `docs/design.md`, `docs/design/tokens.json`, `docs/design/README.md`.
- **Правка:**
  - `pubspec.yaml` (`workspace`, `dependencies`, `analyze:ui`), `pubspec.lock`, `analysis_options.yaml`;
  - `lib/alimentgo_app.dart`, `lib/app_bootstrap.dart`, `test/widget_test.dart`;
  - `packages/common_base`: `app_ru.arb` + генерация, `color_extension.dart`;
  - `CLAUDE.md`, `README.md`;
  - в `docs/`: `decisions.md`, `open-questions.md`, `followups.md`, `design-documentation.md`, `install.md`, `code_rules/{architecture,codestyle_and_instruments,golden_tests}.md`.
- **Вне git:** `.workflow/roles/_project.md`, `.workflow/roles/tester.md`, `.workflow/tasks/AG-0005/docs/tokens-diff.md`.

## Проверка
- analyze: `fvm dart run melos run analyze` → код 0 (последний прогон — после шага 6, в шаге 7 менялись только `.md`):
  - `analyze:dart` — No issues;
  - `analyze:dcl` — 0 issues;
  - `analyze:bloc` — 0 issues;
  - `analyze:l10n` — генерация совпадает с ARB;
  - `analyze:ui` — 90 файлов, нарушений нет.
- test: `fvm dart run melos run test` → код 0. `core_contracts` +30, `network` +61, `tokens` +35, `common_base` +54, `debug_service` +75, `ui_kit` **+197**, приложение **+36** (из них 17 — `check_ui_kit`).
- **Проверка кита руками:** временный `lib/zz_probe.dart` с `Color(0xFF123456)`:
  - без подавления — код 1;
  - с `// alg-ignore: проверка подавления` строкой выше — код 0;
  - с `// alg-ignore:` без причины — код 1.

  Файл удалён.
- **Снимки** сгенерированы на macOS и просмотрены глазами (светлая, тёмная, `large_text`): `fonts_smoke`, `theme_*`, `buttons_*`, `feedback_*`, `inputs_*`, `lists_*`, `navigation_*`, `badges_*`, `blocks_*`.
- **Сборка:** `fvm flutter build apk --debug --dart-define=FLAVOR=dev` — собирается (шаги 1 и 5).
- **На устройстве — не прогонялось** (ни iOS, ни Android). Для тестировщика это блокер. Нужно проверить:
  - `FLAVOR=dev` в debug и release: дебаг-меню → «Галерея кита» открывается, переключатель «Авто / Светлая / Тёмная» работает;
  - смена системной темы на лету перекрашивает приложение и не теряет состояние;
  - release `prod`: пункта «Галерея кита» нет;
  - блюр `StickyActionBar` и `GlassPanel` на слабом Android.

  Нижний отступ `StickyActionBar` сейчас виден только в галерее: экраны с панелью появятся в задачах фич.
- **Харнесс:** не запускался — задача не трогает промпт, валидатор и контракт.

## Ревьюверу смотреть особо
- **Отбор при переносе.** Сверить состав `lib/` с SPEC §4–§5. Варианты вне SPEC должны быть помечены и не попадать в галерею: `grep -rn "не используется (SPEC" modules/ui_kit/lib`.
- **`ButtonPair`** (`buttons/button_pair.dart`): эвристика «подпись + 2 × 12 ≤ половина ширины» и замер через `TextPainter` на каждый `build` внутри `LayoutBuilder`. Кнопок две, это дёшево, но это новое поведение относительно olamiz.
- **`AppButton._MinTouch`**: внешний `GestureDetector` на прозрачных полях `sm46`. Нажатие по самой кнопке забирает её `InkWell`, потому что он глубже в дереве. Тест «поля нажимаются, выключенная не нажимается по полям» есть. Стоит посмотреть, нет ли двойного срабатывания на устройстве.
- **`Toast`**: перенос `forward()` в `didChangeDependencies` с флагом `_isShown`.
- **Тёмная тема** — значения olamiz, у дизайнера на экранах её нет. Корректность видна только в галерее, а расхождения с `tokens.json` большие (`glass` .82 против .45).
- **`KeyValueList`**: значение ограничено 62 % ширины строки за вычетом полей; ключ через `Expanded` забирает остаток. На 360 × 640 с крупным шрифтом без overflow — тест есть.
- **`AlgStatusTone.paletteOf`** — единственное место маппинга «тон → цвет». Тест «жёлтый только у `awaitingOtherSide`» держит правило 1.

## Известные ограничения / TODO
- **Доменные паттерны** SPEC §5.2 (`CaseCard`, `StepCard`, `DocRow`, `QuestionCard`, `PlanSkeleton`…) — в задачах фич, кладутся в `ui_kit`.
- **Запрет голого Material** (`banMaterialWidgets`) — включить с первым экраном по дизайну.
- **⏳ Q23** — словарь статусов документа и дела: до ответа кит держит только тоны, enum — в фичах.
- **⏳ Q24** — отдать дизайнеру `docs/tokens-diff.md`: тёмная тема, интерлиньяж и начертания, `cardTitle`, тач 44 у `FactExpanded`, `_ds/`.
- **Снимков на варианты вне SPEC нет** — их поломка не видна, пока их никто не берёт (риск плана, принят).
- **Эталоны снимков — только macOS**, CI нет.
- **Проверка кита читает текст, а не AST**: цвет через переменную не ловит — это ревью. Радиус и отступ числом она не ловит вообще, только цвет и шрифт.
- **Код галереи попадает в release-бинарь**, как и `debug_service`: открывается за рантайм-гейтом.
- **Ветку перебазировать на `main`** после мержа AG-0004.
