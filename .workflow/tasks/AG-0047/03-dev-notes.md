# Заметки разработки — AG-0047 (часть 1)

Ветка `feature/AG-0047` от `feature/AG-0042-3` (зависимости не влиты в `staging`). Сделана только часть 1 плана (шаги 1–11); часть 2 (PDF, «Административный иск» целиком) — не трогалась, кроме оговорённого: тон `AlertCard` neutral в ките и тексты части 2 в банке v4.

## Что сделано
- **Шаг 1 — контракт** (`docs/api/openapi.yaml`, отдельный коммит `contract:`): `QuestionBlock.instructions` (`BlockInstruction`: `id, title, subtitle?, text?, steps[{text, quote?}], note?, link?`) и `notes` (`BlockNote`: `code, tone lawyer|neutral, title?, text`) — необязательные; описания `PlanStep.howto_id`, `PlanWarning.code`/`text`; `StepLink.fssp_wanted_search`. На месте, без `contract_version`. [ФОРМАТ] `rules/v2/special_blocks.md` (только наша часть: правила «инструкция клиента → `howto_id`», «фиксированная плашка → код из `notes`», таблицы кодов, строки «Коды:» у Розыска/Ареста/Расчёта/Адм. иска, формат Q79 `first_running` → `howto_id`) и architecture §7.7, §7.8.
- **Шаг 2 — банк** `question_bank/v4.json` = v3 + `instructions` (`lot_search`, `rosim_request` у `arrest_sale`) и `notes` (`calc_complex` у `debt_calc`; `admin_claim_state_fee`, `admin_claim_lawyer`, `pretrial_not_passed` у `admin_claim`). Вопросы идентичны v3 (проверено тестом). README банка (источники, «наш текст»), Mockoon `filePath`, `Dockerfile`, `.dockerignore`, `install.md` → v4.
- **Шаг 3 — ядро:** `StepLink.fsspWantedSearch` (→ `FsspSites.wantedRegistry` в `PlanLinksImpl`), `PlanStep.howtoId`, `StepLink.fromId(String?)` (статический метод enum). Тесты: старый план без `howto_id`, незнакомый id, сверка `fromId` с JSON каждого значения.
- **Шаг 4 — `reference`:** DTO, маппер, сущности `BlockInstruction` (`isSheet`), `BlockInstructionStep`, `BlockNote`, `BlockNoteTone` (`unknown` → `neutral` в маппере). Тесты: v4.json, маппер, старый кэш без ключей, round-trip формата кэша.
- **Шаг 5 — кит:** `HowToRow`, `HowToSheet` (+ `HowToSheet.show`), `CopyQuote`, `LawyerButton`, `SiteRow`, `AlertCard` tone `neutral` (кнопки необязательны), `StepCard` — слоты `instruction`, `howTo`, `guide` и порядок SPEC §1 (плашки ниже чек-листа), `StepNote.lawyer` — `LawyerButton` (`lawyerLabel`/`onLawyer`) вместо `linkLabel`/`onLink`. Иконки `menuBook`, `contentCopy`, `mail`, `supportAgent`, `send`, `chat`, `tableChart`, `warning`. Галерея — новая секция «Справка в шаге (AG-0047)», виджет-тесты на состояния и порядок слотов, снимок.
- **Шаг 6 — `plan` domain:** `PlanStepItem.instruction` (текст плашки), `howTo` (`PlanHowToItem` — шаги, цитата, совет, сайт), `linkRows`; плашки банка (`PlanStepNote.title`, тон банка, текст модели не показывается); поиск — `PlanBlocks.instructionOf`, `noteOf` (блок шага, затем весь банк); `PlanQuote.fill` — подстановка `{{путь|по умолчанию}}`, в буфер — без ёлочек. Тесты: подстановка (есть/нет/пустая строка/пробелы/не строка), группировка, архив, банк до v4, незнакомый id сайта в банке.
- **Шаг 7 — `plan` presentation:** `InfoBanner` info с `search`; `HowToRow` → `HowToSheet.show` («Скопировать» → `Clipboard` + тост «Текст скопирован», «Открыть сайт ТУ Росимущества» → `PlanLinks`, шит остаётся); ссылки — `SiteRow` столбиком при условии, иначе `SiteButton`; «Обратиться к юристу» (плашка юриста и S8-stop) → `ActionSheet` (через `SheetFrame.show`, чтобы шит не закрывался сам) с контактами строками `DocRow`; открылось — шит закрыт, нет — тост «Не удалось открыть {Telegram / Max}», шит открыт. Сервис `PlanLawyerContacts` / `PlanLawyerContactsImpl` поверх `AppUrlLauncher`, регистрация в `PlanDiModule`. `PlanRouter.findLawyer` и его реализация в `navigation` удалены. Справка работает в архиве и завершённом деле.
- **Шаг 8 — ARB** по SPEC §11: `planStopFindLawyer` → «Обратиться к юристу»; `planLinkRosimRegional` → «ТУ Росимущества», `planLinkTorgiGovLots` → «torgi.gov.ru», `planLinkRosstatSalaries` → «Таблица СЗП Росстата»; новые — условия калькуляторов, `planLinkFsspWantedSearch`, шит юриста (`planLawyer*`), `planHowToSheetTitle`, `planHowToOpenSite`, `planQuoteCopy`/`Copied`/`CopiedToast`.
- **Шаг 9 — Mockoon:** К-14 у Ареста — `howto_id: lot_search` вместо `warnings[]` (`blk-arrest`, `blk-arrest-auction`, ходы `-reply`, `-agreed`, `-auction`); в `blk-arrest` (план и ход) — новый шаг 4 «Запрос в ТУ Росимущества» с `howto_id: rosim_request` и документом `req_rosim_mock` (каталог, `has_template: false`), прежний 4 → 5, счётчики S2 5 → 6. Расчёт (`blk-debt-calc`, ходы `-debt-calc`, `-no-move`): шаг 1 — `warnings: [{code: calc_complex, text: ""}]`. Розыск: `fssp_wanted_search` в шаге 1 (`-hiding` — вместо `fssp_ip_database`, `-wanted` — добавлено). `install.md` — что смотреть.
- **Шаг 10 — docs:** D82; пакет дизайна побайтно в `docs/design/plan-step/` + строка в `docs/design/README.md`; `design.md` (новые компоненты, порядок `StepCard`, `AlertCard` neutral); `design-documentation.md` (S8-шаг, S8-stop); Q40 — реализовано; `followups.md` §29 — плашка К-14 закрыта, новый §33; строка AG-0047 в `CLAUDE.md`.
- **Шаг 11 — Розыск закрыт (К-24):** проверено по коду — `BlockRow closed` без раздела (разделы строятся только из шагов, `PlanBlocks._hasSteps`), документов нет, «Найден» нет. Правок не понадобилось.

## Отклонения от плана
| Пункт плана | Что сделано вместо | Почему |
|---|---|---|
| D81 в `decisions.md` | **D82** | D81 занят ответами 19.11 (AG-0042, часть 3, в текущем HEAD) |
| Шаг 9: «Запрос в ТУ» — проставить `howto_id: rosim_request` | шаг добавлен в `blk-arrest` с новым документом мок-каталога `req_rosim_mock` «Запрос в ТУ Росимущества» (`addressee: other`, шаблон готовится); версия мок-каталога не поднята (`v4`, как в AG-0042) | такого шага в моке не было; по правилу 5 клиента документ — «Запрос в ТУ Росимущества» |
| Шапка шита — «шапка шита ТУ» в ARB, поля инструкции с `subtitle` | заголовок шита — один ARB-ключ `planHowToSheetTitle` «Как подать обращение», подзаголовок — `subtitle` из банка; «Открыть сайт ТУ Росимущества» — `planHowToOpenSite({site})` с подписью сайта шага | шит общий для всех инструкций; пока инструкция с шагами одна. Появится вторая — заголовок в банк (followups §33) |
| `StepNote.lawyer` — «LawyerButton вместо linkLabel / onLink» | поля `lawyerLabel` + `onLawyer`, рисуются только у тона `lawyer` | нейтральная плашка «не меняется» — действия у неё нет |
| Галерея: `HowToSheet` в `SheetFrame` | образец — `HowToSheet` на `GlassPanel` с отступами `SheetFrame.bodyPadding`; шапка листа проверена тестом `HowToSheet.show` | вложенная прокрутка `SheetFrame` в списке галереи; смоук-тест галереи получил промежуточную точку «СПРАВКА В ШАГЕ (AG-0047)» — без неё 50 шагов прокрутки не доходили до «ОБРАТНАЯ СВЯЗЬ» |
| Риск плана: «кнопка остаётся внизу» шита | кнопка сайта прокручивается с листом (как у `ActionSheet`) | `SheetFrame` прокручивает тело целиком; липкая кнопка — правка `SheetFrame` (followups §33) |
| Подпись `fssp_wanted_search` | «Проверить в реестре розыска» — тот же текст, что у ссылки S4.6 (`intakeDebtorWantedLink`, ⏳ Q55) | своей подписи нет ни у клиента, ни в SPEC — не сочиняли |

## Ключевые решения
- Плашка по коду банка: тон берётся из банка, иконка — из кода (`admin_claim_state_fee`, `state_fee` → `payments`, прочие нейтральные → `info`, юрист → `gavel`). Заголовок юриста без `title` в банке — ARB «Нужна помощь юриста».
- У инструкции-плашки её `link` добавляется к сайтам шага (без повторов); у инструкции с шагами `link` — только кнопка в шите. Повторы и `unknown` в `links` отбрасываются.
- Цитата: на экране — `«…»`, в буфер — без ёлочек. Значение по умолчанию подставляется как есть, скобки — в шаблоне банка («(ФИО)»). Подстановка — на устройстве; в модель уходит только `howto_id`.
- Тексты клиента К-14, «Математика сложная?», госпошлины — с точкой в конце, как в SPEC (у клиента точка стоит после закрывающей кавычки — конец её предложения). К-14 — с двойным пробелом, прямыми кавычками.
- Шит юриста: успешное открытие закрывает шит (SPEC об этом молчит; «шит остаётся» — только при сбое).
- `ActionSheet` показан через `SheetFrame.show` со своими колбэками, а не `ActionSheet.show`: тот закрывает шит на любой кнопке, а при сбое мессенджера шит должен остаться. Кит не менялся.

## Затронутые файлы
- Контракт и правила: `docs/api/openapi.yaml`, `rules/v2/special_blocks.md` ([ФОРМАТ] и строки «Коды:»/«Формат:»), `docs/architecture.md`
- Банк и мок: `question_bank/v4.json` (новый), `question_bank/README.md`, `mockoon/alimentgo_mock.json`, `mockoon/Dockerfile`, `.dockerignore`
- Ядро: `modules/alimony_core/lib/models/enums/step_link.dart`, `models/plan/plan_step.dart` (+ `.g.dart`), `test/models/plan_test.dart`
- `reference`: `lib/data/dto/question_bank_response.dart` (+ `.g.dart`), `lib/data/mapper/question_bank_mapper.dart`, `lib/domain/entities/question_block.dart`, `test/data/dto/question_bank_v4_test.dart`, `test/data/mapper/question_bank_mapper_test.dart`
- Кит: `lib/buttons/how_to_row.dart`, `lawyer_button.dart`, `site_row.dart`, `lib/cards/copy_quote.dart`, `lib/sheets/how_to_sheet.dart` (новые); `lib/cards/step_card.dart`, `step_note.dart`, `lib/feedback/alert_card.dart`, `lib/theme/alg_icons.dart`, `lib/ui_kit.dart`, `lib/gallery/sections/step_help_section.dart` (новая), `step_details_section.dart`, `ui_kit_gallery_screen.dart`; тесты `test/patterns/step_help_test.dart`, `step_help_golden_test.dart`, `step_details_test.dart`, `test/feedback/feedback_test.dart`, `test/gallery/ui_kit_gallery_screen_test.dart`
- `plan`: `lib/domain/plan_quote.dart`, `domain/services/plan_lawyer_contacts.dart`, `data/service/plan_lawyer_contacts_impl.dart` (новые); `domain/plan_blocks.dart`, `plan_grouping.dart`, `entities/plan_screen_data.dart`, `data/service/plan_links_impl.dart`, `di/plan_di_module.dart`, `presentation/plan_screen.dart`, `plan_view.dart`, `router/plan_router.dart`; тесты `test/domain/plan_quote_test.dart`, `plan_step_help_test.dart`, `test/data/plan_lawyer_contacts_impl_test.dart`, `plan_links_impl_test.dart`, `test/presentation/plan_step_help_view_test.dart`, `plan_view_test.dart`, `plan_step_details_view_test.dart`, `plan_golden_test.dart`, `test/support/plan_fixture.dart`, `plan_harness.dart`
- `navigation`: `lib/router_impls/plan_router_impl.dart`
- ARB: `packages/common_base/lib/localization/app_ru.arb` + сгенерированные `app_localizations*.dart`
- Docs: `docs/decisions.md`, `docs/design.md`, `docs/design-documentation.md`, `docs/design/plan-step/` (новая), `docs/design/README.md`, `docs/open-questions.md`, `docs/followups.md`, `docs/install.md`, `CLAUDE.md`

**Golden-снимки, обновлённые осознанно:**
- `modules/ui_kit/test/patterns/goldens/step_details.png` — `LawyerButton` вместо ссылки, плашки ниже чек-листа;
- `modules/plan/test/presentation/goldens/plan_stop.png`, `plan_stop_narrow.png` — «Обратиться к юристу» вместо «Как найти юриста»;
- `modules/plan/test/presentation/goldens/plan_step_details.png` — `LawyerButton`, порядок слотов.

**Новые:** `modules/ui_kit/test/patterns/goldens/step_help.png`, `modules/plan/test/presentation/goldens/plan_step_help.png`.

## Проверка
- analyze: `fvm dart run melos run analyze` → чисто (0 issues; `check_ui_kit` — 873 файла, хардкода нет).
- test: `fvm dart run melos run test` → зелёные: core_contracts +30, network +83, alimony_core +131, app_update +15, case_data +240, history +71, debug_service +76, documents +120, common_base +97, reference +71, cases +231, profile +60, situation +122, tokens +51, submissions +66, **plan +334**, turn +240, navigation +126, intake +744. Красные — только известный дрейф снимков: `auth` +283 −27 (все 27 — golden: login, register, password_reset, verify_email, account_created «снимок S1.4»), `ui_kit` +439 −19. Melos из-за них останавливается до шага приложения — корневое `fvm flutter test` прогнано отдельно: +49, зелёное.
- Падающие снимки `modules/ui_kit` — известный дрейф рендеринга, не от задачи: тот же список из 19 тестов до и после (`badges`, `blocks`, `buttons`, `feedback`, `lists`, `navigation`, `submission_card`, `fonts_smoke`, `theme_section`); не перегенерировались.
- **На устройстве не проверено** — эмулятор и устройство не запускались. Тестировщику (в `APP_MODE`/`FLAVOR=dev` против Mockoon с банком v4; если на устройстве кэш банка v3 — очистить данные или дождаться TTL):
  - **Max по номеру** — `https://max.ru/+79137332363`: открывается ли чат с приложением Max и без него (браузер). Не откроется — тост «Не удалось открыть Max», шит открыт, номер виден строкой. Если схема не работает — нужна рабочая ссылка (одна константа `PlanLawyerContactsImpl.maxChatUrl`).
  - **Telegram** — `t.me/pravogolik` с приложением и без него (браузер).
  - `blk-arrest`: шаг «Проверьте имущество на торгах» — плашка К-14 и две кнопки сайтов; «Запрос в ТУ Росимущества» → кнопка → шит, в цитате ФИО должника и ОСП дела; «Скопировать» → «Скопировано» 2 с и тост; вставить из буфера — текст без «».
  - `blk-debt-calc`: обе ссылки строками с условием; «Математика сложная?» → шит юриста.
  - S8-stop: «Обратиться к юристу» → тот же шит.
  - Тост над модальным шитом (виден поверх скрима), VoiceOver/TalkBack у `CopyQuote` и `SiteRow`.
  - Завершённое дело и прежний план (S10 → S8 в архиве) — справка и юрист работают.
- Харнесс: не запускался — его нет и ключа нет (Q1). Правила модели — только текст [ФОРМАТ]; валидатора и `PromptBuilder` в коде нет.

## Ревьюверу смотреть особо
- `PlanGrouping._item`: сайт инструкции-плашки добавляется к `links` шага — дубль с моделью снимается `Set`, порядок — сначала ссылки модели.
- `PlanGrouping._note`: код из банка «побеждает» текст модели даже если модель написала текст (мок `admin_claim_lawyer` с «текст модели» — проверено тестом).
- `_showLawyerSheet` в `plan_view.dart`: `ActionSheet` без `.show()` — колбэки свои; проверить, что тост над шитом и закрытие шита после успеха — то, что хотим.
- `AlertCard` — `primaryLabel`/`onPrimary` стали необязательными; у S8-stop они по-прежнему заданы.
- `rules/v2/special_blocks.md` — правки только в нашей части ([ФОРМАТ], «Коды:», строка «Формат:» у Q79); текст клиента не тронут.

## Известные ограничения / TODO
- Часть 2 плана — не сделана (followups §33).
- «Наш текст» (К-41) и ⏳ Q76 (2)–(4) — на согласовании у клиента: подписи сайтов, шапка шита, связки шагов, «Скопировать»/«Скопировано», тосты, «Написать в …». Сайты ТУ по регионам — общий rosim.gov.ru.
- Вопросы: подпись ссылки `fssp_wanted_search` на S8 — взята из S4.6, своей нет; `title` инструкции-плашки (`lot_search` — «Как найти лот») не показывается, но обязателен по схеме — наш текст.

## Исправления по ревью (итерация 1)

### Исправлено
- **Важное — пустая плашка** (`modules/plan/lib/domain/plan_grouping.dart`, `_note`): код не нашёлся в банке (банк v3 в кэше, банк не загрузился, архив без банка) и текст модели пустой или из пробелов — плашки нет (`_note` возвращает `null`, в списке — `?_note(…)`). Правило одно для всех кодов, `lawyer_required` с пустым текстом тоже пропускается. Код без банка, но с текстом модели — плашка как раньше (вид по коду, текст модели). Тест `plan_step_help_test.dart` «банк без инструкций и плашек (до v4)» переписан (`calc_complex` → плашек нет, у шага 4 остаётся только `admin_claim_lawyer` с текстом модели); новый — «банк не загрузился — плашки по кодам без текста модели пропущены». Сброс кэша банка по незнакомым `howto_id` / кодам — не делался, остаётся в «Вне scope» ревью.
- **Метрики DCL:** сборка справки шага вынесена из `PlanGrouping._item` в `_help(step, bank, facts)` → запись `(instruction, howTo, links, notes)`, в `_item` — деструктуризация; `HowToSheet.show` — метод экземпляра (`HowToSheet(steps:, note:, actionLabel:, onAction:).show(context, title:, subtitle:, closeSemanticsLabel:)`, как `ActionSheet(...).show` и `Toast(...).show`); открытие мессенджера из шита юриста — метод `_PlanViewState._openLawyer` вместо вложенной функции в `builder`. Три предупреждения ревью (`HowToSheet.show` 8 параметров, вложенность 4 у `_showLawyerSheet`, цикломатическая 20 у `_item`) ушли; оставшиеся в `plan` / `ui_kit` / `navigation` — прежние, не от задачи (`PlanGrouping.build`, `PlanRouter(Impl).openDocument`, `Toast.show`).
- **Двойной тап в шите юриста** (`plan_view.dart`): флаг состояния `_isOpeningLawyer` — пока `PlanLawyerContacts.open` не вернулся, нажатия «Написать в Telegram / Max» не считаются (сброс в `finally`). Тест «шит юриста: повторное нажатие, пока чат открывается, — мимо»: фейк получил `pending` (`Completer`), три нажатия → одно открытие и один тост, после завершения нажать снова можно.
- **Диктор в `HowToSheet`** (`modules/ui_kit/lib/sheets/how_to_sheet.dart`): текст шага — `Semantics(label: '{N}. {текст}', excludeSemantics: true)`, номер в круге по-прежнему скрыт. Тест кита — `find.bySemanticsLabel('1. Откройте сайт.')`. На устройстве (VoiceOver / TalkBack) не проверено — тестировщику. `docs/design.md` — строка `HowToSheet` (вызов `.show` и чтение номера).
- **README банка** (`question_bank/README.md`): `title` `rosim_request` «Как подать обращение в ТУ Росимущества» убран из «нашего текста» — это подпись кнопки клиента («замечания» 09.11, стр. 99); `note` `rosim_request` помечен как сокращение фразы клиента (без «но», с заглавной; SPEC §3, ⏳ Q76 (3)). Сам `v4.json` не менялся.

### Не исправлено осознанно
- **Мок `blk-arrest`, `ready_to_submit` 6** — не менял. У всех шести документов плана `blk-arrest` (`pet_arrest_mock_01…05`, `req_rosim_mock`) `has_template: false`, не только у нового. По «осознанному компромиссу» в `docs/install.md` (строка `GET cases`, AG-0039 / AG-0042) «К подаче N» на S2 у демо-дел блоков — все документы плана, хотя S3 их не считает. До задачи было 5 из 5 документов без шаблона; 5 из 6 сломало бы это правило внутри одного дела. Если компромисс снимать — во всех `blk-*` разом, это шире замечания. Чекбокс в `04-review.md` не отмечен.

### Golden-снимки
Не обновлялись: правки не меняют пикселей (`step_help.png`, `plan_step_help.png` прошли как есть).

### Коммиты
- `d758be1` — plan: без пустой плашки, справка шага в `_help`
- `601e407` — plan: защита от двойного тапа в шите юриста
- `f4afd13` — ui_kit: номер шага для диктора, `HowToSheet(...).show`
- `51a101f` — plan: деструктуризация справки (DCL `prefer-moving-to-variable`)
- `c90b66e` — question_bank: README v4

### Проверка
- `fvm dart run melos run analyze` → exit 0: `dart analyze` — No issues, `bloc lint` — 0 issues, l10n совпадает, кит — 873 файла без хардкода; DCL — только прежние нефатальные метрики.
- Тесты: `plan` +336 (было +334, два новых), `navigation` +126, корень +49 — зелёные; `ui_kit` +439 −19 — те же 19 снимков известного дрейфа рендеринга (список как выше), не перегенерировались. `auth` не прогонялся — не задет.
- На устройстве не проверено.

# Часть 2

Ветка та же — `feature/AG-0047`, 15 коммитов поверх `c90b66e` (шаги 12–22 плана). Разработку начал агент-разработчик. Его трижды обрывала сеть до API, после остановки заканчивал планировщик: перепроверил незакоммиченное, починил тестовый DI `navigation`, прогнал проверки и сборки, записал эти заметки. Решение — D83.

## Что сделано
- **Шаг 12.** В D82 и S8 записано: если кода нет в банке и текст модели пустой — плашки нет.
- **Шаг 13, контракт** (отдельный коммит `contract:`, на месте по D44):
  - `PlanBlock.warnings[]`, `Deadline.from: last_reply`, `PlanStep.overdue_documents[]`, `StepLink.admin_claim_guide`;
  - `GET /api/v1/guides/{guide_id}` — `proposed`, `security: []`, `application/pdf`, `404 guide_not_found`;
  - [ФОРМАТ] `rules/v2`, architecture §7.7 и §7.8.
- **Шаг 14, ядро:** новые поля и enum. `DeadlineResolver.resolve(…, lastReplyAt:)` — тесты, включая пример SPEC §6 (23.10 → 09.11).
- **Шаг 15, кит:**
  - `GuideFileRow` — 4 состояния;
  - подпись `DocRow` у любого статуса;
  - предупреждение — первый элемент `BlockSection.children`;
  - пилюля — `StatusPill deadEnd`;
  - секция галереи «Административный иск».
- **Шаг 16, `reference`:**
  - `GuideRepository`: remote — через `FileDownloader`, без токена; local — `<support>/guides/admin_claim.pdf`, запись через `.part`;
  - DI в модуле, тесты.
- **Шаг 17, открытие файла:**
  - `FileOpenService` в `common_base` на `open_filex` 5.0.0, точный пин;
  - Android — `FileProvider` пакета, разрешения хранилища и медиа пакета убраны из итогового манифеста;
  - регистрация в `lib/di/core_di_module.dart`.
- **Шаг 18, домен `plan`:**
  - `PlanLastReply` — дата из `rawFacts`;
  - `overdue_documents` и бейдж «Срок подачи прошёл» — только при прошедшем сроке, в «Скачать все» тоже;
  - `guide` шага вместо `SiteButton`;
  - предупреждение блока с целью «Сначала подать жалобы» — первый основной шаг с `complaint_*`, иначе кнопки нет.
- **Шаг 19, bloc и view:**
  - use cases `Check` / `Download` / `OpenGuide`;
  - состояния PDF в `PlanBloc`, проверка файла при входе;
  - `AlertCard` neutral с прокруткой к шагу;
  - только чтение — PDF работает, кнопки у предупреждения нет;
  - тесты bloc и виджетов.
- **Шаг 20, ARB:** тексты по SPEC §4, §6, §11; `AppFileSize` («1,2 МБ»).
- **Шаг 21, Mockoon:**
  - `GET /guides/admin_claim` — копия PDF клиента (`mockoon/files/admin_claim_guide.pdf`), прочие id — `404`;
  - демо-дела `blk-admin-claim` (срок прошёл), `blk-admin-claim-ontime`, `blk-admin-claim-inaction`.
- **Шаг 22, docs:** D83, `design.md`, S8 в `design-documentation.md`, followups §33, `install.md`, `CLAUDE.md`.

## Отклонения от плана
| Пункт плана | Что сделано вместо | Почему |
|---|---|---|
| 15: слот предупреждения у `BlockSection` | первый элемент `children` | API раздела не меняли: план разрешал любой из двух вариантов |
| 18: размер PDF «с сервера» | до скачивания размера нет, после — по файлу | `HEAD` не делаем; SPEC допускает строку без размера |
| 13: эндпоинт с авторизацией | `security: []`, `FileDownloader` без токена | файл общий, без ПДн (D83) |
| — | `NetworkConfig` и `FileOpenService` в тестовом DI `navigation` | DI `plan` теперь тянет `GuideRepository`: без регистрации падали 13 тестов `plan_flow_test` |

## Ключевые решения
- **Дата `last_reply` берётся из `rawFacts` в `plan`, а не в ядре** (D74: `Facts` ветку `blocks` не разбирает). S3 дату не передаёт: там этот срок относительный.
- **Ходатайство появляется по прошедшему сроку без нового хода.** Это правило показа, как в D77.

## Проверка
- `analyze`:
  - `fvm dart analyze --fatal-infos` — No issues;
  - bloc lint — 0;
  - l10n совпадает;
  - кит — 886 файлов без хардкода.
- Тесты:

  | Пакет | Результат |
  |---|---|
  | `alimony_core` | +139 |
  | `reference` | +81 |
  | `common_base` | +105 |
  | `plan` | +379 |
  | `navigation` | +126 |
  | корень | +49 |
  | `ui_kit` | +446 −19 |

  В `ui_kit` 19 красных — известный дрейф снимков, тот же список, что раньше.
- Новые golden-снимки: `plan/test/presentation/goldens/plan_admin_claim.png`, `ui_kit/test/patterns/goldens/admin_claim.png`. Прежние не менялись.
- Сборки с `open_filex`: `fvm flutter build apk --debug --dart-define=FLAVOR=dev` ✓, `fvm flutter build ios --no-codesign --debug --dart-define=FLAVOR=dev` ✓.
- На устройстве не проверено.
- Харнесс не запускался: его нет, ключа нет (Q1).

## Ревьюверу смотреть особо
- `PlanGrouping`: `overdue_documents`, бейдж, «Скачать все»; цель «Сначала подать жалобы» — только основные шаги.
- `GuideLocalDataSourceImpl`: атомарная запись через `.part`, файл пропал между входами.
- Итоговый Android-манифест: убраны ли разрешения `open_filex`.
- `FileDownloader` для гайда — без токена и без тела ответа в логе.

## Тестировщику
- **PDF:** скачать; открыть (Android и iOS); ошибка сети → «Повторить»; «Скачано» после повторного входа; удалить файл (очистка данных) → снова «Скачать».
- **Адм. иск,** три демо-дела: срок прошёл (пилюля и ходатайство), в срок («ПОДАТЬ ДО»), бездействие (без срока).
- **Предупреждение:** есть ли кнопка и куда прокручивает; в архиве — без кнопки.
- Всё из части 1, что ещё не проверено: Telegram и Max, шит ТУ, VoiceOver.

## Часть 2 — исправления по ревью (итерация 1)

Вход — `04-review.md`, «# Часть 2 — итерация 1». 7 коммитов поверх `8860b43`. Исправлено 5 из 6 замечаний, одно оставлено намеренно.

### Что исправлено
- **Важное: счётчик документов S8 и S3 без непоказанного ходатайства.**
  - В ядре — одна функция `Plan.shownDocuments({isOverdueShown})` (`alimony_core/lib/models/plan/plan_shown_documents.dart`). Она возвращает `Plan.documents` без `overdue_documents` тех шагов, где они не показаны. Документ, который стоит ещё и в документах шага, в «или» или в показанных `overdue_documents` другого шага, остаётся.
  - S8 (`PlanGrouping`) передаёт предикат «срок шага прошёл». Дату срока считают общие `_resolved` / `_isPast` — те же, что у строк шага и `_waitExpired`. Через этот счётчик теперь идут и метрика, и признак S8-wait / подсказки.
  - S3 (`CaseHubBuilder`) вызывает функцию без предиката: даты последнего ответа у S3 нет, поэтому ходатайство не считается ни в сводке, ни в «готово / нужны данные».
  - Обновлены D83 и followups §33 («Срок иска на S3»).
  - Новые тесты: ядро (4), S8 «метрика — ходатайство только при прошедшем сроке» (в срок, бездействие, прежняя версия; метрика совпадает с числом строк), S3 «overdue_documents не в счёт».
- **Тон предупреждения без кода в банке.** Было `InfoBanner` с тоном по умолчанию `info` (синий). Стало `StepNote` neutral без заголовка — так же S8 показывает незнакомый код плашки шага. `BannerTone.neutral` в ките помечен «в alimentgo не используется», поэтому его не брал. Слово в D83 уточнено, в S8 `design-documentation.md` добавлена строка. Новый widget-тест.
- **Запись PDF** (`GuideLocalDataSourceImpl.write`):
  - пустой ответ → `GuideStorageFailure` («Не скачалось» → «Повторить»), прежний файл не трогаем;
  - у каждой записи свой `.part` (`<имя>.pdf.<pid>.<мкс>.<seq>.part`);
  - если `rename` не удался, а готовый файл уже лежит, возвращаем его, а не ошибку;
  - остаток `.part` удаляется в `finally`.
  - Тесты: пустой ответ с прежним файлом и без него, две записи разом (обе «Скачано», в папке только `.pdf`).
- **Mockoon, `q22_2`.** В `processing` хода `mock-block-admin-claim-inaction` теперь `osp_only`, как в `ready`.
- **Демо-дело для «Сначала подать жалобы»** — `blk-admin-claim-complaints`:
  - ход `mock-block-admin-claim-complaints`: «Не подавались», ответ 2 дня назад;
  - основной шаг 1 «Подайте жалобу начальнику ОСП» (`complaint_base_mock_01`, шаблон есть), затем раздел иска; у предупреждения есть кнопка, иск в срок;
  - добавлено в список дел (вариант «Спецблоки», теперь 20 дел), в `GET cases/{id}` и в три ответа подач (название, ход, `facts.blocks.admin_claim`), в `GET plan` и отдельным маршрутом хода.
  - **Попутно:** в список по `MOCKOON_BLK_CASES` (ответ по умолчанию, на Render он включён) добавлены `blk-admin-claim-ontime`, `-inaction` и `-complaints`. Раньше их там не было, хотя `install.md` обещал «те же дела». Остальные записи этого ответа не синхронизировал: у `blk-admin-claim` там старые название и счётчики, это вне замечания.
  - Обновлены `install.md` и D83.

### Что не исправлено
- **Срок `last_reply` без «от чего» в архиве** (`plan_view.dart`, `_deadlineText`). Текста «с последнего ответа» нет ни в SPEC, ни у клиента — по правилам не сочиняем. Вопрос записан в `docs/followups.md` §33 (⏳ К-41). Чекбокс не отмечен.

### Проверка
- `fvm dart analyze --fatal-infos` — No issues. `yes n | fvm dart run melos run analyze`: l10n совпадает, кит — 887 файлов без хардкода.
- Тесты:

  | Пакет | Результат |
  |---|---|
  | `alimony_core` | +143 (+4) |
  | `plan` | +381 (+2) |
  | `cases` | +232 |
  | `reference` | +84 (+3) |
  | `navigation` | +126 |
  | корень | +49 |
  | `ui_kit` | +446 −19 |

  В `ui_kit` 19 красных — известный дрейф снимков, кит не трогал.
- Снимки не обновлялись: `plan_admin_claim.png` — дело «срок прошёл», метрика там не меняется.
- Новый план мока разобран `Plan.fromJson`, проверка временным тестом (удалён).
- На устройстве не проверено. Mockoon локально не поднимал — JSON проверен разбором.

### Тестировщику
- `blk-admin-claim-ontime`: метрика «документов» в шапке S8 и счётчики S3 — без ходатайства. `blk-admin-claim`: на S8 ходатайство в метрике есть, на S3 нет (даты нет, followups §33).
- `blk-admin-claim-complaints`: «Сначала подать жалобы» прокручивает к основному шагу 1.
- Уход с S8 во время скачивания PDF и повторное «Скачать» → «Скачано».
