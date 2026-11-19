# План реализации — AG-0045

## Подход
Меняется только вид «Сейчас» (К-4, Д-2 А; SPEC пакета `.workflow/design/project/tasks/AG-0045/SPEC.md`).
`NowCard` получает обязательную строку дела `caseLabel` над заголовком, `text` становится
необязательным; `NowTexts` в `cases` собирает строку дела отдельно, из пояснений уходит `{subject}`,
заголовки уровней 1–3 — действие с глаголом. Выбор дела, приоритет (`NowPicker`, `CaseStateResolver`),
шит «Ещё N дел», карточки и порядок списка — AG-0030 без изменений. Контракт не меняется: всё из
`CaseSummary` и `NextAction`.

Отступления `task.md` от дизайна — по дизайну (`01b-design.md`): кнопки по уровню, как в AG-0030,
вместо общей «Открыть шаг»; срок в заголовке — только из `NextAction.dueAt` уровня 2 (срок шага
требует шага в `NextAction` — контракт, отдельная задача). Долгого нажатия у `NowCard` нет уже
сейчас — только закрепить тестом.

Тексты 1–3 — «наш текст» дизайнера: внедряем сейчас, согласование с клиентом — ⏳ Q80 (правка ARB
дешёвая). Решение — новая D78 (D77 занята AG-0044), пересмотр D69 в части вида «Сейчас».

Ветка `feature/AG-0045` от свежего `staging` (AG-0044 влит, `311ec03`). Коммиты:
`[AG-0045] ui_kit: …` → `[AG-0045] cases: …` (с ARB) → `[AG-0045] docs: D78 …`.

## Шаги
1. **Кит: `NowCard`** (`modules/ui_kit/lib/cards/now_card.dart`):
   - новый `required String caseLabel`; `text` — `String?`; тоны, `icon`, `action`, `moreLabel`/`onMore` — как были;
   - ряд строки дела: `Icon(AlgIcons.folder, size: 16, color: onSurfaceVariant)` со сдвигом вниз 1,
     зазор 6, `Expanded(Text(caseLabel, caption onSurfaceVariant, maxLines: 2, overflow: ellipsis))`;
     отступ до следующего ряда 8; иконка — `ExcludeSemantics`;
   - `regular`: строка дела → заголовок → пояснение; `urgent`: строка дела на всю ширину, под ней
     ряд «иконка повода + (заголовок, пояснение)»;
   - `text == null` — нет ни пояснения, ни зазора 6; отступ до кнопки 14;
   - doc-комментарии класса и полей — по SPEC §2.
2. **Кит: галерея и тесты.**
   - `modules/ui_kit/lib/gallery/sections/cases_section.dart` — `NowCard` regular, urgent, без `text`,
     длинная строка дела (SPEC §5);
   - `modules/ui_kit/test/patterns/cases_test.dart` — строка дела отрисована; без `text` пояснения нет;
     у `urgent` строка дела выше иконки повода (`dy`); длинная строка — не больше 2 строк;
   - `modules/ui_kit/test/patterns/cases_golden_test.dart` — у узкого `NowCard` длинный `caseLabel`;
     пересоздать `cases.png`, `cases_360.png`.
3. **ARB** (`packages/common_base/lib/localization/app_ru.arb`):
   - 17 ключей — по SPEC §4 (`casesNowOverdueTitle/Text/TextNoDate`, `casesNowRefusalTitle/Text`,
     `casesNowRulingTitle/Text`, `casesNowFormalReplyTitle/Text`, `casesNowNoDeadlineTitle/Text`,
     `casesNowExpiredTitle/Text`, `casesNowLawyerTitle/Text`, `casesNowSubmitText`, `casesNowUpdateText`);
   - `{subject}` убрать из текстов и из `placeholders` в `@`-метаданных;
   - `casesNowExpiredTitle` без `{date}`, `casesNowExpiredText` — с `{date}`;
   - `casesNowSubject` и `@casesNowSubject` удалить; заголовки 4–6, `casesNowMissingReady`,
     `casesNowInPlan`, `casesNowMore` и подписи кнопок — без изменений;
   - перегенерировать l10n.
4. **`cases`: `NowTexts`** (`modules/cases/lib/presentation/cases/now_texts.dart`):
   - поле `caseLabel`: `debtor == null ? caseTitle : casesJoin(caseTitle, debtor)` (`caseTitle` —
     `displayTitle`, т. е. `custom_title` при наличии); обрезку точки и `subject` убрать;
   - `text` — `String?`;
   - ветки по SPEC §3: 1 — дата в пояснении (`casesNowOverdueText(date)` / `…NoDate`);
     2 — `_appeal` без `subject`, `expired` → дата в тексте, `casesNowInPlan` добавляется как сейчас;
     3 — `casesNowLawyerTitle/Text`; 4 — пояснение `casesNowMissingReady(ready)` при `ready > 0`,
     иначе `null`; 5, 6 — тексты без `subject`; fallback-ветка (`assert`) — `text: null`;
   - `short`, `action`, `tone`, `icon`, `hasError` — без изменений.
5. **`cases`: экран.** `_Now` (`modules/cases/lib/presentation/cases/cases_view.dart`) передаёт
   `caseLabel: texts.caseLabel`; долгого нажатия не добавлять. `cases_sheet.dart` не меняется
   (берёт `short` и `action`) — проверить сборку.
6. **Тесты `cases`** (`modules/cases/test/presentation/cases_view_test.dart`):
   - группа «„Сейчас“ по уровням»: колонка `caseLabel`, ожидания `title`/`text` по SPEC §3–4,
     `text` nullable;
   - кейсы: без должника → `caseLabel == 'Дело a'`; «нужны данные» без готовых → `text == null`;
     `custom_title` → своё название в строке дела; долгое нажатие по `NowCard` не открывает
     «Действия с делом»; дело из «Сейчас» есть в списке и считается в «Дела · N»;
   - тест «отписка со сроком…» — поправить ожидание заголовка;
   - goldens S2 с «Сейчас» — пересоздать те, что упадут от изменения. Падения чужих goldens
     `ui_kit`/`auth` — известный дрейф рендера, не от задачи.
7. **Доки:**
   - `docs/decisions.md` — **D78** «„Сейчас“ — одно действие» (пересмотр D69 в части вида):
     строка дела над заголовком, заголовки 1–3 — действие, срок в заголовке только из
     `NextAction.dueAt` уровня 2, кнопки по уровню вместо «Открыть шаг», долгого нажатия у «Сейчас»
     нет, контракт без изменений, срок шага в заголовке — отдельная задача;
   - `docs/design.md` — строка `NowCard` (`caseLabel`, необязательный `text`, раскладка `urgent`);
   - `docs/design-documentation.md` — S2: блок «AG-0045 (D78)» со ссылкой на SPEC пакета;
   - `docs/open-questions.md` — **⏳ Q80**: (1) тексты 1–3 SPEC §4 на согласование клиенту;
     (2) ⚖ «срок жалобы истёк» — ссылка на Q60 К-5; (3) срок шага в заголовке («Подайте
     административный иск до …») — шаг в `NextAction`, контракт и бэкенд, аналитику;
   - `CLAUDE.md` — строка AG-0045 в перечне задач, диапазон решений D1–D78;
   - пакет дизайна в `docs/design/cases/` побайтно (`docs/design/README.md`, «Пакеты модулей»,
     образец — `plan/` из AG-0044): `SPEC.md`, `screens.html` (← `AG-0045 Экраны.dc.html`),
     `support.js`; строка `cases/` в таблице README.

## Затрагиваемые модули и файлы
- `modules/ui_kit`: `lib/cards/now_card.dart`, `lib/gallery/sections/cases_section.dart`,
  `test/patterns/cases_test.dart`, `test/patterns/cases_golden_test.dart`, goldens `cases.png`, `cases_360.png`
- `packages/common_base`: `lib/localization/app_ru.arb` + сгенерированная локализация
- `modules/cases`: `lib/presentation/cases/now_texts.dart`, `lib/presentation/cases/cases_view.dart`,
  `test/presentation/cases_view_test.dart`, goldens S2 с «Сейчас»
- `docs/decisions.md`, `docs/design.md`, `docs/design-documentation.md`, `docs/open-questions.md`, `CLAUDE.md`

## Вне scope
- Срок шага плана в заголовке и шаг в `NextAction` — правка контракта и бэкенда, отдельная задача (Q80 (3)).
- Приоритет, `NowPicker`, `CaseStateResolver`, порядок списка, шит «Ещё N дел», `CaseCard` — без изменений.
- Мок Mockoon с шестью одинаковыми делами (О-1) — AG-0042.
- Уровней 1–6 нет — «Сейчас» нет, как в AG-0029/AG-0030.

## Риски и запасные варианты
- Клиент перепишет тексты 1–3 — правка ARB и ожиданий в тестах, без изменений кода.
- `urgent` на 360: строка дела на всю ширину + иконка повода — проверить по golden `cases_360` и на устройстве;
  если тесно — вопрос дизайнеру, не правка на месте.

## Критерии готовности
- `fvm dart run melos run analyze` чист.
- Тесты `ui_kit` и `cases` зелёные (кроме известного дрейфа чужих goldens), новые состояния `NowCard` и S2 покрыты.
- Чек-лист SPEC §7 закрыт тестами: строка дела сверху и нет «{дело} · {должник}» в пояснении; до 2 строк;
  без должника — только название; заголовки 1–3 по §4, 4–6 прежние; «Нужны данные» без готовых — без
  пояснения; у `urgent` строка дела над иконкой; долгого нажатия у «Сейчас» нет, у карточек списка есть;
  дело из «Сейчас» в «Дела · N».
- На устройстве (мок): «Сейчас» при 2+ делах в обоих тонах, при одном деле, длинное название и ФИО
  на 360; кнопки по уровням ведут туда же, что до задачи.
- D78, Q80 и профильные доки обновлены.
