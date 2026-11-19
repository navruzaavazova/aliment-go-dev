# План реализации — AG-0044

Разработка — только в отдельном worktree `../aliment-go-0044` (ветка `feature/AG-0044`): в основной папке параллельно идёт AG-0042. Перед стартом там — `fvm install`, `fvm flutter pub get`; правки промптов ролей (`.workflow/roles/`, `.claude/commands/role/`) закоммитить или скопировать — иначе роль разработчика старой версии. Пакет дизайнера — копия в `docs/` задачи (`.workflow/design/` вне git).

## Подход
План по-прежнему один (D74); шаги блока группируются по `block_id` на клиенте. Разделы, подписи шапки, раскрытие по умолчанию и места подсказок о подаче считает `PlanGrouping` — чистые функции, тестируются unit-тестами. Выбор пользователя «раскрыт / свёрнут» — в состоянии `PlanBloc`: так он переживает тихую перезагрузку плана с S9 (D61) и не сохраняется между заходами.

Адресат подсказки (ОСП / суд) — по `CatalogItem.addressee`. Поле уже обязательно в схеме `/catalog` (`proposed`, `docs/api/openapi.yaml`, enum `osp|ufssp|fssp|prosecutor|court|fns|other`), мок его отдаёт, приложение пока не читает. Контракт не меняется. Альтернативы отклонены: префикс `claim_` не ловит жалобы и заявления в суд (`complaint_koap_refusal_ruling`), `category` — группа каталога, а не адресат.

Решения, согласованные на обсуждении:
- **«Все шаги выполнены»** — все шаги раздела с документами поданы (`isSubmitted`); шаги без документов не в счёт. Подпись — по первому подходящему, поэтому пока впереди «ответ до» — подпись срока ответа.
- **Галочка «шаг выполнен» в номере `StepCard`** — не делаем.
- **Жалобы по уровням (Д-7)** — кода в приложении нет: уровни — обычные шаги с `condition`, подписи и условия — текст шагов плана. Проверяем только отрисовку; демо-планы с уровнями — AG-0042 часть 2.
- **Подсказки в архиве** — по тому же правилу из той версии плана (сейчас в архиве подсказки нет — меняется).
- **Шаг блока, которого нет в банке** (кэш старше плана) — среди основных шагов, как сейчас без метки.

## Шаги
1. **Адресат в каталоге (`modules/reference`).**
   - `CatalogAddressee` — enum по `openapi.yaml` + `unknown` (`@JsonValue`, `unknownEnumValue`).
   - `addressee` в `data/dto/catalog_response.dart`, `data/mapper/catalog_mapper.dart`, `domain/entities/catalog.dart` (`CatalogItem`, `props`). Nullable, как `category`: кэш до AG-0044 поля не знает.
   - Тест маппера: известное значение, незнакомое → `unknown`, нет поля → `null`.
2. **Мок (`mockoon/alimentgo_mock.json`).** `complaint_koap_refusal_ruling`, `pet_debt_calc_mock_02` → `court`; значение `bailiff` (вне enum) → `osp` во всех позициях. Правка точечная, формат файла — байт в байт. Проверка `curl` `GET /catalog`.
3. **Домен S8 (`modules/plan/lib/domain`).**
   - `entities/plan_block_section.dart` — `PlanBlockSection`: `blockId`, `title` (банк), `steps: List<PlanStepItem>`, `stepCount`, `caption: PlanSectionCaption` (вид `overdue | submitBy | replyBy | done | count` + дата), `expandedByDefault`.
   - `PlanScreenData`: `steps` → `mainSteps` + `sections`. Поправить всех читателей `steps` — в первую очередь `DownloadBundle.fromPlan` («Скачать все» — документы основных шагов и разделов), счётчики, `plan_view.dart`.
   - `PlanStepItem`: `number` — номер на экране (у основных — по порядку среди основных, в разделе — 1…N); новое `planNumber` — исходный `n` (ключи, `depends_on_step`); `blockTitle` убрать; новое `overdueDate` — прошедшая дата срока шага не-`wait`, не поданного (бейдж шага не меняется, Q42); новое `submitHints: List<PlanSubmitHint>` (`osp`, `court`).
   - `PlanGrouping.build`: шаги без `block_id` или с блоком не из банка — основные; остальные — разделы по `block_id`, порядок разделов — по первому `n` шага блока.
   - Подпись раздела — первая подходящая: есть `overdueDate` → `overdue` (самая ранняя); есть «ПОДАТЬ ДО» → `submitBy` (ближайший); есть «ОТВЕТ ДО» → `replyBy` (ближайший); все шаги с документами поданы и такие есть → `done`; иначе `count`. В архиве — всегда `count`.
   - `expandedByDefault`: есть неподанный шаг с документами или `overdue` → `true`; иначе `false`. В архиве — `true`.
   - Подсказки — по группе (основные шаги; каждый раздел отдельно): адресат документа `court` → `court`, любой другой, `unknown` и `null` → `osp`; подсказка адресата — на первом шаге группы, где есть документ этого адресата (документы варианта «или» учитываются); шаги без документов не в счёт; у одного шага оба — `osp`, затем `court`. В архиве — то же.
   - `PlanBlocks`: `PlanBlockItem.firstStep` / `lastStep` убрать; `PlanBlockLink.firstStep` → `inPlan: bool`. `labelOf` больше не нужен S8 — удалить, если других вызовов нет.
4. **Блок S8 (`presentation/bloc`).**
   - `PlanState.sectionOverrides: Map<String, bool>` — сохраняется в `copyWith` и `withDownload`, в `props`; геттер `isSectionExpanded(PlanBlockSection)` — override, иначе `expandedByDefault`.
   - Событие `PlanBlockSectionToggled(blockId)`.
   - `PlanScrollToStepCommand` → `PlanScrollToBlockCommand(blockId)`. `_onBlockTapped` (строка «в плане») и `_onGoToBlockTapped` (`link.inPlan`) сначала раскрывают раздел (override `true`), затем эмитят команду.
   - Тихая перезагрузка плана (D61) `sectionOverrides` не сбрасывает; override блока, которого больше нет в плане, просто не читается.
5. **Кит (`modules/ui_kit`).**
   - `cards/block_section.dart` — `BlockSection` по SPEC §2: подложка `container-low`, граница `outline-variant` (у `overdue` — `border-error`), радиус карточки + 6; шапка ≥ 52 на всю ширину — иконка 32 на `tint-primary` (у `done` — `check` на `tint-success`), название `card-title` и подпись `caption` до 2 строк без многоточия, `expand_less` / `expand_more`; тон подписи `normal | error | success`; `Semantics(button, expanded, label: «{название}, {подпись}»)`; `isExpanded`, `onToggle`, `children` (готовые виджеты с отступом `grid-gap`). Свёрнутый — только шапка, поля 6 · 10.
   - `BlockRow.inPlan` — подпись снаружи («Раздел ниже»), иконка `arrow_downward`, пилюля «В ПЛАНЕ» как есть.
   - `StepCard.blockLabel` удалить вместе с отступом, галереей и голденами.
   - `AlgIcons`: `person_search`, `calculate`, `percent`, `report`, `local_police`, `fact_check`, `currency_ruble`, `pie_chart`, `handshake`, `landscape`, `local_post_office`, `account_balance` (`lock`, `gavel`, `widgets` — проверить, что есть именно эти символы).
   - Галерея: секция `BlockSection` — раскрыт, свёрнут, срок прошёл, все выполнены, длинное название, архив. Widget-тесты состояний и семантики; голдены (светлая тема, D48).
6. **Экран (`modules/plan/lib/presentation/plan_view.dart`).**
   - Порядок: шапка, резюме, предупреждения, допущения → «ШАГИ · N» (только основные) → `BlockList` → разделы `BlockSection` → «Мои подачи» → липкая «Ситуация изменилась».
   - Нижняя `InfoBanner` `planSubmitHint` удаляется; подсказки — `InfoBanner` tone `info` над шагом по `submitHints`: ОСП — `local_post_office` + `planSubmitHint`, суд — `account_balance` + новый ключ.
   - Иконка блока — `presentation/plan_block_icons.dart` (`block_id` → `IconData`, запасная `widgets`), по образцу `PlanLinks`; кит получает готовую иконку.
   - Подпись шапки — форматирование `PlanSectionCaption` в ARB с датой `AppDateFormat`.
   - `GlobalKey` — у разделов по `blockId` (вместо `_stepKeys`); `PlanScrollToBlockCommand` — прокрутка в следующем кадре (`addPostFrameCallback`): раздел мог только что раскрыться; шапка раздела встаёт к верху области прокрутки (под шапку экрана). Без подсветки и тоста.
   - S8-wait — разделы, без подсказок (документов нет); S8-stop и «Действий не требуется» — без разделов и списка (как сейчас).
7. **Тексты (`packages/common_base/lib/localization/app_ru.arb`).**
   - `planSubmitHintCourt` — К-3 дословно из `../AG-0041/docs/ответы_16.11.2026.md`.
   - Подписи шапки: `planSectionSteps` (плюрал «{N} шаг / шага / шагов»), `planSectionSubmitBy`, `planSectionReplyBy`, `planSectionOverdue`, `planSectionDone` — тексты SPEC §2.
   - `planBlockInPlan` «Раздел ниже»; `planBlockSteps`, `planBlockStep` удалить.
   - Семантика «развёрнуто» / «свёрнуто» — проверить, нет ли уже в ARB (`CollapsibleSectionHeader`), переиспользовать.
   - Регенерация локализации.
8. **Документация.**
   - `docs/decisions.md` — D76: пересмотр D73 (подсказка над первым шагом адресата, две — ОСП и суд, повтор в разделе, в архиве — по той версии) и D74 (шаги блока — разделом `BlockSection` со своей нумерацией, без метки; список только под основными шагами, «в плане» → «Раздел ниже» и переход к разделу); адресат — `CatalogItem.addressee`; «все шаги выполнены» — критерий выше.
   - `docs/api/openapi.yaml` — у `CatalogItem.addressee` пометка: приложение читает для подсказки о подаче (AG-0044).
   - `docs/design-documentation.md` (S8), `docs/design.md` (`BlockSection`, `BlockRow`, `StepCard` без `blockLabel`), строка AG-0044 в `CLAUDE.md`.
   - SPEC и артборд — побайтно в `docs/design/plan/` (`docs/design/README.md`, «Пакеты модулей»).
9. **Тесты.**
   - `PlanGrouping`: разбивка и нумерация; порядок разделов; блок не из банка; все пять подписей и их старшинство; `expandedByDefault` (к подаче, срок прошёл, только ожидание, всё подано, архив); подсказки — ОСП и суд в одной группе, повтор в разделе, шаг без документов, вариант «или», `unknown` / `null` → ОСП, архив; `DownloadBundle` с документами разделов.
   - `PlanBloc` (`blocTest`): переключение раздела; «в плане» и «Перейти к блоку» раскрывают и эмитят команду; override держится после тихой перезагрузки.
   - Голдены S8: один раздел раскрыт; два раздела, один свёрнут; срок прошёл; архив; подсказки ОСП + суд.
   - Маппер каталога (шаг 1), кит (шаг 5).

## Затрагиваемые модули и файлы
- `modules/reference` — DTO, маппер, `CatalogItem`, enum адресата.
- `modules/plan` — `domain/plan_grouping.dart`, `domain/plan_blocks.dart`, `domain/entities/{plan_screen_data,plan_block_item,plan_block_section}.dart`, `domain/entities/download_bundle.dart`, `presentation/bloc/{plan_bloc,plan_state,plan_event,plan_command}.dart`, `presentation/plan_view.dart`, `presentation/plan_block_icons.dart`, тесты.
- `modules/ui_kit` — `cards/block_section.dart` (новый), `lists/block_row.dart`, `cards/step_card.dart`, `theme/alg_icons.dart`, галерея, тесты и голдены.
- `packages/common_base` — ARB и сгенерированная локализация.
- `mockoon/alimentgo_mock.json` — `addressee` в каталоге.
- `docs/decisions.md`, `docs/api/openapi.yaml`, `docs/design-documentation.md`, `docs/design.md`, `docs/design/plan/`, `CLAUDE.md`.

## Вне scope
- Галочка «шаг выполнен» в номере `StepCard`.
- Демо-планы с жалобами по уровням (Д-7) — AG-0042 часть 2; новые шаблоны жалоб уровней 2–3 — клиент (К-9, К-15).
- Строка «рекомендуем» в списке блоков — AG-0040.
- Закрытый блок и «Пройти заново» в новом виде — AG-0047.
- Сохранение раскрытия между заходами на S8.
- Порядок разделов по времени прохождения блока — берём по первому шагу в `steps`.

## Риски и запасные варианты
- **Конфликт в `mockoon/alimentgo_mock.json`** с AG-0042 частью 2 (правки параллельно в двух worktree). Правка AG-0044 — только поле `addressee`; при мерже — перенести её поверх разрешением конфликта, по позициям, а не целым файлом.
- **Бэкенд не отдаст `addressee` или отдаст значение вне enum** — всё не-`court` уходит в подсказку ОСП: экран не ломается, в худшем случае у иска подсказка ОСП, как до задачи.
- **Местная нумерация против `depends_on_step` и текста модели.** Условие шага ссылается на исходный `n`, а в `body` модель может написать «после шага 5». Ссылки в коде — только через `planNumber`; если в моках встретится текстовая ссылка на номер — вопрос в `docs/open-questions.md`, не правим текст.
- **Прокрутка к только что раскрытому разделу** — без следующего кадра `ensureVisible` не найдёт контекст. Запасной вариант — `ScrollController` и офсет по `RenderBox` раздела.
- **Прошедший срок в подписи раздела при Q42** (у шага прошедший срок — как непосчитанный): в шаге поведение не меняем, дату для раздела отдаём отдельным полем `overdueDate`; если Q42 закроют иначе — меняется одно место в `PlanGrouping`.
- **Удаление `StepCard.blockLabel`** — проверить, что поле не использует никто, кроме S8 и галереи; используется — оставить и не передавать на S8.

## Критерии готовности
- S8 против Mockoon: на делах `blk-*` и на обычном плане — порядок §1 SPEC, разделы со своей нумерацией и подписями §2, раскрытие по умолчанию и тап по шапке, «Раздел ниже» и «Перейти к блоку» прокручивают к разделу и раскрывают его, выбор держится после возврата с S9 с изменениями; подсказки ОСП и суда над нужными шагами, повтор в разделе, нижней плашки нет; архив — все разделы раскрыты, подпись «{N} шага», подсказки по той версии; S8-wait, S8-stop и «Действий не требуется» — по таблице SPEC §6.
- «Скачать все» включает документы разделов.
- Unit-тесты `PlanGrouping` и маппера каталога, `blocTest` `PlanBloc`, widget-тесты и голдены `BlockSection` и S8 — зелёные.
- `fvm dart run melos run analyze` и `fvm dart run melos run test` чистые (падающие голдены `auth` и `ui_kit` из-за дрейфа рендеринга — не задача).
- D76 записан, `design-documentation.md`, `design.md`, `openapi.yaml`, `CLAUDE.md` обновлены, SPEC в `docs/design/plan/`.

## Доработка после ревью (итерация 1)

По `04-review.md`, итерация 1. Решение по правилу раздела согласовано с пользователем 19.11; уточнение «ветка с посчитанным сроком считается» — из ревью.

1. **Прокрутка к раскрытому разделу** (`plan_view.dart`, критичное). После `addPostFrameCallback` запросить кадр (`WidgetsBinding.instance.ensureVisualUpdate()`). Тест: тап «Раздел ниже» и «Перейти к блоку» у уже раскрытого раздела → `tester.binding.hasScheduledFrame == true` до `pump`, после `pumpAndSettle` раздел в видимой области.
2. **Мерж `staging`** в `feature/AG-0044` до остальных правок.
   - `docs/decisions.md` — D76 (из staging) и D77 по порядку, заголовок «D1–D77»; в D77 убрать «идёт параллельно».
   - `CLAUDE.md` — диапазоны D и Q по staging + D77.
   - `mockoon/alimentgo_mock.json` — взять версию staging и повторить замену поверх неё по позициям: `bailiff` → `osp`, суд — `complaint_koap_refusal_ruling`, `pet_debt_calc_mock_02` (и всё, что в staging уже `court`). Итог `GET /catalog`: `bailiff` нет, `court` × 10. Формат файла staging сохранить.
   - После мержа — `plan`, `navigation`, `reference` зелёные.
3. **Правило раздела** (`PlanGrouping._section`, уточнение SPEC §2):
   - шаг-ветка (`condition`) без посчитанного срока не учитывается ни в «есть шаг к подаче», ни в «срок прошёл», ни в «выполнено»; срок посчитался (ответ пришёл) — ветка идёт в счёт по общему правилу («ПОДАТЬ ДО», просрочка);
   - в разделе есть шаг `wait` — подписи «Все шаги выполнены» нет (ответ ещё может прийти): подпись «ответ до {дата}» или «{N} шага», раздел свёрнут;
   - записать в D77; тесты в `plan_sections_test` на `blk-uk157` (подано, ждём — свёрнут, не «выполнено»), `blk-koap` / `blk-arrest` (ветки с документами до отказа — свёрнут; после отказа с посчитанным сроком — раскрыт, «подать до»), ветка с прошедшим посчитанным сроком до ответа — не «срок прошёл».
4. **Мелкое.** Q42 в `docs/open-questions.md` — частичный ответ: прошедшая дата показывается в шапке раздела (D77), в шаге — как прежде. Тест `PlanBloc`: `sectionOverrides` переживает скачивание (`withDownload`).

**Не входит:** подписи разделов у завершённого дела (`archivedAt`) — вопрос аналитику, пока как сейчас; «прыжок» вида нетронутого раздела после возврата с S9 — проверяет тестировщик.

## Доработка после ревью (итерация 2)

По `04-review.md`, итерация 2. Правило согласовано с пользователем 19.11; заменяет «ветку до ответа» из итерации 1 (п. 3).

1. **Когда ветка наступила** (`PlanGrouping`, `isPendingBranch`, `_replyArrived`):
   - у ветки есть свой срок (`deadline`) → наступила, когда срок посчитан;
   - срока нет → наступила, когда пришёл ответ по любому документу шага `condition.depends_on_step` (поиск по исходному `n`) — **любая подача дела** (`PlanSubmissions.latest`), без отсечки по дню плана: план после развилки (AG-0039) создаётся после ответа; или когда в разделе истёк срок ожидания (дата шага `wait` раньше сегодняшней). Это правило показа, не юридическое: ждать больше нечего — раздел открывается со следующими шагами;
   - наступившая ветка идёт в счёт по общему правилу («ПОДАТЬ ДО», «срок прошёл», раскрыт).
2. **Ненаступившая ветка — как ожидание:** не даёт «Все шаги выполнены» (`isDone` — `&& !steps.any(isPendingBranch)`), раздел свёрнут, подпись — «ответ до {дата}» по `wait` или «{N} шага»; на «ответ до» сама не влияет (отклонение (а) итерации 1 остаётся).
3. **D77** — переписать абзац правила раздела по п. 1–2; уточнить «ответ по любому документу шага» (у «Пришёл ответ» — первый документ, это разные вещи). `design-documentation.md` (S8) — так же.
4. **Тесты** `plan_sections_test.dart`: поменять тесты, закрепляющие «выполнено» у `blk-arrest` (`:454`, `:505`) — теперь свёрнут, «{N} шага»; новые — ветка без срока: после отказа (S7 закрыт) раздел раскрыт; молчание и истёкший срок `wait` — раскрыт; `blk-debt-calc-no-move` после отказа — не «выполнено»; план после развилки: подача раньше `createdAt` с ответом — ветка наступила, «подать до» в шапке, прошедший — красный.
