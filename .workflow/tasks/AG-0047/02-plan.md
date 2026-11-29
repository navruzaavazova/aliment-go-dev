# План реализации — AG-0047

Согласовано 19.11.2026. Задача делится на две части: **часть 1** — сейчас; **часть 2** (адм. иск целиком и PDF) — следующий цикл, когда будет готова часть 1.
Вход: анализ AG-0041 («Ответы 16.11», п. 5, 8; И-2, И-5, А-3, А-4, Р-3, Ро-2, Ро-4) и пакет дизайна `.workflow/design/project/tasks/AG-0047/` (SPEC v1). `01b-design.md` нет, пакет — итог дизайна.

## Подход
- **Тексты клиента берутся из банка по id, а не из модели и не из ARB.** Так они версионируются вместе с банком (SPEC §11). Модель выбирает только id: `howto_id`, код плашки, id ссылки.
- **Инструкции — `QuestionBank.blocks[].instructions[]`.** Каждая инструкция: `{id, title, subtitle?, text?, steps?: [{text, quote?}], note?, link?}`.
  - Вид задаёт сама инструкция: если `steps` не пусты — `HowToRow` и шит, иначе `text` в `InfoBanner` info в шаге.
  - В `quote` — плейсхолдеры `{{путь|по умолчанию}}`: `{{debtor.full_name|ФИО}}`, `{{enforcement.osp.name|ОСП}}`. Подставляет экран из `Facts`; значения нет — подставляется текст по умолчанию в скобках, как у клиента: «(ФИО)».
  - Отвергнуто: разметка в `text` (парсер, разметка в тексте клиента) и ARB.
- **Фиксированные плашки — `QuestionBank.blocks[].notes[{code, tone: lawyer|neutral, title?, text}]`.** Шаг ссылается на плашку через `warnings[].code`.
  - Код есть в банке — показываем заголовок и текст банка, `text` модели не показываем (он может быть пустым).
  - Кода в банке нет — как сейчас (`lawyer_required`, `state_fee`, прочие).
  - Коды наши: `calc_complex` («Математика сложная?»), `admin_claim_state_fee`, `admin_claim_lawyer`, `pretrial_not_passed`.
- **Поиск инструкции и плашки — как `PlanBlocks.checklistOf`:** сначала блок шага, затем весь банк. Не нашли — слота нет.
- **Юрист.** Контакты (К-7) — константы в `plan`, рядом с адресами `PlanLinksImpl` (D74). Шит — `ActionSheet` во view. `PlanRouter.findLawyer` удаляется.
- **Банк — новым файлом `question_bank/v4.json`.** Кэш на устройстве ключуется по `version`: правка v3 на месте не дошла бы до устройств, где v3 уже закэширован. v3 остаётся историей. В v4 сразу кладём и тексты части 2, чтобы не выпускать v5.
- **Контракт — на месте по D44, без `contract_version`** (прецеденты D73–D75), отдельным коммитом `contract:`.
- **Валидатора и `PromptBuilder` в коде нет**, поэтому правила для них — это правки [ФОРМАТ] в `rules/v2/special_blocks.md` (наша часть файла, на месте, как в D76) и `architecture §7.7`. Харнесс не запускается: его нет, ключа тоже нет (Q1).

## Шаги — часть 1

1. **Контракт** (`docs/api/openapi.yaml`, коммит `[AG-0047] contract: …`):
   - `QuestionBlock.instructions` и `notes` — по «Подходу», все поля необязательные; нет ключа — пусто (старый кэш);
   - описание `PlanStep.howto_id`: id инструкции из банка, вне банка — отбрасывает валидатор;
   - описание `PlanWarning.code`: коды из `notes` банка берут текст из банка;
   - `StepLink` + `fssp_wanted_search`.

   Затем `architecture §7.7` (проверки `howto_id`, кодов плашек, ссылок) и [ФОРМАТ] `rules/v2` («инструкция клиента» → `howto_id`, «желтый блок / с кнопкой на мои контакты» → код плашки; таблица кодов у Ареста и Расчёта).
2. **Банк v4** (`question_bank/v4.json` = v3 + новое; README банка; Mockoon `filePath` → v4). Тексты клиента дословно — источники в SPEC §2, §3, §6, §7 и §11.
   - Инструкции блока `arrest_sale`:
     - `lot_search` — плашка с текстом К-14 и `link: rosim_regional`;
     - `rosim_request` — шит: три шага по инструкции 16.11 плюс наши связки (SPEC §3), цитата из правил «Ареста» с плейсхолдерами, совет про e-mail в `note`, `link: rosim_regional`. Строки про личный кабинет и Госуслуги нет (⏳ Q76 (3)).
   - Плашки:
     - `debt_calc`: `calc_complex` — tone `lawyer`;
     - `admin_claim`: `admin_claim_state_fee` (neutral, два абзаца правила 3), `admin_claim_lawyer` (lawyer, правило 5) и `pretrial_not_passed` (заголовок «Досудебный этап не пройден», текст правила 1).

   Наши тексты в банке помечаются, как `hint` в D74 (README банка).
3. **Ядро** (`alimony_core`):
   - `StepLink.fsspWantedSearch` → `FsspSites.wantedRegistry`;
   - `PlanStep.howtoId` (`howto_id`), `build_runner`;
   - разбор id ссылки из строки — статический помощник рядом с enum, потому что банк хранит id строкой (`reference` от ядра не зависит);
   - тесты `fromJson`: старый план без `howto_id`, незнакомый id ссылки.
4. **`reference`:** DTO, маппер, сущности `BlockInstruction` (`steps`, `quote`, `note`, `link` строкой) и `BlockNote` (`tone` — enum с `unknown` → neutral). Тесты маппера, в том числе старый кэш без ключей.
5. **Кит** (`modules/ui_kit`, галерея и golden-снимки на каждое состояние):
   - `StepCard` — новые слоты `instruction`, `howTo`, `guide`; порядок по SPEC §1, `notes` ниже `checklist`;
   - `HowToRow`;
   - `HowToSheet` — содержимое `SheetFrame`: шаги с номерами, `CopyQuote`, строка-совет, кнопка;
   - `CopyQuote` — «Скопировать» → «Скопировано» на 2 с, колбэк копирования снаружи;
   - `LawyerButton`;
   - `StepNote.lawyer` — `LawyerButton` вместо `linkLabel` / `onLink`;
   - `SiteRow` — ссылка с условием второй строкой;
   - `AlertCard` tone `neutral` — `primaryLabel` / `onPrimary` станут необязательными. Тон нужен части 2, но это кит, поэтому он здесь.

   `GuideFileRow` — в части 2.
6. **`plan` domain** (`PlanGrouping`, `PlanScreenData`):
   - у `PlanStepItem` появляются `instruction` (банер: текст и ссылки) или `howTo` (шит), плашки из `notes` банка с `title` и `tone`;
   - условия ссылок для `SiteRow` — по id ссылки;
   - подстановка цитаты — чистая функция в domain с тестами: есть значение, нет значения, пустая строка;
   - в буфер обмена уходит текст без кавычек-ёлочек.
7. **`plan` presentation** (`plan_view.dart`):
   - инструкция в шаге — `InfoBanner` info, иконка `search`;
   - `HowToRow` → `SheetFrame` + `HowToSheet`; «Скопировать» — `Clipboard` и тост «Текст скопирован»; «Открыть сайт» — `PlanLinks`;
   - ссылки: если хоть у одной ссылки шага есть условие — `SiteRow` столбиком, иначе `SiteButton`;
   - «Обратиться к юристу» в плашке юриста и на S8-stop → `ActionSheet` «Обратиться к юристу» с двумя контактами. Telegram — `AppUrlLauncher.telegram('pravogolik')`, Max — по номеру. Не открылось — `Toast` «Не удалось открыть {Telegram / Max}», шит остаётся открытым;
   - открытие контактов — через сервис `plan` поверх `AppUrlLauncher` (по образцу `PlanLinks`), регистрируется в DI модуля;
   - `findLawyer` убрать из `PlanRouter` и `plan_router_impl.dart`;
   - только чтение (архив, завершённое дело): справка работает (SPEC §9).
8. **ARB** (`packages/common_base/lib/localization/app_ru.arb`) — по таблице SPEC §11:
   - `planStopFindLawyer` → «Обратиться к юристу»;
   - подписи `rosim_regional` / `torgi_gov_lots` / `rosstat_salaries`;
   - условия ссылок калькуляторов;
   - `fssp_wanted_search`;
   - шит юриста, тосты, «Скопировать» / «Скопировано», «Текст скопирован», шапка шита ТУ.

   Тексты PDF и адм. иска — в части 2.
9. **Mockoon:**
   - `blk-arrest`: шаг торгов — `howto_id: lot_search`, ссылки `rosim_regional` и `torgi_gov_lots` (плашку К-14 из `warnings[].text` убрать, followups §29); шаг «Запрос в ТУ» — `howto_id: rosim_request`;
   - `blk-debt-calc`: шаг 1 — `warnings: [{code: calc_complex, text: ""}]`, обе ссылки (К-18);
   - `blk-search*`: ссылка `fssp_wanted_search`;
   - `docs/install.md` — что смотреть.
10. **Docs:**
    - D81 в `decisions.md`;
    - пакет дизайна побайтно → `docs/design/plan-step/` (`SPEC.md`, `screens.html`, `support.js`) и строка в `docs/design/README.md`;
    - `design.md` — новые компоненты и порядок `StepCard`;
    - `design-documentation.md` — S8-шаг и S8-stop;
    - Q40 — реализовано; `followups.md` §29 — плашка К-14 закрыта;
    - строка AG-0047 в `CLAUDE.md` (часть 1).
11. **Розыск закрыт (К-24):** проверить, что `BlockRow closed` без раздела и документов (D74/D77); правок не ожидается.

## Часть 2 — «Административный иск» и PDF (та же ветка `feature/AG-0047`)

Согласовано 19.11: ветка та же, правка docs по итерации 2 ревью части 1 входит сюда. Кадры — SPEC §4, §6, §9, §11; банк v4 уже содержит `admin_claim_state_fee`, `admin_claim_lawyer` и `pretrial_not_passed`, новой версии банка нет.

12. **Правка по ревью части 1 (итерация 2).** В D82 (`docs/decisions.md`) и в описании S8 (`docs/design-documentation.md`) одной фразой: если кода нет в банке и текст модели пустой, плашки нет. Это, например, старый кэш банка или банк не загрузился.
13. **Контракт** (`openapi.yaml`, на месте по D44, отдельный коммит `contract:`):
    - `PlanBlock.warnings[]` (`PlanWarning`) — предупреждения блока вверху раздела; код из `notes` банка, текст из банка;
    - `Deadline.from` + `last_reply` — дата из `blocks.admin_claim.last_reply.date` (`FollowUpAnswer` со `status: yes`); при `no` (бездействие) срока нет;
    - `PlanStep.overdue_documents[]` (`TemplateId`) — документы, которые S8 показывает только при прошедшем сроке шага; они тоже входят в `Plan.documents` и `missing_fields`;
    - `StepLink` + `admin_claim_guide`;
    - эндпоинт `GET /api/v1/guides/{guide_id}`: `x-status: proposed` (согласовано 19.11), `200 application/pdf` — байты, `Content-Length`; `404 guide_not_found`; ПДн нет.

    Затем [ФОРМАТ] `rules/v2` и `architecture §7.7`:
    - правило 1 → `pretrial_not_passed` в `Plan.blocks[]` блока `admin_claim` при `appeal_levels ∈ none | osp_only`;
    - правило 2 → `deadline {working_days 10, from: last_reply}` и ходатайство о восстановлении срока в `overdue_documents`; при бездействии `deadline: null`;
    - правило 4 → ссылка `admin_claim_guide`;
    - К-11 → госпошлина шагом `action` с `admin_claim_state_fee`; правило 5 → `admin_claim_lawyer` у шага иска.

    Валидатор: `overdue_documents` ⊆ каталог и только у шага с `deadline`; код предупреждения блока — из `notes` банка.
14. **Ядро:**
    - `PlanBlock.warnings`, `PlanStep.overdueDocuments`, `DeadlineFrom.lastReply`, `StepLink.adminClaimGuide`;
    - `DeadlineResolver`: `from: last_reply` берёт дату отсчёта из нового необязательного параметра (`lastReplyAt`). Ветку `blocks` `Facts` ядра по-прежнему не разбирает (D74). Дату достаёт `plan` из `Case.rawFacts` (`RawFacts.at('blocks.admin_claim.last_reply')` → `status: yes` и `date`);
    - тесты: срок есть, бездействие, даты нет, выходной на 4 ноября (пример SPEC §6: ответ 23.10 → срок 09.11).
15. **Кит:**
    - `GuideFileRow` — 4 состояния по SPEC §4, на ось состояний — golden-снимок;
    - у `BlockSection` — слот предупреждения над шагами (или первым элементом `children`, как удобнее киту);
    - пилюля error «Срок подачи прошёл» в слоте `badge` — есть в ките пилюля → берём её.

    Галерея.
16. **PDF — данные** (`reference`, справочный материал с бэкенда):
    - `GuideRepository` с методом `download(guideId)` → `Result<GuideFile>`; `GuideFile` — путь и размер;
    - remote — через `FileDownloader` из `network` (`ResponseType.bytes`), url — в `reference_urls.dart`;
    - файл пишется в каталог поддержки приложения (`path_provider`, ПДн нет) под стабильным именем; повторный вход на S8 видит файл — состояние «Скачано»;
    - сбой — `AppFailure`; DI — в модуле `reference`; тесты: успех, сеть, повтор, файл уже есть.
17. **PDF — открытие:**
    - `FileOpenService` в `common_base/services`, реализация на `open_filex`: точный пин; совместимость с Flutter из `.fvmrc` проверить сборкой Android и iOS (`flutter build apk --debug`, `flutter build ios --no-codesign --debug`), не по changelog. Нужна конфигурация платформ (Android `FileProvider`) — сделать и описать;
    - пакет не собирается — запасной вариант: «Открыть» через `ShareFileService` (системное «Поделиться»); отклонение записать.
18. **`plan` domain:**
    - `PlanBlockSection` получает предупреждения блока (`pretrial_not_passed` → заголовок и текст из `notes` банка; кода в банке нет и текста нет — предупреждения нет, как у плашек шага);
    - цель кнопки «Сначала подать жалобы» — `planNumber` первого **основного** шага, у которого среди `documents` или документов вариантов есть `complaint_*` из каталога. Такого шага нет — кнопки нет (⏳ К-40). В архиве и у завершённого дела — без кнопки;
    - срок шага `from: last_reply` — через `lastReplyAt` из `rawFacts`;
    - `overdue_documents` попадают в строки документов шага только при прошедшем сроке (дата раньше сегодня). Вместе с ними — бейдж `overdue` («Срок подачи прошёл») вместо «ПОДАТЬ ДО» и подпись у строки ходатайства (SPEC §6). Срок не посчитан или ещё не прошёл — документов нет. Пилюля — только у шагов с непустым `overdue_documents`, Q42 у остальных не меняется. В «Скачать все» ходатайство входит, только когда показано;
    - `admin_claim_guide` уходит из `links` в отдельное поле шага `guide` (слот `guide`), а не в `SiteButton`.

    Тесты на всё перечисленное.
19. **`plan` presentation и bloc:**
    - `AlertCard` neutral первым в разделе; кнопка → прокрутка к шагу (по образцу `PlanScrollToBlockCommand`, своей командой);
    - `GuideFileRow`: состояния в `PlanBloc` по `guideId`. При входе проверяем, лежит ли файл, — тогда «Скачано». Тап «Скачать» → «Скачивается…» → «Скачано · {размер}» / ошибка «Повторить»; «Открыть» — `FileOpenService`;
    - событие «Подготовлен документ» (D80) скачивание не пишет;
    - только чтение (SPEC §9): PDF работает, у предупреждения кнопки нет;
    - тесты bloc и виджета на каждое состояние.
20. **ARB** — по SPEC §4, §6, §11:
    - подписи PDF: «Скачать инструкцию по иску (PDF)», «PDF · {размер} · для вас, в суд не подаётся», «PDF · для вас, в суд не подаётся», «Скачивается…», «Инструкция по иску (PDF)», «Скачано · {размер}», «Открыть», «Не скачалось. Проверьте интернет», «Повторить»;
    - «Сначала подать жалобы», «Срок подачи прошёл», пояснение к ходатайству;
    - размер — русским форматом («1,2 МБ»), функция в слое виджетов или `AppDateFormat`-подобном помощнике `common_base`.

    Заголовок предупреждения и тексты плашек уже есть в банке.
21. **Mockoon:**
    - `GET /api/v1/guides/admin_claim` отдаёт копию `docs/client/инструкция административный иск 16.11.2026.pdf` файлом (`mockoon/files/…`; Docker-образ: `.dockerignore`, `render.yaml` пропускают файл); `404` для прочих id;
    - мок-каталог: `pet_restore_deadline_mock` (ходатайство о восстановлении срока, `addressee: court`, шаблон готовится), `claim_court_control_mock` (заявление о судебном контроле), если его нет;
    - `blk-admin-claim`, план и ход:
      - `Plan.blocks[admin_claim].warnings: [pretrial_not_passed]` при `appeal_levels: osp_only`;
      - шаг 1 «Оплатите госпошлину» (`action`, `admin_claim_state_fee`);
      - шаг 2 «Подайте административный иск»: `claim_admin_mock`, `overdue_documents: [pet_restore_deadline_mock]`, `deadline {working_days 10, from: last_reply}`, `checklist_id: admin_claim_docs`, `links: [admin_claim_guide]`, `admin_claim_lawyer`;
      - шаг 3 «Подайте заявление о судебном контроле» с `condition`;
    - в `facts` дела `last_reply` с датой, при которой срок уже прошёл. Второе демо-дело (`blk-admin-claim-ontime` или вариант на «бездействие») — если без него не показать «ПОДАТЬ ДО»; решение и сценарии — в `docs/install.md`.
22. **Docs:**
    - D83 в `decisions.md` (или продолжение D82 — как удобнее по реестру): `PlanBlock.warnings`, `last_reply`, `overdue_documents`, PDF и эндпоинт, К-40 до ответа;
    - `design.md` — `GuideFileRow`, предупреждение в `BlockSection`;
    - `design-documentation.md` — S8, раздел иска;
    - `followups.md` — К-40 и сброс кэша банка по незнакомому коду, если ещё не записаны;
    - `docs/install.md` — PDF в моке;
    - строка AG-0047 в `CLAUDE.md` (часть 2).

## Затрагиваемые модули и файлы (часть 1)
- `docs/api/openapi.yaml`, `docs/architecture.md` §7.7, `rules/v2/special_blocks.md` ([ФОРМАТ]), `question_bank/v4.json` и README, `docs/decisions.md`, `docs/design.md`, `docs/design-documentation.md`, `docs/design/plan-step/`, `docs/design/README.md`, `docs/open-questions.md`, `docs/followups.md`, `docs/install.md`, `CLAUDE.md`
- `modules/alimony_core/lib/models/enums/step_link.dart`, `models/plan/plan_step.dart`
- `modules/reference/lib/data/dto/question_bank_response.dart`, `data/mapper/question_bank_mapper.dart`, `domain/entities/question_block.dart`
- `modules/ui_kit/lib/cards/step_card.dart`, `cards/step_note.dart`, `feedback/alert_card.dart`, новые виджеты, `gallery/sections`
- `modules/plan/lib/domain/plan_grouping.dart`, `domain/plan_blocks.dart`, `domain/entities/plan_screen_data.dart`, `presentation/plan_view.dart`, `presentation/bloc/*`, `router/plan_router.dart`, `data/service/`, `di/`
- `modules/navigation/lib/router_impls/plan_router_impl.dart`
- `packages/common_base/lib/localization/app_ru.arb`
- `mockoon/alimentgo_mock.json`

Часть 2 дополнительно затрагивает: `modules/alimony_core/lib/models/plan/plan_block.dart`, `models/enums/deadline_from.dart`, `domain/deadline_resolver.dart`; `modules/reference` (guides); `packages/common_base` (`FileOpenService`, pubspec); `modules/ui_kit/lib/lists|cards/` (`GuideFileRow`), `block_section.dart`; `android/`, `ios/` — если `open_filex` требует настройки.

## Вне scope
- Шаблоны иска, ходатайства о восстановлении срока и судебного контроля — AG-0049 (в моке — «шаблон готовится»).
- Поведение «Сначала подать жалобы», когда жалоб в плане нет (⏳ К-40): пока кнопки нет.
- Сброс кэша банка по незнакомому коду плашки — followups.
- Шаблоны документов (AG-0049); код `TurnValidator`, `PromptBuilder`, харнесс.
- Тексты по ⏳ Q76 (2)–(4) и К-41 — подменим после ответа клиента, раскладка не меняется. Сайты ТУ по регионам — общий rosim.gov.ru.
- «Сначала подать жалобы», когда жалоб в плане нет (⏳ К-40).

## Риски и запасные варианты
- **Max по номеру:** публичной схемы ссылки может не быть. Проверить на устройстве. Не открылось — тост, номер остаётся виден в шите; ссылку держим одной константой.
- **Изменение `StepNote` и `StepCard` ломает golden-снимки S8.** Обновлять только снимки затронутых экранов, осознанно, с пометкой в заметках. Падающие снимки `auth` и `ui_kit` не от задачи — упомянуть один раз и не трогать.
- **Ветка.** `feature/AG-0042-3` (AG-0046 и AG-0042 ч. 3) ещё не влита в `staging`. Ветку `feature/AG-0047` ответвляем от текущего HEAD. Незакоммиченные правки `.workflow/`, `.claude/`, `.gitignore` — пользователя: не коммитить, не стешить.

## Критерии готовности (часть 1)
- Арест: шаг торгов — плашка К-14 и две кнопки сайтов; «Запрос в ТУ» — `HowToRow` → шит с ФИО и ОСП дела. «Скопировать» → «Скопировано» на 2 с и тост; в буфере текст без ёлочек.
- Расчёт: обе ссылки строками с условием; «Математика сложная?» — жёлтая плашка с «Обратиться к юристу».
- «Обратиться к юристу» в шаге и на S8-stop открывает один шит; сбой мессенджера — тост.
- Порядок слотов шага — SPEC §1. Архив — справка работает.
- Старый кэш банка и старый план без новых полей разбираются без ошибок.
- `fvm dart run melos run analyze` чист; `fvm dart run melos run test` зелёный (кроме известных снимков `auth` и `ui_kit`); есть unit-тесты маппера, подстановки и группировки, golden-снимки новых элементов кита.
- Docs: D82, [ФОРМАТ], §7.7 и `openapi.yaml` совпадают с кодом.

## Риски части 2
- **`open_filex`:** пакет нативный, плюс настройка `FileProvider`. Сборка не прошла — открываем через «Поделиться» (шаг 17).
- **Срок от `rawFacts`:** второй источник даты рядом с `Facts`. Держим одну функцию разбора в `plan` с тестами; когда `Facts` начнёт разбирать `blocks`, переносим её в ядро.
- **Ходатайство появляется без нового хода, когда срок проходит.** Это правило показа, как в D77. `missing_fields` у такого документа считает бэкенд заранее.

## Критерии готовности (часть 2)
- Адм. иск при «Только ОСП»: `AlertCard` neutral над шагом 1. Кнопка ведёт к первому основному шагу с жалобой; жалоб в плане нет — кнопки нет; в архиве — без кнопки.
- Шаг 1 «Оплатите госпошлину» — плашка из банка; шаг 2 — «ПОДАТЬ ДО» по `q22_3`. Срок прошёл — пилюля «Срок подачи прошёл» и второй документ с подписью. Бездействие — без срока и без ходатайства.
- PDF: 4 состояния. «Скачано» переживает повторный вход; «Открыть» открывает файл системой; события S10 нет.
- Правка docs по итерации 2 ревью части 1 сделана.
- `analyze` чист; тесты зелёные (кроме известного дрейфа `auth` и `ui_kit`); сборки Android и iOS (debug) с новой зависимостью проходят.
