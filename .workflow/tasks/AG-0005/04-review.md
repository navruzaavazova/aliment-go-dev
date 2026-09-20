# Ревью — AG-0005

## Вердикт
**Нужны исправления.** Блокеров нет: перенос кита аккуратный, запреты `CLAUDE.md` не затронуты, analyze и test
зелёные. Четыре важных замечания дешёвые, но выстрелят в первых же фичах: `ButtonPair` при кнопках
с иконкой, `StickyActionBar` над клавиатурой, тост не слышен скринридеру, дыра в проверке кита через `copyWith`.

## Замечания
### Критичные (блокируют)
- нет

### Важные
- [ ] `modules/ui_kit/lib/buttons/button_pair.dart:71` — `_labelWidth` меряет только текст подписи. Не учтены
  иконка `leading` (`AlgShapes.iconSm` + `_leadingGap` = 30), спиннер при `isLoading`/`isBusy` и поля кнопки.
  Где стреляет: пара из SPEC «Поделиться» + «Скачать .docx» с иконками. Замер решает «влезает», кнопки встают
  в строку, подпись обрезается многоточием — то, что `ButtonPair` и должен был лечить. Фикс: прибавлять
  ширину иконки и промежутка, когда есть `leading` или спиннер; тест на пару с `leading` при `textScale 1.3`.
- [ ] `modules/ui_kit/lib/sheets/sticky_action_bar.dart:62` — низ панели = `viewPadding.bottom` + 12.
  `viewPadding` при открытой клавиатуре не обнуляется. Где стреляет: панель едет над клавиатурой (S5: поле
  ситуации + «Разобрать ситуацию»). На iPhone между клавиатурой и кнопкой появляется пустая полоса 34 + 12.
  Комментарий в коде обосновывает обратное («подпрыгнет»), но это верно, только если панель прижата к низу
  экрана под клавиатурой. Решить, как фичи кладут панель (`Scaffold.bottomNavigationBar` или колонка `body`),
  и под это выбрать `viewPadding` или `padding`. Решение зафиксировать в doc-комментарии и в `docs/design.md`.
- [ ] `modules/ui_kit/lib/feedback/toast.dart:161` — у `Toast` нет `Semantics(liveRegion: true)`.
  Где стреляет: тост вставляется в `Overlay` молча, TalkBack и VoiceOver его не объявляют. По SPEC §6 тост —
  единственный канал офлайн-уведомления на S2. Обернуть плашку в `Semantics(liveRegion: true, …)`
  и добавить widget-тест на флаг.
- [ ] `tool/check_ui_kit.dart:77` — `fontSize` / `fontWeight` / `fontFamily` ловятся только внутри
  `TextStyle(`. Где стреляет: `AlgTypography.row.copyWith(fontSize: 20)` проходит молча, хотя `copyWith` —
  разрешённый и самый вероятный путь обойти правило. Ловить эти аргументы вне кита везде (или внутри
  `copyWith(` тоже) и добавить кейс в `test/tool/check_ui_kit_test.dart`.

### Незначительные
- [ ] `modules/ui_kit/lib/sheets/sticky_action_bar.dart:38`, `modules/ui_kit/lib/navigation/screen_header.dart:51` —
  инварианты SPEC держатся только комментариями: у `StickyActionBar.action` «всегда `primaryGlow lg54`»
  (правило 4), у `ScreenHeader back` «всегда с подзаголовком» (§4). Два `assert` дешевле ревью каждой фичи.
- [ ] `modules/ui_kit/lib/feedback/alert_card.dart:105` — кнопки `primary sm46` + `secondary sm46`. Таких
  сочетаний нет в SPEC §4 (`primary lg54`, `secondary md50`). Сверить с дизайнером (добавить в `tokens-diff.md`)
  или пометить отклонение в doc-комментарии.
- [ ] `lib/alimentgo_app.dart:48` — пока идёт старт, держится `ColoredBox(color: Colors.white)`. С тёмной темой
  это белая вспышка на старте в тёмной системе. Брать цвет по `platformBrightness` (`AlgColors.light/dark.background`
  допустимы выше `MaterialApp` — см. doc `AlgColors`).
- [ ] `modules/ui_kit/lib/theme/alg_theme.dart:37` — `AlgTheme.overlayStyle` нигде не применяется. В тёмной теме
  без `AppBar` иконки статус-бара могут остаться тёмными. Подключить в корне (`AnnotatedRegion`) или убрать
  как мёртвый код.
- [ ] `CLAUDE.md:47` — в структуре репо у `lib/` не упомянута новая `lib/debug/` (`app_debug_entries.dart`).

## Что проверено и ок
- **Прогоны:** `fvm dart run melos run analyze` — код 0 (dart: No issues, dcl: 0, bloc: 0, l10n ок,
  `analyze:ui` — 90 файлов без нарушений). `fvm dart run melos run test` — код 0: core_contracts +30,
  network +61, tokens +35, common_base +54, debug_service +75, ui_kit +197, приложение +36. Совпадает с dev-notes.
- **Запреты `CLAUDE.md`:** ключ, ПДн, `facts`, контракт, материалы клиента не затронуты. Строки кита
  (Semantics) — 4 ключа `kitA11y*` в ARB `common_base`, генерация свежая. Хардкод ru — только в галерее
  и `assert`-сообщениях. Госуслуг и обещаний результата в текстах нет.
- **Слои и зависимости:** `ui_kit` → `common_base`. `debug_service` от кита не зависит. Пункт «Галерея кита»
  подключается в composition root через `appDebugEntries()` только при `_isDebugAvailable`, DI-контейнер вне
  разрешённых мест не вызывается.
- **Отбор по SPEC:** состав `lib/` соответствует SPEC §4–§5 (без доменных паттернов). Варианты вне SPEC помечены
  doc-комментарием и в галерею не попали (проверено grep по `lib/gallery`).
- **Статусы:** маппинг «тон → цвет» один, в `AlgStatusTone.paletteOf`. Жёлтый (`tertiary`) — только у
  `awaitingOtherSide` и `WaitBadge` (правило 1). Капс поднимает виджет, `Semantics` читает исходную подпись.
- **Контраст:** тест покрывает все пары SPEC §2.1 и основные роли текста на `background` и `containerLow`
  в обеих темах. Тёмные `error` / `success` (`#FFB4AB` / `#49E183`) проходят 4.5.
- **`AppButton._MinTouch`:** двойного срабатывания в арене жестов быть не должно. Внутренний `InkWell` глубже
  в hit-test, добавляется в арену первым и выигрывает; поля ловит внешний детектор.
- **`Toast`:** запуск в `didChangeDependencies` с флагом `_isShown` корректен. `disableAnimations` → длительность
  ноль, снятие однократное (`_entry` обнуляется до `remove`), смена тоста снимает предыдущий.
- **`OtpField`:** контроллер и `FocusNode` снаружи не диспозятся, смена контроллера в `didUpdateWidget`
  переподписывается, подстановка и ручной ввод идут одним путём через контроллер. Рестарт полного кода —
  форматтером.
- **`EmptyState` / `AlertCard`:** действия обязательны на уровне типов (SPEC правила 5 и 14).
- **`KeyValueList` / `MetricStrip` / `LinkRow`:** 62 %, `FittedBox` для числа, тач 48 — по SPEC. Проверки
  `MetricStrip` в `build` обоснованы (`const`-конструктор).
- **Тема приложения:** `theme` / `darkTheme` = `AlgTheme`, режим системный; тест на обе яркости есть.
- **Доки:** D40 записан, пометки у D23 / D30 / D26, Q23 и Q24 заведены. Дополнительно правлены `CLAUDE.md`,
  `design.md`, `docs/design/tokens.json`, followups §5, `golden_tests.md`.

## Тестировщику
- **Всё из раздела dev-notes «На устройстве»** — не прогонялось ни на iOS, ни на Android, это блокер стадии.
  - `FLAVOR=dev` в debug и release: дебаг-меню → «Галерея кита» открывается, «Авто / Светлая / Тёмная» работает.
  - Смена системной темы на лету.
  - Release `prod`: пункта нет.
  - Блюр `StickyActionBar` / `GlassPanel` на слабом Android.
- **`StickyActionBar`:** Android с кнопочной навигацией, iPhone с home-индикатором и без. Отдельно — при открытой
  клавиатуре (замечание про `viewPadding`).
- **Скринридер (TalkBack / VoiceOver):**
  - объявляется ли тост;
  - как читается `LinkRow` — одним узлом или по частям (у неё нет `MergeSemantics`, в отличие от `AppButton`);
  - `OtpField` читается как одно поле «Код подтверждения», вставка и автозаполнение кода работают;
  - пилюли и `SectionCaps` читаются не по буквам.
- **`AppButton sm46`:** тап по прозрачной кромке и по самой кнопке — одно срабатывание; выключенная не нажимается.
- **Старт в тёмной системной теме:** нет ли белой вспышки до первого кадра приложения.
- **Крупный системный шрифт:** галерея целиком. `ButtonPair` с длинными подписями встаёт столбиком без обрезки.

## Вне scope (на будущее)
- Перебазировать `feature/AG-0005` на `main` после мержа AG-0004: сейчас `main` её не содержит, ветка
  растёт от `tech/AG-0004`.
- `tokens-diff.md` → дизайнеру (Q24). Добавить туда `AlertCard` с `sm46` и нижний отступ `StickyActionBar`.
- Проверка кита по тексту, а не AST: радиус и отступ числом не ловятся (SPEC §7, правило 15). Когда появятся
  экраны по дизайну — решать вместе с включением `banMaterialWidgets`.
- `LinkRow` без визуального отклика на нажатие — вопрос к дизайнеру в задаче первой фичи с ней (S3).
