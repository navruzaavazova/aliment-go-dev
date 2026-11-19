# Заметки разработки — AG-0044

## Что сделано
- **Шаг 1 — адресат в каталоге (`modules/reference`).** `CatalogAddressee` (перечень `openapi.yaml` + `unknown`, `@JsonValue`, `unknownEnumValue`) и nullable `addressee` в `CatalogItemDto`, мапере и `CatalogItem` (`props`). Кэш до AG-0044 без поля читается (`null`). Новый `test/data/mapper/catalog_mapper_test.dart`: известное значение, незнакомое → `unknown`, нет поля → `null`, кэш через `toJson` читается обратно. Фикстура каталога — `addressee: osp` вместо `bailiff`.
- **Шаг 2 — мок.** `mockoon/alimentgo_mock.json`: в теле `GET /catalog` все 62 `bailiff` → `osp`, у `complaint_koap_refusal_ruling` и `pet_debt_calc_mock_02` → `court`. Дифф — одна строка файла (тело каталога — JSON-строка в одной строке), остальное байт в байт.
- **Шаг 3 — домен S8.**
  - `PlanBlockSection` (`blockId`, `title`, `steps`, `caption: PlanSectionCaption`, `expandedByDefault`, геттер `stepCount`), `PlanSectionCaptionKind` (`overdue | submitBy | replyBy | done | count`), `PlanSubmitHint` (`osp | court`) — `domain/entities/plan_block_section.dart`.
  - `PlanScreenData.steps` → `mainSteps` + `sections`, геттер `allSteps` (основные, затем разделы — порядок экрана). Читатели: `DownloadBundle.fromPlan`, `_openDocument` в блоке.
  - `PlanStepItem`: `number` — номер на экране (в группе), новое `planNumber` (исходный `n`), `overdueDate`, `submitHints`; `blockTitle` убран.
  - `PlanGrouping.build`: разбивка, подписи, раскрытие, подсказки — правила плана (кроме отклонений ниже).
  - `PlanBlocks`: `labelOf` удалён, у `PlanBlockItem` нет `firstStep`/`lastStep`, `PlanBlockLink.firstStep` → `inPlan`.
- **Шаг 4 — блок.** `PlanState.sectionOverrides` (в `copyWith`, `withDownload`, `props`) и `isSectionExpanded`; событие `PlanBlockSectionToggled`; `PlanScrollToStepCommand` → `PlanScrollToBlockCommand(blockId)`; «в плане» и «Перейти к блоку» в блок в плане сначала раскрывают раздел (override `true`), затем команда. Тихая перезагрузка override не трогает.
- **Шаг 5 — кит.** `cards/block_section.dart` — `BlockSection` + `BlockSectionTone` (`normal | error | success`); `StepCard.blockLabel` удалён с `_BlockLabel`, из галереи и теста; иконки блоков и подсказок в `AlgIcons` (все 12 символов `*_rounded` есть в `material_symbols_icons`; `lock`, `gavel` уже были, `widgets` добавлен); секция галереи `BlockSectionsSection` (раскрыт, свёрнут, срок прошёл, выполнены, длинное название, архив). `BlockRow` в коде не менялся — подпись «Раздел ниже» передаёт экран, галерея обновлена. Тесты: `test/patterns/block_section_test.dart` (состояния, тап, высота шапки ≥ 52, тон ошибки, `check`, семантика) и голден `block_sections.png`.
- **Шаг 6 — экран.** Порядок: шапка, резюме, предупреждения, допущения → «ШАГИ · N» (основные) → `BlockList` → разделы `BlockSection` → «Мои подачи» → липкая. Нижняя плашка `planSubmitHint` удалена; подсказки — `InfoBanner` `info` над шагом (`local_post_office` / `account_balance`). `presentation/plan_block_icons.dart` — `PlanBlockIcons.of(blockId)`, запасная `widgets`. Подпись шапки форматирует `_sectionCaption` (ARB + `AppDateFormat.dayMonth`). `GlobalKey` — по `blockId`; прокрутка в `addPostFrameCallback`, `Scrollable.ensureVisible` (alignment 0 — шапка к верху области прокрутки).
- **Шаг 7 — тексты.** `planSubmitHintCourt` (К-3), `planSectionSteps` (плюрал), `planSectionSubmitBy`, `planSectionReplyBy`, `planSectionOverdue`, `planSectionDone`, `planBlockInPlan`; `planBlockSteps`, `planBlockStep` удалены; описание `planSubmitHint` — новое место. Отдельных строк «развёрнуто / свёрнуто» нет и не нужно — состояние даёт `Semantics(expanded:)`, как у `CollapsibleSectionHeader`. Локализация перегенерирована (`flutter gen-l10n`).
- **Шаг 8 — документация.** D77 в `docs/decisions.md`, `addressee` в `openapi.yaml` (описание), `design-documentation.md` (S8), `design.md` (`BlockSection`, `BlockRow`, `StepCard` без `blockLabel`), строка AG-0044 и диапазон решений в `CLAUDE.md`, пакет дизайна побайтно в `docs/design/plan/` (`SPEC.md`, `screens.html`, `support.js`) и строка в `docs/design/README.md`.
- **Шаг 9 — тесты.** `test/domain/plan_sections_test.dart` (20 тестов: разбивка и нумерация, порядок разделов, блок вне банка, без банка, пять подписей и старшинство, раскрытие, подсказки — ОСП и суд, оба у шага, повтор в разделе, «или», `unknown`/`null`/вне каталога, S8-wait, архив, «Скачать все» с разделами); `plan_bloc_test` (раскрытие по умолчанию, тап, держится после перезагрузки, блок вне разделов, «в плане» и «Перейти к блоку» → раскрыть + `PlanScrollToBlockCommand`); `plan_blocks_view_test` переписан под разделы (порядок, нумерация 1…N, «Раздел ниже» раскрывает и прокручивает, «Перейти к блоку» из раздела, «Не возбуждено», завершённое дело); голдены S8 `plan_sections`, `plan_sections_overdue`, `plan_sections_archive`.

## Отклонения от плана
| Пункт плана | Что сделано вместо | Почему |
|---|---|---|
| D76 (шаг 8) | **D77** | D76 уже занят в ветке `feature/AG-0042-2` («Вопрос «Контроля» `q17_1`…», коммит `9805163`). В этой ветке D76 пока нет — пропуск номера до мержа AG-0042-2; заголовок реестра — «D1–D77». |
| `expandedByDefault`: неподанный шаг с документами или `overdue` | ещё и **есть «ПОДАТЬ ДО»** (`submitBy`) | SPEC §2: «раскрыт — есть шаг к подаче». Шаг с «ПОДАТЬ ДО» без документов (обжалование, госпошлина со сроком) — тоже действие; иначе раздел с подписью «подать до …» был бы свёрнут. Ломался и тест шага спецблока изнутри. |
| Подсказки — «по группе» без исключений | **S8-wait — без подсказок** (в плане нет документов из каталога) | SPEC §6: «S8-wait — подсказки: нет». В S8-wait у ветки бывает строка документа (`complaint_osp_head` в фикстуре), по общему правилу над ней встала бы подсказка. |
| `PlanBlockSection.stepCount` — поле | геттер `steps.length` | Одно значение — один источник. |
| `allSteps` | `List`, а не `Iterable` | Тестам и блоку нужен индекс и `firstWhere` без `toList()`. |
| `BlockRow.inPlan` — правка кита | код `BlockRow` не менялся | Подпись приходит снаружи (`subtitle`), иконка `arrow_downward` и пилюля уже были; поменялись только экран и галерея. |
| — | `modules/navigation/test/routes/plan_flow_test.dart`: `ensureVisible` перед тапом по строке документа (4 места) | Подсказка о подаче встала над первым шагом и сдвинула строку документа за край окна теста; поведение навигации не менялось. |
| — | `PlanGrouping`: общий контекст шага — приватный record `_Context`, разбивка — `_split`, документы — `documentsOf` | Новые параметры `_item`/`_group` подняли метрики dart_code_linter до ALARM и дали `prefer-moving-to-variable` (фатально в `analyze:dcl`). |
| — | `PlanFixture.catalog` + документ суда `claim_tds_form`, фикстуры `withSections()`, `factsWithDelivery()` | Для голденов с подсказкой суда и разделами. |

## Ключевые решения
- **Номер шага на S9** (`PlanOpenDocumentCommand.stepNumber`, подзаголовок «Шаг N · …») — номер на экране, в своей группе. Раньше был `n`; у основных шагов он теперь тоже перенумерован (тест `plan_view_test` «шаблон готовится» ждёт 1 вместо 4). Ссылки по `n` (`depends_on_step`, ответы блока, `PlanBlockAnswer.stepNumber`) остались на `planNumber`/`PlanStep.n`.
- **Название раздела** — `rowStrong`, как у `CaseCard`: стиля `cardTitle` в ките нет (⏳ Q24).
- **Название и подпись шапки — без `maxLines`.** SPEC: «до 2 строк, без многоточия»; обрезка без многоточия хуже переноса на 3-ю строку при крупном шрифте, а самые длинные названия банка по замеру дизайнера влезают.
- **Шапка раздела — `GestureDetector`, а не `InkWell`:** подложка раздела закрашивает `Material` и рябь не видна; `Semantics` с `onTap`, иначе `excludeSemantics` срезает действие.
- **`overdueDate`** — только у шага не `wait`, не поданного, не в архиве; бейдж и строка срока шага по Q42 не менялись.
- **Подпись «Все шаги выполнены»** считает и шаги, у которых документы только в вариантах «или»: такой шаг «поданным» не бывает (`isSubmitted` — по своим документам), раздел с ним «выполненным» не станет.
- **`bailiff` → `osp` в моке** — по плану; `bailiff` вне перечня `Addressee`, приложение прочитало бы его как `unknown` (тоже ОСП).

## Затронутые файлы
- `modules/reference`: `lib/domain/entities/catalog.dart`, `lib/data/dto/catalog_response.dart` (+ `.g.dart`), `lib/data/mapper/catalog_mapper.dart`; тесты `test/data/mapper/catalog_mapper_test.dart` (новый), `catalog_remote_data_source_test.dart`, `catalog_repository_impl_test.dart`, `test/support/catalog_fixture.dart`.
- `mockoon/alimentgo_mock.json` — тело `GET /catalog`.
- `modules/plan/lib`: `domain/plan_grouping.dart`, `domain/plan_blocks.dart`, `domain/entities/{plan_block_section (новый), plan_screen_data, plan_block_item, download_bundle}.dart`, `presentation/bloc/{plan_bloc, plan_state, plan_event, plan_command}.dart`, `presentation/plan_view.dart`, `presentation/plan_block_icons.dart` (новый).
- `modules/plan/test`: `domain/plan_sections_test.dart` (новый), `domain/{load_plan_use_case, plan_blocks, plan_grouping, plan_step_details}_test.dart`, `presentation/{plan_bloc, plan_blocks_view, plan_view, plan_step_details_view, plan_golden}_test.dart`, `support/{plan_fixture, download_fixture}.dart`, голдены.
- `modules/ui_kit`: `lib/cards/block_section.dart` (новый), `lib/cards/step_card.dart`, `lib/theme/alg_icons.dart`, `lib/ui_kit.dart`, `lib/gallery/ui_kit_gallery_screen.dart`, `lib/gallery/sections/{block_sections_section (новый), special_blocks_section, step_details_section}.dart`; тесты `test/patterns/block_section_test.dart`, `block_section_golden_test.dart` (новые), `special_blocks_test.dart`.
- `packages/common_base`: `lib/localization/app_ru.arb`, сгенерированная локализация.
- `modules/navigation/test/routes/plan_flow_test.dart` — `ensureVisible` перед тапом.
- Документы: `docs/decisions.md`, `docs/api/openapi.yaml`, `docs/design-documentation.md`, `docs/design.md`, `docs/design/README.md`, `docs/design/plan/` (новое), `CLAUDE.md`.

### Голдены, обновлённые осознанно
- `ui_kit`: `test/patterns/goldens/special_blocks.png`, `step_details.png` (нет метки блока; «Раздел ниже», «Розыск должника»); новый `block_sections.png`.
- `plan`: `plan_ready`, `plan_downloading_document`, `plan_downloading_all`, `plan_stale`, `plan_closed`, `plan_archive` (подсказка над первым шагом вместо нижней плашки; в архиве теперь есть), `plan_step_details` (шаги блоков — разделами), `plan_blocks` (список и свёрнутые разделы); новые `plan_sections`, `plan_sections_overdue`, `plan_sections_archive`. `plan_wait`, `plan_stop*`, `plan_no_action`, `plan_sheet` — без изменений.

## Проверка
- `fvm dart run melos run analyze` — зелёный (exit 0): analyzer, dart_code_linter (метрики `PlanGrouping.build` — ALARM 11 параметров, как на `staging`; новых предупреждений нет), bloc_lint, l10n, правило кита.
- `fvm dart run melos run test` — цепочка падает на известном дрейфе, поэтому части прогнаны отдельно:
  - `test:dart`: core_contracts +30, network +83, alimony_core +126 — зелёные;
  - `test:flutter`: app_update +15, case_data +230, common_base +97, documents +119, history +54, debug_service +76, reference +63, cases +228, profile +60, situation +122, tokens +51, plan +289, submissions +66, navigation +123, turn +240, intake +744 — зелёные;
  - **auth +283 −27, ui_kit +421 −19** — дрейф рендеринга голденов, существовал до задачи: списки упавших тестов до правок и после совпадают (`flutter test -r expanded`, сверка по именам). ui_kit: `badges_golden_test` ×3, `blocks_golden_test` ×3, `buttons_golden_test` ×2, `feedback_golden_test` ×2, `lists_golden_test` ×2, `navigation_golden_test` ×3, `submission_card_golden_test` ×1, `fonts_smoke_golden_test` ×1, `theme_section_golden_test` ×2. auth: `account_created_test` ×2, `login_golden_test` ×4, `password_reset_golden_test` ×6, `register_golden_test` ×5, `verify_email_golden_test` ×10. Не трогались.
  - приложение (`fvm flutter test` в корне) — +49, зелёное.
- На устройстве: **не прогонялось** (агентный режим без симулятора) — для тестировщика это блокер. Mockoon CLI поднимался локально (`npx @mockoon/cli@9 start --data mockoon/alimentgo_mock.json --port 5099`): `GET /api/v1/catalog` — 200, `addressee`: `osp` × 61, `court` × 9 (семь `claim_*`, `pet_debt_calc_mock_02`, `complaint_koap_refusal_ruling`), `bailiff` нет.
- Харнесс: не нужен — промпт, валидатор и контракт хода не тронуты.

## Ревьюверу смотреть особо
- `PlanGrouping._section` — старшинство подписей и правило раскрытия (отклонение про «ПОДАТЬ ДО»).
- Перенумерация основных шагов: если где-то в тексте модели (`body`, условие) есть «после шага 5», на экране номер другой (риск из плана). В моках Mockoon текстовых ссылок на номер не искал — для тестировщика: проверить на делах `blk-*`.
- Прокрутка к разделу: `addPostFrameCallback` + `ensureVisible`; если план короче окна, шапка встаёт не к верху, а план докручивается до конца (тест это допускает).
- D77 вместо D76 — при мерже после AG-0042-2 диапазон «D1–D77» в заголовке реестра и `CLAUDE.md` останется верным, конфликт возможен только по соседним строкам `decisions.md` и `CLAUDE.md`.
- Мок: при мерже с AG-0042 (часть 2) — конфликт в той же строке `alimentgo_mock.json` почти наверняка; переносить замену `addressee` поверх, а не целым файлом.

## Известные ограничения / TODO
- Галочки «шаг выполнен» в номере `StepCard` нет (вне scope).
- Жалобы по уровням (Д-7) — без кода; демо-планы — AG-0042 часть 2.
- Строка «рекомендуем» — AG-0040; закрытый блок в новом виде — AG-0047.
- Раскрытие разделов между заходами на S8 не сохраняется (по SPEC).
- Анимации раскрытия раздела нет — мгновенно.

## Исправления после ревью (итерация 1)

По `04-review.md` и разделу «Доработка после ревью (итерация 1)» в `02-plan.md`.

### Что сделано
- **Прокрутка к раскрытому разделу (критичное).** `plan_view.dart` `_scrollToSection`: после `addPostFrameCallback` — `WidgetsBinding.instance.ensureVisualUpdate()` (каскадом). Раньше, если раздел уже был раскрыт, блок не эмитил, кадр никто не просил, и прокрутка ждала следующего касания. Тесты в `plan_blocks_view_test.dart`, группа «раздел уже раскрыт»: «Раздел ниже» и «Перейти к блоку» в блок, стоящий в плане. Раздел сначала раскрывается тапом. После тапа идёт `tester.idle()` (микрозадачи без кадра) → `hasScheduledFrame == true` → после `pumpAndSettle` область прокручена, шапка у верха или план докручен до конца. Без правки оба теста падают (проверено: строку закомментировал, прогнал, вернул). Для «Перейти к блоку» у `PlanFixture.withBlocks` появился параметр `mainGoToBlock`.
- **Мерж `staging`** (`origin/staging` = локальная `staging` = `b32eacc`). Конфликты:
  - `docs/decisions.md`: заголовок «D1–D77»; D76 из staging, за ним D77; из D77 убрана фраза «идёт параллельно». В пункт про мок дописано: `court` у 10 документов (семь `claim_*`, `complaint_koap_refusal_ruling`, `pet_debt_calc_mock_02`, `complaint_koap_ruling_court_mock` из AG-0042).
  - `CLAUDE.md`: «D1–D77», «Q1–Q79».
  - `mockoon/alimentgo_mock.json`: целиком взята версия staging (11 649 строк, её формат). Поверх неё скриптом из scratchpad заменено одно поле: `pet_debt_calc_mock_02` → `court`, остальные 65 `bailiff` → `osp`. `git diff staging -- mockoon/alimentgo_mock.json` даёт одну строку (тело `/catalog`); word-diff — только значения `addressee` (−66 `bailiff`, +65 `osp`, +1 `court`).
  - Mockoon CLI 9 + `curl GET /api/v1/catalog`: 200, 76 документов, `osp` × 66, `court` × 10, `bailiff` нет. Вместо прежних `court` × 9 стало 10, потому что staging добавил `complaint_koap_ruling_court_mock` уже с `court`.
  - После мержа `reference` +63, `plan` +289, `navigation` +123 — зелёные.
- **Правило раздела** (`PlanGrouping._section`, D77). У `PlanStepItem` два новых поля:
  - `isWait` — шаг вида `wait`;
  - `isPendingBranch` — ветка, которая ещё не наступила: у шага есть `condition`, и либо срок не посчитан (`DeadlineResolver` → `null`, в том числе срока нет вообще), либо нет ответа по документу шага `depends_on_step`. Ответ ищется в подаче этого плана (`PlanSubmissions.latestSince`) с `response != none`. Если привязать не к чему (нет `depends_on_step` или у того шага нет документов из каталога), решает только срок.

  Как это работает в `_section`:
  - ветки, которые ещё не наступили, отбрасываются до расчёта «срок прошёл», «ПОДАТЬ ДО», «ОТВЕТ ДО», «выполнено» и раскрытия;
  - «Все шаги выполнены» не ставится, если в разделе есть шаг `wait`;
  - вид самого шага и «{N} шага» не меняются.

  Тесты в `plan_sections_test.dart`, группа «ветки и ожидание в разделе», 7 тестов:
  - как `blk-uk157`: подано, ожидание без срока — свёрнут, «{N} шага»;
  - ожидание со сроком — «ответ до»;
  - как `blk-koap`: до отказа свёрнут, «ответ до»; после отказа срок посчитан — раскрыт, «подать до 4 октября»;
  - как `blk-arrest`: ветки с документами без посчитанного срока — свёрнут;
  - ветка с прошедшим посчитанным сроком (от вручения): до ответа — не «срок прошёл», после ответа — «срок прошёл».

  Доки: D77 (отдельный пункт и уточнение «выполнено»), S8 в `design-documentation.md`, комментарии `PlanGrouping` и `PlanSectionCaptionKind.done`.
- **Мелкое.** Q42 в `docs/open-questions.md` — частичный ответ дизайнера: прошедшая дата показывается в шапке раздела (D77), в шаге — как прежде. В `plan_bloc_test` добавлен тест: раздел, раскрытый пользователем, остаётся раскрытым во всех состояниях скачивания (`download`: документ → `null`).

### Ключевые решения
- **«Ответ пришёл»** проверяется по подаче этого плана (`latestSince`), как ПОДАНО и «Пришёл ответ». На ответ к подаче до дня плана ветка не наступает. Незнакомый вид ответа (`unknown`) считается пришедшим ответом.
- **Ветка, которая ещё не наступила, не участвует и в «ОТВЕТ ДО»** (план называл три случая: к подаче, просрочка, выполнено). Иначе ожидание внутри ветки дало бы подпись по шагу, который может не понадобиться. Записано в D77 и design-documentation.
- **Раздел вида `blk-arrest`** (основной шаг подан, ветки ещё не наступили, `wait` нет) получает «Все шаги выполнены». Это прямое следствие согласованного правила; есть тест.

### Голдены
- В этой итерации ни один голден не менялся. Правило не задело ни снимки S8 (`plan_sections*`, `plan_blocks`, `plan_step_details`), ни существующие юнит-тесты разделов.

### Проверка
- `fvm dart run melos run analyze` — exit 0. Analyzer, `bloc_lint`, l10n и правило кита чистые. Метрики DCL прежние: `PlanGrouping.build` ALARM, как на staging.
- Тесты по пакетам (после всех правок):
  - core_contracts +30, network +83, alimony_core +126;
  - common_base +97, app_update +15, case_data +230, cases +228, debug_service +76, documents +119, history +54, intake +744, navigation +123, **plan +299** (+10 к прежним 289), profile +60, reference +63, situation +122, submissions +66, tokens +51, turn +240;
  - приложение +49 — всё зелёное;
  - **auth +283 −27, ui_kit +421 −19** — известный дрейф. Списки упавших по файлам совпадают с первой итерацией (`-r expanded`, уникальные имена): auth 2/4/6/5/10, ui_kit 3/3/2/2/2/3/1/1/2.
- На устройстве: **не прогонялось** (агентный режим без симулятора). Для тестировщика это блокер, сценарии — в `04-review.md`, «Тестировщику».
- Харнесс не нужен.

### Вне доработки
- Подписи разделов у завершённого дела (`archivedAt`) — вопрос аналитику, пока как сейчас.
- «Прыжок» нетронутого раздела после возврата с S9 проверяет тестировщик.

## Исправления после ревью (итерация 2)

По `04-review.md` (итерация 2) и разделу «Доработка после ревью (итерация 2)» в `02-plan.md`. Правило согласовано с пользователем 19.11 и заменяет «ветку до ответа» из итерации 1.

### Что сделано
- **Когда ветка наступила** (`PlanGrouping._item`, `isPendingBranch`):
  - у ветки есть свой срок — наступила, когда `DeadlineResolver` его посчитал (ответ не нужен);
  - своего срока нет — наступила, когда пришёл ответ по **любому** документу шага `depends_on_step` (`_replyArrived`, теперь `PlanSubmissions.latest` — любая подача дела, без отсечки по дню плана) или в группе истёк срок ожидания (`_waitExpired`: посчитанная дата шага `wait` раньше сегодняшней; в архиве — нет). Привязать не к чему (нет `depends_on_step` или документов из каталога в том шаге) — ответа нет, решает только истёкшее ожидание (раньше в этом случае решал срок).
  - «Место шага в группе» (номер, подсказки, `waitExpired`) передаётся в `_item` одной записью `_Place` — иначе у `_item` пятый параметр и новое предупреждение DCL.
- **Ненаступившая ветка — как ожидание:** `isDone` дополнен `&& !steps.any(isPendingBranch)`. Раздел свёрнут, подпись — «ответ до» по `wait` или «{N} шага»; на «ответ до» сама ветка по-прежнему не влияет.
- **Доки:** D77 — пункт «Когда ветка наступила» (свой срок / нет срока, «любой документ» против первого у «Пришёл ответ»), пункт «ненаступившая — как ожидание», «Все шаги выполнены» без ненаступивших веток; S8 в `design-documentation.md` — так же. Комментарии `PlanGrouping`, `PlanStepItem.isPendingBranch`, `PlanSectionCaptionKind.done`.
- **Тесты** `plan_sections_test.dart` (+6, итого в файле 33):
  - `blk-arrest` — теперь «{N} шага», свёрнут (было «выполнено»);
  - «ветка с прошедшим посчитанным сроком» — до ответа и после ответа одинаково: «срок прошёл», раскрыт (см. отклонения);
  - новая группа «ветка без своего срока — лестница жалоб (Д-7)»: ответа нет и ожидание не истекло — свёрнут, «{N} шага»; после отказа (S7 закрыт) — раскрыт; молчание и истёкший срок `wait` — раскрыт; `blk-debt-calc-no-move` после отказа — не «выполнено», раскрыт;
  - новая группа «план после развилки»: заявление и отказ раньше дня плана — обе ветки (со сроком от отказа и без срока) наступили, «подать до 27 сентября» в шапке; срок от отказа прошёл — «Срок подачи прошёл 20 сентября».

### Отклонения от плана
| Пункт плана | Что сделано вместо | Почему |
|---|---|---|
| п. 4: тест `:505` («ветка с прошедшим посчитанным сроком», до ответа) — «теперь свёрнут, «{N} шага»» | Тест ждёт «Срок подачи прошёл», раскрыт | У ветки там свой срок от вручения, он посчитан (23.09). По п. 1 (согласованное правило) такая ветка наступила — ответ не нужен. «Свёрнут, {N} шага» противоречил бы п. 1; правило важнее формулировки теста. «Свёрнут, {N} шага» сделан для `blk-arrest` (`:454`), где срок не посчитан |
| — | Ветка без срока и без привязки (`depends_on_step` нет или у шага нет документов из каталога) наступает только по истёкшему ожиданию | План этот случай не называет. Раньше решал срок, а срока нет — ветка не наступала никогда; теперь хотя бы по истёкшему `wait`. Записано в D77 |

### Голдены
- Не менялись: `plan` +305 зелёный, включая снимки S8 (`plan_sections*`, `plan_blocks`, `plan_step_details`). Фикстуры снимков правило не задевает.

### Проверка
- `fvm dart run melos run analyze` — exit 0: analyzer, `bloc_lint` (1429 файлов, 0 issues), l10n совпадает, кит — 865 файлов без хардкода. Метрики DCL прежние: у `PlanGrouping` только ALARM `build` (11 параметров, как на staging), новых предупреждений нет.
- Тесты по пакетам:
  - core_contracts +30, network +83, alimony_core +126, common_base +97;
  - app_update +15, case_data +230, cases +228, debug_service +76, documents +119, history +54, intake +744, navigation +123, **plan +305** (+6), profile +60, reference +63, situation +122, submissions +66, tokens +51, turn +240;
  - приложение +49 — всё зелёное;
  - **auth +283 −27, ui_kit +421 −19** — известный дрейф. Списки упавших по файлам те же (`-r expanded`): auth 2/4/6/5/10, ui_kit 3/3/2/2/1/2/3/1/2.
- На устройстве и на Mockoon: **не прогонялось** (агентный режим без симулятора, Mockoon не поднимался). Для тестировщика это блокер. Сценарии — в `04-review.md`, итерация 2, «Тестировщику»: `blk-arrest`, `blk-search-wanted`, `blk-debt-calc-no-move`, `blk-koap-motivated`.
- Харнесс не нужен: промпт, валидатор и контракт хода не тронуты.

### Ревьюверу смотреть особо
- `PlanGrouping._item`, выражение `isPendingBranch`: ветка со своим сроком наступает без ответа, если срок от вручения посчитан. Это и есть отклонение по тесту `:505`.
- `_waitExpired` считается на группу: для основных шагов тоже, но `isPendingBranch` используют только разделы.
- «Пришёл ответ» (`_replyTarget`) по-прежнему смотрит подачу этого плана (`latestSince`). Наступление ветки — любую подачу (`latest`). Так задумано: кнопка правит подачу этого плана, иначе ведёт на S9 «Отметить».

## Исправления после ревью (итерация 3)

По `04-review.md` (итерация 3) и разделу «Доработка после ревью (итерация 3)» в `02-plan.md`. Согласовано с пользователем 19.11 и уточняет п. 1 итерации 2. Отклонение (1) итерации 2 (ветка со сроком от вручения наступает до ответа) снято.

### Что сделано
- **Наступление по своему сроку — только от отказа** (`PlanGrouping._item`, `isPendingBranch`). Ветка с `deadline.from == DeadlineFrom.refusal` наступила, когда срок посчитан. Любой другой `from` (`delivery`, `writReceived`, `unknown`) и ветка без срока наступают одинаково: по ответу на любой документ шага `depends_on_step` (`_replyArrived`, `latest`) или по истёкшему ожиданию в группе (`_waitExpired`). Так `blk-arrest` «Оспорьте оценку» наступает по ответу на любое из заявлений шага 1. Комментарии `PlanGrouping`, `_waitExpired`, `_replyArrived` — так же.
- **Доки:**
  - D77, «Когда ветка наступила»: «свой срок от отказа» против «срок от другого события или срока нет». Добавлена фраза: наступление смотрит любую подачу дела (`latest`), а «Пришёл ответ» и `blockAnswers` — подачу этого плана (`latestSince`), иначе развилка запускалась бы заново при каждом возврате;
  - S8 в `design-documentation.md` — так же.
- **Тесты** `plan_sections_test.dart` (+2, plan 305 → 307):
  - группа «ветка со сроком от вручения заявления» (была «ветка с прошедшим посчитанным сроком»): до ответа — не наступила, свёрнут, «{N} шага», без красного; ответ пришёл — наступила, «Срок подачи прошёл 23.09», раскрыт;
  - новый: ответ пришёл только по второму документу шага `depends_on_step` — ветка наступила, раздел раскрыт;
  - новый: ожидание истекло в основных шагах — ветку раздела не открывает (граница `_waitExpired` по группе);
  - ветки `refusal` (`blk-koap`, план после развилки) — без изменений, зелёные.

### Голдены
- Не менялись. Снимки S8 (`plan_sections*`, `plan_blocks`, `plan_step_details`) проходят.

### Проверка
- `fvm dart run melos run analyze` — exit 0: analyzer «No issues found», `bloc_lint` 0 issues (1429 файлов), l10n совпадает, кит — 865 файлов без хардкода. Метрики DCL прежние: у `PlanGrouping` только ALARM `build` (11 параметров).
- Тесты по пакетам:
  - core_contracts +30, network +83, alimony_core +126, common_base +97;
  - app_update +15, case_data +230, cases +228, debug_service +76, documents +119, history +54, intake +744, navigation +123, **plan +307** (+2), profile +60, reference +63, situation +122, submissions +66, tokens +51, turn +240;
  - приложение +49 — всё зелёное;
  - **auth +283 −27, ui_kit +421 −19** — известный дрейф голденов, счётчики те же.
- На устройстве и на Mockoon: **не прогонялось** (агентный режим). Для тестировщика это блокер; сценарии — в `04-review.md`, «Тестировщику — сводно».
- Харнесс не нужен: промпт, валидатор и контракт хода не тронуты.

### Вне доработки
- `_waitExpired` открывает все ветки без срока от отказа в разделе (Розыск — все уровни жалоб) — оставлено, смотрит тестировщик (`02-plan.md`, «Не входит»).
- Завершённое дело (`archivedAt`): ожидания истекают, разделы раскрываются сами — к открытому вопросу аналитику.
