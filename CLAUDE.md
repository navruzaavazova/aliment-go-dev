# CLAUDE.md — приложение для взыскателей алиментов

Инструкции для разработки в Claude Code. Короткие правила здесь, подробности — в `docs/`. Если что-то здесь противоречит `docs/`, прав `docs/`, а этот файл нужно поправить.

## Что это

Flutter-приложение (iOS/Android) для взыскателей алиментов в РФ. Пользователь заполняет анкету, описывает ситуацию, отвечает на уточняющие вопросы из банка вопросов юриста; модель (YandexGPT 5.1 Pro) по правилам юриста возвращает план шагов и набор `template_id`; приложение рендерит документы .docx из утверждённых шаблонов. Модель выбирает id — она никогда не пишет документы и никогда не видит персональных данных.

**Предпроекта не будет (D41):** работа идёт сразу по основному проекту — фронт против моков (Mockoon), бэкенд после фронта. Упоминания предпроекта ниже и в `docs/` — исторические, их чистит отдельная задача (`docs/followups.md` §7); пока она не сделана, по ним не работаем. Состав основного проекта — `docs/product-spec.md` §5.2–5.3.

Статусы в доках: ✅ решено · ⏳ открыто (`Qn` — `docs/open-questions.md`) · 🔒 зона клиента — содержимое не меняем, только формат. Решения — `Dn` в `docs/decisions.md`.

## Источник истины

1. **`contract/`** — JSON Schema: `facts`, `turn_request`, `turn_result`, `plan`, `catalog_item`, `question`. Фронт, ядро, харнесс и будущий бэкенд собираются от них. Любое изменение → новая `contract_version` в `contract/VERSION`, запись в `docs/decisions.md`, регенерация/правка моделей, зелёный `contract_test`. Схемы переехали из `docs/api/openapi.yaml` в AG-0055 (D88): там на их месте — алиасы `$ref`; `turn_result` — форма ответа модели. Рядом — данные: производственный календарь `contract/calendar/` и эталонные векторы сроков `contract/vectors/`, вне `VERSION`. Устройство — `contract/README.md`.
2. **`docs/api/openapi.yaml`** — HTTP API основного проекта. Бэкенд пишется после фронта, поэтому API проектирует фронт — по задачам. Сейчас в файле **набросок** (эндпоинты `x-status: draft`, AG-0001; эндпоинты `auth` — `proposed`, AG-0003 и AG-0006): каждый эндпоинт обсуждается с аналитиком в задаче своей фичи и переходит в `proposed`, после подтверждения бэкендом — в `confirmed`. `Remote`-реализации, DTO и моки — только по `proposed` и `confirmed`, по `draft` код не пишется; схемы данных — из `contract/` через `$ref` (D36).
3. **`rules/`, `catalog/`, `question_bank/`** — материалы клиента, версионируются (`v1`, `v2`…). Содержание не редактируем: юридическая логика — зона клиента. Мы меняем только формат и добавляем блок [ФОРМАТ] в промпт. Нашли противоречие — не исправляем сами, заводим вопрос в `docs/open-questions.md` с пометкой ⏳ и спрашиваем.
4. **`docs/`** — решения. Код расходится с документом → в той же задаче обновляется либо код, либо документ. Расхождение не оставляем.

## Стек (архитектура перенесена из olamiz, D26)

- **Flutter (Dart 3), Clean Architecture:** слои `data` / `domain` / `presentation`, обращение только вниз: Presentation → Domain → Data
- **State management — `BLoC`.** `Cubit` не применяем (запрет — кодом, `bloc_lint`)
- **DI — [get_it](https://pub.dev/packages/get_it) + ручной `BaseDiModule` со скоупами** (без injectable, без сервис-локатора): DI-модуль на экран/фичу + `CoreDiModule` в `lib/di/`. Вызов контейнера — только в `_screen.dart` и в composition root `lib/app_bootstrap.dart`
- **Навигация — [auto_route](https://pub.dev/packages/auto_route), вся в `modules/navigation`:** граф роутов, врапперы экранов с `@RoutePage()`, реализации роутеров, гварды. Экран знает только свой интерфейс `<feature>_router` — импорт `auto_route` вне модуля навигации запрещён линтером
- **Мультипакетность — melos + pub workspaces:** инфраструктура в `packages/`, всё, что знает домен, — в `modules/`. **`common_base` не содержит фич**
- **Сеть — dio** в `packages/network`: `RestClientService`, маппинг ошибок в `AppFailure`
- **DTO и модели контракта — `json_serializable`:** `toJson`/`fromJson` пишет генератор, не человек. Freezed — ⏳ Q19
- **Статический анализ — analyzer + `flutter_lints`, `dart_code_linter`, `bloc_lint`, один конфиг;** `fvm dart run melos run analyze` перед пушем зелёный
- **Версия Flutter фиксируется через FVM** (`.fvmrc`)
- **Дизайн — кит `modules/ui_kit` на базе Olamiz DS, префикс `Alg*` (D40).** Тема `AlgColors` / `AlgTypography` / `AlgShapes` / `AlgLayout` / `AlgIcons`, `context.alg`; компоненты — под именами спеки дизайнера (`AppButton`, `InfoBanner`, `StatusPill`…). Правила — `docs/design.md`. **Есть в ките — берём готовый виджет**, экран не задаёт цвет и шрифт напрямую: `tool/check_ui_kit.dart` в `analyze`, исключение — `// alg-ignore: причина`. Голый Material (`TextField`, `ElevatedButton`…) тоже запрещён — включено в AG-0006 с первыми экранами по дизайну
- **Локализация — ARB, русский,** единый словарь в `packages/common_base`; строки не хардкодим
- **Тесты:** unit + golden-снимки (только светлая тема, D48), моки — mocktail; golden-кейсы модели — харнесс. Подробности — `docs/testing.md`

Каркас и пакеты ядра (`core_contracts`, `network`, `common_base`, `modules/tokens`, `modules/debug_service`) перенесены из olamiz (AG-0002…AG-0004), кит `modules/ui_kit` — AG-0005, первая фича `modules/auth` (вход, D41) — AG-0006, модуль навигации и подключение входа в граф — AG-0007; ядро `modules/alimony_core`, домен дела `modules/case_data` и данные анкеты `modules/intake` — AG-0009, экраны анкеты S4.1–S4.5 и её роут `/intake` в навигации — AG-0010; экран ситуации S5 `modules/situation`, запуск хода в `case_data` и API хода в `proposed` — AG-0011; гостевой режим до работы с моделью (анкета и S5 без аккаунта, перенос дела при входе, возврат со стены на S5, D51) — AG-0012; экран ожидания S6 `modules/turn`, поллинг и отмена хода в `case_data`, скелет плана в ките (D52) — AG-0013; уточняющие вопросы S7 в `modules/turn`, банк вопросов с кэшем, ход с ответами в `case_data`, `QuestionCard` в ките (D53) — AG-0014; план S8 `modules/plan` в трёх состояниях, справочники `modules/reference` (банк вопросов и каталог), `getCase` и итоги `ready`/`stop` в `case_data`, модели плана, `WorkingDayCalendar` и `DeadlineResolver` в ядре, `phase` и `submission_template_id` в контракте (D54) — AG-0015 (S3 пока заглушка); анкета одним экраном без вложенного стека `/intake`, ОСП вручную, описание дисклеймера от клиента, крестик на стене аккаунта (D55) — AG-0016; скачивание документов с S8 — .docx по одному и «Скачать все» архивом на устройстве, системный «Сохранить», рендер документа в `case_data`, `ActionSheet` в ките (D56) — AG-0017; возврат с S8 в разбор — «Ситуация изменилась», «Это не так» и «Изменить ответ» открывают S5 поверх S8 с прошлым текстом, «Прошлая ситуация» убрана (D58) — AG-0018; шаг 5 анкеты — список подач S4.5, форма подачи S4.5b и временный выбор документа из каталога роутами поверх анкеты, `category` у документа каталога, вид отказа `submissions[].refusal_kind` для 5.35.1 КоАП и 157 УК (D59) — AG-0019; каталог документов подачи S4.5a — группы клиента из `/catalog` (`Catalog.groups`), поиск, отметка из «Изменить», `SearchField` в ките (D60) — AG-0020; документ S9 `modules/documents` — паспорт из каталога, дозаполнение `missing_fields` (объекты `MissingField`), реквизиты взыскателя только в `transient_facts`, сборка, «Скачать» и «Поделиться» одним файлом, «шаблон готовится», роут `/document` поверх S8 и тихая перезагрузка плана после изменений, `ShareFileService` в `common_base` (D61) — AG-0021; отметка подачи с S9 — плашка «Отметить», форма S4.5b из плана со своим DI и записью через `addSubmission`, S9-submitted и ПОДАНО на S8 по подаче не раньше дня плана (`PlanSubmissions` в ядре), `DocRow.submitted` в ките (D62) — AG-0022; «Мои подачи» `modules/submissions` — подачи дела по вкладкам со сроками и состояниями из `Case.submission_tracks` бэкенда, `id` подачи, правка и удаление подачи формой S4.5b (`updateSubmission`, `deleteSubmission`), почта без вручения, выход на S9 «в плане» и «из каталога», строка на S8 и плашка S9-submitted, `SubmissionCard` и `SectionLinkCard` в ките (D63) — AG-0023; S4.4 по уровням клиента — регион из списка субъектов (`RuRegions` в ядре) экраном поверх анкеты, «проверяли на сайте ФССП», период долга, ветка постановления о расчёте (`debt.calc_requested`), обязательная сумма долга, `AppSwitch`, `FollowUpBlock` и сброс у `PickerField` в ките (D64) — AG-0024; шаг анкеты S4.6 «О должнике» пятым и шапка «шаг N из 6» — вопросы группы 1 клиента с раскрытием зависимых, снятие ответа повторным нажатием, возврат старого черновика на S4.6, ветки `debtor_profile`, `liability`, `bailiff_work` в ядре и контракте, ссылки на реестр розыска и базу ФССП (`IntakeLinks`) (D64) — AG-0025; данные для жалобы — реквизиты ответа в S4.5b (почтовый идентификатор, вид документа, номер, суть из списка клиента и «Иное»), поля ГУФССП с плашкой-инструкцией и «Открыть сайт» (`FsspRegionSite` в ядре, `DocumentLinks`) и «новые обстоятельства» `multiline` только в `transient_facts` на S9, `MissingField.notice`/`max_length`/`kind: multiline`, `enforcement.ufssp` в контракте, `OptionSheet` и `SheetFrame` в ките (D65) — AG-0026; вопросы группы 2 на S7 — банк q5_7…q5_13, три вида `QuestionCard` (поля, раскрытие периода годами под «Да», «Ничего из этого»), «Продолжить» активна всегда с ошибками по нажатию, `QuestionYearPeriodField` в ките, `YearPeriod` в ядре, ответы `fields` и `FollowUpAnswer` в `case_data`, поля работодателя в черновике S7 — в `SecureStorage` (D66) — AG-0027; ответы клиента от 14.10 — обязательный регион на S4.4 с мини-инструкцией у ОСП и «Открыть сайт», справка и уведомление — ответы пристава в S4.5b и «Мои подачи» без `reply`, обязательный почтовый идентификатор, ГУФССП вводит взыскатель, период S7 необязателен с «По сегодня» (`YearPeriod.to_year` `null`), `helperText` у `AppTextField` (D67) — AG-0028; мои дела `modules/cases` — S2 корнем при любом числе дел с карточкой «Сейчас» (выбор на клиенте: `NowPicker` по `CaseSummary.next_action`, анкете на устройстве и отметкам «открыто»), шит «Ещё N дел», хаб S3 (сводка, план из `getPlan`, счётчики документов, факты только для чтения), «Новое дело» при черновике, сброс на старт после 24 ч в фоне; `listCases`, `PlanRepository`, `CaseVisitService` и `LocalIntakeDraftService` (реализует `intake`) в `case_data`; `NowCard`, `CaseCard`, `CaseSummaryCard`, `CallToPlan`, `FactRow`, `RootHeader` в ките; заглушки S2 и S3 удалены (D68) — AG-0029; карточка дела S2 во всех состояниях — одна функция приоритета `CaseStateResolver` для пилюли, подписи и счётчиков карточки, «Сейчас», «Ещё N дел» и пилюли S3, порядок списка `CaseOrder` на клиенте, «Сейчас» — первое дело списка среди уровней 1–6, «Закончите анкету» и баннер «план устарел» на S2 убраны; `CaseSummary.digest` (имя должника — первое ПДн в `listCases`) и выход, дата ответа и срок жалобы в `NextAction`; шаг анкеты `LocalIntakeDraft.step` и пометка «перенесено из гостя» в `CaseVisitService`; счётчики и пометка у `CaseCard`, иконка у `NowCard` в ките (D69) — AG-0030; управление делом и служебные состояния — шит «Действия с делом» (`more_horiz` на S3, долгое нажатие на S2): своё название `custom_title`, завершение и «Вернуть в работу», удаление с тостом «Отменить» через `CaseRemovalQueue` и `CaseLocalData`, «Завершённые» на S2, только чтение на S3, S8, «Мои подачи», S9, `409 case_archived` на формах; кэш списка дел в `SecureStorage` для S2 без сети и 5xx, S3 без сети с шапкой из кэша; 401 — вход с почтой, сверка аккаунта до слушателей входа и возврат на прежний экран (`SessionAccountService` в `tokens`); `X-Contract-Version` и блок обязательного обновления по `426` (`modules/app_update`); `ActionMenuSheet`, `ConfirmDialog`-вопрос, `CollapsibleSectionHeader`, `Toast.onDismissed` в ките (D70) — AG-0031; профиль S11 `modules/profile` — аватар на S2, S11 и S11-guest без гварда, почта и «Аккаунт с …» из `GET /me`, выход с `logout-draft` и `POST /auth/logout` без ожидания, удаление в два шага с паролем (`POST /me/delete`, шаг 2 `/profile/delete` с гвардом), одна служба забвения `AccountSignOut` над корневым списком `LocalDataReset` (плюс свёрнутость «Завершённых» и черновик регистрации), встроенная политика `/policy` в `auth` с S0, S1.2 и S11 вместо внешней ссылки, `AuthExit.profile`, версия через `AppInfoService` (`package_info_plus`), `OnReturn` в `common_base`; `AccountCard`, `SettingsGroup`, ссылка в `ChecklistRow`, `ScreenHeader` без подзаголовка и с крестиком, `destructive lg54` в `StickyActionBar` в ките (D71) — AG-0032; история S10 `modules/history` — журнал дела по дням (создание, разборы с сутью `gist` и уточнениями, версии плана, подачи, ответы пристава), догрузка по курсору; S8 в архиве — прежняя версия плана только для чтения (`PlanTarget.version`, документы без статусов и скачивания, «К текущему плану»); «Вся история» на S3; исходный текст ситуации не храним — `Facts.situation.text` убран, S5 из S8 и S3 без прошлого текста (пересмотр D58), «Повторить» со стёртым текстом — к делу; `gist`, `failure.code: timeout`, `TurnDigest`, `CaseEvent` и эндпоинты истории в контракте (лента всех дел — только API и моки); `CaseHistoryRepository` и `getPlanVersion` в `case_data`; `HistoryEventRow`, `HistoryEventGroup`, `ClarificationList` в ките (D72) — AG-0033; правки клиента от 02.11 — статус производства первым шагом анкеты и ветки по нему (`IntakeRoute`: «Не возбуждено» с «Подачей листа» и «Окончено» с вопросами окончания — без S4.6 и подач, «шаг N из M»), смена статуса через `ConfirmDialog` со стиранием скрытого, поля веток в `enforcement` и срок `Deadline.from: writ_received` (`WritInitiationDeadline` в ядре), S8 шагами «Шаг 1…N» без групп с плашкой условия и «Пришёл ответ», плашка «план устарел» и подсказка о способе подачи на S8, «Мои подачи» внизу, чипсы S5 по статусу (`SituationHintSet`), `condition` и `action` у `StepCard` в ките (D73) — AG-0034; спецблоки, контракт и материалы — справочник `QuestionBank.blocks`, `show_if`, раскрытия `date` / `text` / `month_period` (`MonthPeriod` в ядре), ход `{block_id, answers}`, `NeedInfoResult.block_id`, `Plan.blocks`, поля шага блока (`block_id`, `warnings`, `checklist_id`, `links` — `StepLink`, `go_to_block`, `alternatives`), `no_action`, ветка `facts.blocks`; `question_bank/v2.json` (его отдаёт Mockoon), `rules/v1/special_blocks.md`, моки хода блока, Docker мока из корня (D74) — AG-0036; вход в блок — «Что ещё можно сделать» на S8 (`BlockList`, `BlockRow` в ките), S7 блока поверх S8 (`BlockQuestionsTarget`, отвеченное в `facts` пропускаем по `Case.rawFacts`, `show_if`, «Пройти заново», всё отвечено — сразу ход), метка блока и «Перейти к блоку» в `StepCard`, раскрытия `QuestionDateField`, `QuestionTextField`, `QuestionMonthPeriodField`, `BlockTurnInput` и формы ответа D74 в `case_data`, `QuestionBank.blocks` и `show_if` в `reference` — AG-0037; шаг спецблока изнутри на S8 — «ПОДАТЬ ДО» у срока взыскателя (вид по `kind` шага), плашки юриста и госпошлины по `warnings[].code`, чек-лист клиента по `checklist_id`, «Открыть сайт» по `links` (`PlanLinks`), выбор «или»; «Действий не требуется» для `no_action` без шагов (`PlanNoAction`); `SubmitBadge`, `StepNote`, `StepChecklist`, `SiteButton`, `StepAlternatives`, `CalmState` в ките — AG-0038; развилка после ответа — ответ пристава по шагу блока, появившийся или изменённый за возврат на S8 («Пришёл ответ», «Мои подачи», S9; `PlanScreenData.blockAnswers`), запускает ход блока `{block_id, answers: []}` через S7 блока (`BlockQuestionsTarget.replyKey` — отпечаток ответа в ключе идемпотентности), моки Э1 («Не возбуждено», три ветки), «Окончено» (долг погашен, утеря листа) и П8 «Ареста и реализации» (D74) — AG-0039; спецблоки по ответам клиента 16.11 и 18.11 — `rules/v2/special_blocks.md` слоями (текст «коррекции» дословно, ответы парами с нашими вопросами, старшинство 18.11 → 16.11 → текст), `question_bank/v3.json` (его отдаёт Mockoon), вопросы `ask_when: on_reply` не задаются на входе в блок (`Question.onReply`), q16_1 — в `liability.administrative.status`, «Не знаю» у вопросов блока — только вариантом, сроки в днях — рабочие, «10 суток» 5.35.1 КоАП — календарные, подписи вида отказа по К-29 (тексты по К-26 — ⏳ Q77) (D75) — AG-0043; S8 разделами спецблоков — шаги с `block_id` из банка группируются на клиенте в `BlockSection` под «Что ещё можно сделать» со своей нумерацией, подписью шапки и раскрытием по умолчанию, выбор раскрытия в `PlanBloc`, «Раздел ниже» и «Перейти к блоку» раскрывают раздел и прокручивают к нему, метка блока у `StepCard` убрана; подсказка о подаче над первым шагом своего адресата в каждой группе — ОСП и суд (К-3) по `CatalogItem.addressee` в `reference`; иконки блоков `PlanBlockIcons` (D77) — AG-0044; «Сейчас» на S2 одним действием — строка дела «{дело} · {должник}» над заголовком (`NowCard.caseLabel`), заголовки уровней 1–3 действием с глаголом (тексты — ⏳ Q80), срок в заголовке только у срока жалобы, пояснение необязательное (`NowCard.text`), без долгого нажатия (D78) — AG-0045; S10 хронологией — ходов разбора в ленте нет (фильтр и склейка подач дня по каналам на клиенте в `HistoryTimeline`, `HistorySubmission.channels`), «План составлен» / «План обновлён» без пилюли «Текущая», ответы пристава «Получен …» по виду, банк вопросов S10 не грузит; S8 в архиве «Прежний план» без номера версии (`currentVersion` убран); (D79); «Подготовлен документ «…»» — приложение после «Скачать» / «Поделиться» на S9 и `download` / «Скачать все» на S8 сообщает `markDocumentsPrepared` через `PreparedDocumentsReporter` в `case_data` (fire-and-forget, `local_date` устройства, склейка повторов на бэкенде), строка `document_prepared` в S10: один документ → S9 «в плане» или «из каталога» (поиск шага `PlanDocumentLookup` в ядре, общий с «Мои подачи»), набор → текущий S8 (D80) — AG-0046; шаг блока, часть 1 — тексты клиента по id: инструкции `QuestionBank.blocks[].instructions` по `PlanStep.howto_id` (без шагов — `InfoBanner` в шаге, с шагами — `HowToRow` и шит `HowToSheet` с цитатой `CopyQuote`, ФИО и ОСП дела — `PlanQuote`), плашки `notes` по `warnings[].code` («Математика сложная?»), банк `question_bank/v4.json` (его отдаёт Mockoon), ссылки с условием `SiteRow`, `StepLink.fssp_wanted_search`, порядок слотов `StepCard` (плашки ниже чек-листа), «Обратиться к юристу» — `LawyerButton` и S8-stop → шит Telegram / Max клиента (`PlanLawyerContacts`, `findLawyer` убран), `AlertCard` neutral в ките (D82) — AG-0047; «Административный иск» на S8 — предупреждение блока `Plan.blocks[].warnings` (`pretrial_not_passed`, `AlertCard` neutral) с «Сначала подать жалобы» к первому основному шагу с жалобой, срок иска `Deadline.from: last_reply` (дата q22_3 из `Case.rawFacts` — `PlanLastReply`, `lastReplyAt` в `DeadlineResolver`), `overdue_documents` — ходатайство с пилюлей «Срок подачи прошёл» только при прошедшем сроке, PDF клиента `admin_claim_guide` — `GuideFileRow` в ките, `GET /guides/{guide_id}` (`proposed`) и `GuideRepository` в `reference` (файл в каталоге поддержки), «Открыть» — `FileOpenService` на `open_filex` в `common_base`, `AppFileSize`, подпись `DocRow` у любого статуса (D83) — AG-0047, часть 2; анкета по ответам клиента 16.11 — «Не возбуждено» по ответу о листе раскрытием на шаге 1 (`IntakeRoute.of(status, writSent:)`: «Да» — 2 шага, «Нет» — 4, без детей, долга, S4.6 и подач; шапка «шаг 1 из M» по выбранному — `IntakeStepChrome.route`), «Сменить ответ?», «Подача листа» «Да» — способ и дата, «Нет» — «Найдите ОСП», ОСП с начальником и `debtor_profile.known_info` (`x-pii`, до 500, не в модель); 6.2 S4.6 без «частично» и «не назначали» (`WorksServed`); анкета готового дела `IntakeTarget.editCase` — свой скоуп DI, черновик в памяти (`InMemoryIntakeDraftRepository`), `NoopIntakeSyncService`, заполнение из `getCase` (`CaseFactsDraftMapper`), один `patchCaseFacts` в конце — разница с делом без детей, S4.6 и подач, скрытое статусом и ответом о листе не уходит, смена статуса стирает только поля окончания (`FactsPatchMapper.caseEdit`), на шаге 1 — только целевой статус (`IntakeTarget.statuses`), смена ответа о листе не стирает стороны и ИД и возвращает «Подачу листа» к делу, S5 по делу; «Изменить статус на «Не возбуждено»» на S8 по `PlanStep.switch_status` (`StepCard.actionIcon`, `AlgIcons.swapHoriz`), моки `closed_lost` и `closed_unknown` (D84, пересмотр D73) — AG-0048; S8 без списка блоков в ленте — «Добавить другой спецблок» после разделов (без разделов и на П9 — «Добавить спецблок») открывает шит «Что ещё можно сделать» командой `PlanShowBlocksCommand` из `PlanBloc` (не начатые → закрытые, блоков «в плане» нет — они разделами), «Раздел ниже» убран, «Перейти к блоку» — как было; «Факты дела» на S3 сворачиваются (`CollapsibleSectionHeader`; при плане свёрнуты, без плана раскрыты, выбор — `CaseHubState.factsExpanded`, пока S3 в стеке); `BlockSheet` в ките вместо `BlockList`, `BlockRowState.inPlan` удалён (D85, пересмотр D77) — AG-0051; срок ответа по линии ФССП — 13 рабочих дней вместо 16 по замечанию клиента 24.11 (подсказка о подаче, мок, слой «Замечания 24.11» в `rules/v2/special_blocks.md`), шаг ожидания после жалобы каждого уровня в моках «Розыска», «Контроля» и «Расчёта», вопросы клиенту Q85–Q95 (D86) — AG-0053; бэкенд — Python в отдельном репозитории, спецификация сервера `docs/backend/`, `/meta` в `proposed` (D87); `contract/` — шесть схем JSON Schema с алиасами в `openapi.yaml`, производственный календарь 2026–2027 и эталонные векторы сроков данными рядом, проверка `tool/contract_test` (D88) — AG-0055; остальные фичи и бэкенд — впереди. Здесь и в `docs/` описано **целевое состояние**.

## Структура репозитория

```
alimentgo/
├── CLAUDE.md
├── README.md                # индекс документации
├── docs/                    # продукт, система, инженерные правила — ЧИТАТЬ ПЕРЕД ЗАДАЧЕЙ
│   ├── api/openapi.yaml     # HTTP API: набросок; эндпоинты — по задачам (draft → proposed → confirmed)
│   ├── backend/             # спецификация сервера (код — в репозитории бэкенда, D87): бриф, поведение по ресурсам, подтверждение API
│   ├── design.md            # дизайн-система: токены, статусы, каркас, правила компонентов; design/ — токены дизайнера
│   └── client/              # материалы клиента как есть (ТЗ, бриф, ответы). Только чтение
├── lib/                     # приложение: main.dart, app_bootstrap.dart (composition root), config/, di/,
│                            #   debug/ (пункты приложения в дебаг-меню: «Галерея кита»)
├── packages/                # инфраструктура, не знает про домен
│   ├── core_contracts/      # чистый Dart: Result, AppFailure, UseCase, extensions, Logger
│   ├── network/             # чистый Dart: dio, RestClientService, маппинг ошибок
│   └── common_base/         # Flutter: DI, base bloc, storage, сервисы, локализация (ARB)
├── modules/                 # всё, что знает домен
│   ├── alimony_core/        # чистый Dart, без Flutter, ядро клиента (D87): модели контракта, DeadlineResolver,
│   │                        #   WorkingDayCalendar, FsspRegionSite (сайт ГУФССП по региону, D65), FsspSites (общие сайты ФССП анкеты и плана, AG-0038), PlanDocumentLookup (шаг документа в плане, D80), PlanShownDocuments (документы плана для счётчиков S8 и S3, D83)
│   ├── case_data/           # домен дела: CaseRepository (с listCases, D68), TurnRepository (запуск по TurnInput, поллинг, отмена хода, разбор result), PlanRepository (getPlan, D68; getPlanVersion, D72), CaseHistoryRepository (журнал S10, D72; `markDocumentsPrepared`, D80), PreparedDocumentsReporter (событие «Подготовлен документ» без ожидания ответа, D80), FactsPatch, DocumentRepository (рендер документа, D56), эндпоинты cases, turns, plan, documents и history (D46);
│   │                        #   устройство: CaseVisitService (отметки «открыто», пометки «перенесено из гостя», D69), LocalIntakeDraftService (черновик анкеты, реализует intake) (D68)
│   ├── reference/           # справочники с бэкенда: банк вопросов и каталог документов, кэш по version (D54); справочные PDF клиента на устройстве (D83)
│   ├── ui_kit/              # кит alimentgo (D40): тема Alg*, базовые компоненты SPEC §4, общие блоки,
│   │                        #   тоны статусов, галерея (gallery.dart); доменные паттерны — в задачах фич
│   ├── navigation/          # граф роутов, врапперы экранов, роутеры, гварды; наблюдатель отметок «открыто» и сброс после 24 ч в фоне (D68)
│   ├── debug_service/       # дебаг dev-сборок: Talker, Alice, смена сервера, прокси, моки (D39)
│   ├── app_update/          # обязательное обновление: блок поверх всего по `426`, вердикт между запусками (D70)
│   ├── cases/               # S2 мои дела: CaseStateResolver (одна функция приоритета), CaseOrder, «Сейчас» (NowPicker) и шит «Ещё N дел»; S3 хаб дела (D68, D69)
│   ├── intake/              # S4.1–S4.6 анкета одним экраном (D55), шаг статуса первым и шаги по ветке — `IntakeRoute` (D73; «Не возбуждено» по ответу о листе — D84), S4.6 «О должнике» перед подачами (D64): оболочка и тела шагов, черновик в SecureStorage, merge-patch фактов (D45);
│   │                        #   анкета готового дела со сменой статуса с S8 — `IntakeTarget.editCase`, черновик в памяти, один патч в конце (D84);
│   │                        #   выбор региона S4.4 — роут поверх анкеты (D64);
│   │                        #   подачи S4.5: форма S4.5b и каталог документов S4.5a — роуты поверх анкеты (D59, D60);
│   │                        #   форма S4.5b из плана — поверх S9, со своим DI (D62)
│   ├── situation/           # S5: текст и чипсы, черновик в SecureStorage, запуск хода, стена аккаунта; S5 без дела (D51)
│   ├── turn/                # S6 ожидание: поллинг хода, скелет плана, «дольше обычного», отмена; S7 вопросы, черновик ответов (D53)
│   ├── plan/                # S8: план, план без документов, stop; шаги подряд «Шаг 1…N», ветки с «Пришёл ответ», плашка «план устарел» (D73), сроки, строки документов (D54); S8 в архиве — прежняя версия по `PlanTarget.version` (D72)
│   ├── documents/           # S9: паспорт документа, дозаполнение полей шаблона, сборка, «Скачать» и «Поделиться», «шаблон готовится» (D61); отметка подачи (D62);
│   │                        #   плашки ГУФССП («Открыть сайт», `DocumentLinks`) и «только в этот документ» по `MissingField.notice`, многострочные поля (D65)
│   ├── submissions/         # «Мои подачи»: вкладки, карточки по трекам бэкенда, выход на S9, правка и удаление подачи через форму `intake` (D63)
│   ├── history/             # S10 «Вся история»: журнал дела по дням без ходов разбора, подачи дня одной строкой, подготовленные документы → S9 / S8, догрузка по курсору (D72, D79, D80); лента всех дел — позже
│   ├── auth/                # S0 дисклеймер, S1 вход, регистрация, восстановление пароля (D41); встроенная политика конфиденциальности (D71)
│   └── profile/             # S11 профиль и S11-guest, выход, удаление аккаунта в два шага, AccountSignOut (D71)
├── contract/                # JSON Schema + VERSION; calendar/ — производственный календарь, vectors/ — эталонные векторы сроков (D88)
├── rules/  catalog/  question_bank/    # материалы клиента по версиям
├── mockoon/                 # окружение Mockoon: моки эндпоинтов proposed/confirmed (D41), Dockerfile для Render (D57), docs/install.md
├── tool/                    # скрипты разработчика (проверка кита — вместе с китом); contract_test/ — проверка contract/ и openapi.yaml (D88)
├── test/                    # тесты приложения; тесты пакетов — в packages/*/test и modules/*/test
├── android/ ios/
└── pubspec.yaml             # корневой пакет + pub workspace + конфиг melos
```

Зависимости строго вниз: фичи → доменные модули (`case_data` → `alimony_core`, `reference`) → `common_base` и `network` → `core_contracts` (`common_base` от `network` не зависит); исключение — `modules/navigation`, он зависит от фичевых модулей. Фича от фичи не зависит: общее состояние живёт в доменном модуле (D46). Критерий `packages/` vs `modules/` — знание о домене, а не размер. `alimony_core` — чистый Dart, ядро клиента: модели контракта и расчёты для экранов. Бэкенд — Python в отдельном репозитории (D87): `Pseudonymizer`, `TurnValidator`, `PromptBuilder`, `DocxRenderer` и харнесс живут там; контракт ведёт этот репозиторий, модели бэкенда генерируются из схемы; поведение сервера — `docs/backend/`.

Ассеты — в модуле, который их использует: шрифты — в `ui_kit`; фикстуры ответов модели для `Mock*`, шаблоны .docx (только предпроект; в основном проекте — на бэкенде), копия банка вопросов. Производственный календарь РФ — не ассет: данные `contract/calendar/`, в `alimony_core` — их копия-константа (D54, D88). Инфраструктурные модули olamiz переносятся по мере надобности; токены и дебаг-инструменты (`modules/debug_service`, D39) уже перенесены.

## Архитектура — минимум, который нужно держать в голове

- Приложение ходит только к `CaseRepository` / `TurnService` / `DocumentRenderer` — интерфейсам в `domain`. Реализации подменяются режимом запуска: `Mock` (фикстуры), `InProcess` (предпроект, прямой вызов модели), `Remote` (основной проект, бэкенд).
- Один ход = один вызов модели. Состояние дела — `facts` (JSON по схеме), а не транскрипт. Ответы на вопросы мержатся в `facts` по `field` из банка.
- В модель уходит только `Pseudonymizer.compact(facts)`. Обратного пути нет.
- `TurnResult` — sealed: `NeedInfo(questionIds)` | `Ready(plan)` | `Stop(reasonCode, message)`. Всё, что вернула модель, проходит `TurnValidator` до того, как станет `TurnResult`.
- Документы рендерятся из `facts` + шаблон детерминированно. Пустое обязательное поле → статус `missingFields`, не файл с дыркой.
- Рабочие дни считает `WorkingDayCalendar`, модель получает готовое число.

Подробно: система и контракт — `docs/architecture.md` (§7 — данные и контракт), устройство Flutter-кода — `docs/code_rules/architecture.md`.

## Конвенции

**Модули и слои.** Фича — модуль в `modules/<feature>`: `data` / `domain` / `presentation` / `di` + интерфейс роутера. Юзкейсы — в `domain` (`UseCase<T, P>`), отдельного слоя `application` нет. Не создавать слой ради слоя: фича без своих данных обходится без `data`. Правила — `docs/code_rules/architecture.md`, DI — `docs/code_rules/di.md`, навигация — `docs/code_rules/navigation.md`.

**Модели.** Immutable. Enum-поля контракта — Dart enum с `@JsonValue`. Неизвестное значение enum из JSON → `unknown`, не падение. Даты в данных — ISO 8601; русское форматирование — только в слое рендера и виджетах.

**Ошибки.** Иерархия `AppFailure` и `Result` из `packages/core_contracts`; исключения не пересекают границу слоя. Сетевые ошибки, таймаут, `failed` от валидатора — разные типы, разные экраны.

**Строки.** Все тексты интерфейса — в ARB (`packages/common_base`), русский. В виджетах строк нет. Тексты экранов и состояний — из `docs/design-documentation.md` и макетов, не сочинять новые: нет текста — вопрос.

**Идентификаторы.** `template_id` — латиница, `snake_case`, префикс типа (`req_`, `pet_`, `complaint_`, `claim_`, `notice_`). `question_id` — `q<блок>_<номер>` по нумерации клиента. Пути в `facts` — точечная нотация (`debtor_profile.employment`).

**Тесты.** Unit — на всё ядро (`Pseudonymizer`, каждый пункт `TurnValidator`, `WorkingDayCalendar`, `DocxRenderer`); widget-тесты — на каждое состояние ключевых компонентов и экранов; `contract_test` (`tool/contract_test`) — схемы, ссылки и данные `contract/`; эталонные векторы сроков и синхронизация календаря — в `alimony_core`. Golden-кейсы против живой модели — только через `harness`, не в `flutter test`. Подробно — `docs/testing.md`.

**Git.** `docs/git.md`: ветка `feature|bugfix|tech/AG-XXXX`, коммит `[AG-XXXX] <что сделано>`, squash при мерже, базовая ветка `staging` (D28, уточнено в AG-0007). Изменение контракта — отдельный коммит `[AG-XXXX] contract: vX.Y …` (D28).

**Definition of done задачи.** `fvm dart run melos run analyze` чист; тесты зелёные; новое состояние экрана имеет тест; если изменилось решение — обновлены `docs/decisions.md` и профильный документ; если тронут контракт — версия и `contract_test`.

## Запреты

Нарушение любого из них — стоп и вопрос, не «сделаю пока так».

1. **Ключ модели** не попадает в код, git, assets, release-сборку. Только `--dart-define` в режиме `preproject`; `.env*` в `.gitignore`; в режиме `prod` вызов модели из приложения физически отсутствует. Тест: release-сборка с `APP_MODE=preproject` падает на старте.
2. **Персональные данные не уходят в модель.** Единственный путь к модели — `Pseudonymizer.compact()`. Новое поле в `facts` без пометки `x-pii` в схеме не мержится. Паспорт, СНИЛС, ИНН, банковские реквизиты не уходят во внешние приёмники логов (крашлитика, аналитика, серверные логи) и не пишутся в логи prod-сборки. Исключение — дебаг-инструменты на устройстве за гейтом `DebugAvailability` (debug и release `dev`): Talker и Alice показывают всё без маскирования, пока проект в разработке (D39).
3. **Модель не пишет документы.** Никакого свободного текста модели в .docx. Свободный текст — только `summary`, `steps[].body`, `assumptions[]`, `warnings[].text` и суть хода `gist` (≤ 80, без имён; не прошла проверку на ПДн — `null`, D72); у спецблоков — ещё варианты «или» `steps[].alternatives[].title` / `body` и `steps[].warnings[].text` (D74). Причины закрытия блока, чек-листы и адреса сайтов — id, тексты из банка и приложения.
4. **Валидатор не обходится.** `template_id` вне каталога, `question_id` вне банка или по заполненному полю, лишние вопросы, лишние раунды — отбрасываются. Никаких «доверенных» путей мимо `TurnValidator`.
5. **Материалы клиента не редактируются** по содержанию (`rules/`, `catalog/`, `question_bank/`, `docs/client/`). Противоречие → ⏳ в `docs/open-questions.md`.
6. **Контракт не меняется без версии** и записи в `docs/decisions.md`.
7. **Рендер .docx — свой**, по конвенции `{{плейсхолдер}}` + комментарии Word. Не подключать `docx_template` и подобные пакеты на content controls.
8. **Логи ходов** (журнал ходов, провенанс, внешние приёмники) в любом режиме — `compact_facts`, id и метрики; не сырые `facts`. Дебаг-ленту и HTTP-инспектор на устройстве запрет не касается (D39).
9. **Юридическую логику не додумываем.** Не хватает правила для ситуации → модель возвращает `assumptions`, а мы задаём вопрос клиенту. Не изобретаем документы, условия, сроки.
10. **Тексты интерфейса** не рекомендуют Госуслуги как канал подачи и не обещают результата («документ поможет взыскать») — правила клиента §4.5–4.6.

## Режимы запуска

> **До решения ⏳ Q18 работает `FLAVOR=dev|prod`** (как в olamiz): `fvm flutter run --dart-define=FLAVOR=dev`; адрес сервера — пресет флейвора (`lib/config/server_presets.dart`) или выбор в дебаг-меню, `API_BASE_URL` до бэкенда не нужен. `APP_MODE` и тест «release с `preproject` падает на старте» ещё не реализованы — ⏳ Q18. Ниже — целевое состояние.

```bash
# UI против фикстур — режим по умолчанию для разработки экранов
fvm flutter run --dart-define=APP_MODE=mock

# Предпроект: прямой вызов модели, только debug
fvm flutter run --dart-define=APP_MODE=preproject \
  --dart-define=YC_FOLDER_ID=... --dart-define=YC_API_KEY=...

# Основной проект: бэкенд
fvm flutter run --dart-define=APP_MODE=prod --dart-define=API_BASE_URL=https://...

# Харнесс: golden-кейсы против модели
fvm dart run harness:run --rules rules/v1.md --catalog catalog/v1.json \
  --cases harness/cases --repeat 5 --out harness/out/$(date +%F)

# Анализ и тесты
fvm dart run melos run analyze     # весь workspace, падает на любом info/warning
fvm dart run melos run test        # весь workspace: чистый Dart, Flutter-пакеты, приложение
```

Одно ядро — `fvm dart test` в `modules/alimony_core`. Режим читается один раз при старте, в composition root (`lib/app_bootstrap.dart`); `preproject` в release-сборке бросает исключение на старте. Как `APP_MODE` сводится с механизмом флейворов olamiz — ⏳ Q18.

## Работа с моделью

- Yandex AI Studio, OpenAI-совместимый эндпоинт, `response_format` с JSON-схемой `turn_result` из `contract/`. Точный `base_url` и `modelUri` — из документации Yandex, фиксируются в `harness/config.yaml`, не в коде приложения.
- Температура 0.1–0.2. Один повтор при провале валидации с фидбеком; затем `failed`.
- Промпт собирает `PromptBuilder` из `rules/vN.md` + `catalog/vN.json` + сокращённого банка + [ФОРМАТ]. Ручного текста промпта в коде нет.
- Каждый ход пишет провенанс: `rules_version`, `catalog_version`, `contract_version`, модель, токены, латентность.
- Ответы модели на golden-кейсах из харнесса сохраняются в `harness/out/` и копируются в фикстуры модуля — заглушка кормится живой моделью.

## Предпроект — порядок работ

0. Каркас из olamiz: FVM, melos + pub workspaces, `packages/` ядра, статический анализ — задачи AG-0002+.
1. `contract/` — схемы из `docs/architecture.md` §7; набросок в `docs/api/openapi.yaml` — отправная точка, схемы согласуются в этой задаче, после неё в `openapi.yaml` на их месте — `$ref` (D36); `contract_test` на фикстурах кейсов.
2. `alimony_core`: модели → `Pseudonymizer` + тесты → `TurnValidator` + тесты → `WorkingDayCalendar` → `PromptBuilder`.
3. `harness`: прогон кейса 1 на живой модели (нужен ключ клиента ⏳ Q1); метрики стабильности и раундов.
4. Приложение: P1 анкета+ситуация → P2 ожидание → P3 вопросы → P4 план → P5 документ; сначала в `mock`, затем `preproject`.
5. `DocxRenderer` на 10 шаблонах клиента (⏳ Q6) + сверка с образцом.
6. Прогон 4 кейсов, отчёт клиенту, фикстуры для основного проекта.

Экраны предпроекта — стандартные Material-виджеты под темой кита `AlgTheme`, без макетов; экраны по дизайну — основной проект (D23, D40).

## Открытые решения, влияющие на код

Полный список — `docs/open-questions.md`. Здесь те, что блокируют код:

| # | Вопрос | Пока делаем |
|---|---|---|
| Q9 | Хранение реквизитов взыскателя | в предпроекте — только в памяти на время рендера |
| Q2 | ТДС для ИП с растущим долгом | правило в валидаторе закомментировано до ответа клиента |
| Q18 | `APP_MODE` и флейворы olamiz | решается при переносе каркаса; до этого — `APP_MODE` |
| Q19 | Freezed для моделей контракта | до решения — `json_serializable`, как в olamiz |
| Q22 | ПДн в свободном тексте (ситуация, ответы `text`) | решить до кода `Pseudonymizer` (шаг 2 предпроекта) |
| Q23 | Словарь статусов документа и дела | кит держит только тоны `AlgStatusTone`; enum и маппинг — в фиче после ответа |
| Q28 | Виды исполнительного документа: лист, решение, приказ, соглашение | enum `writ.type` оставлен как в контракте, подписи маппит экран: лист → `court_decision`, приказ → `court_order` (`WritForm`, AG-0010) |
| Q29 | `mixed_variant` против «чипы + сумма» в дизайне S4.3 | анкета поле не заполняет, оно остаётся `null` — модель спросит на S7 |
| Q41 | Правило даты срока: день 0, перенос суток, от чего `refusal` | день вручения — день 0, сутки без переноса, `refusal` — от `response_at` (`DeadlineResolver`, D54) |
| Q42 | Прошедший срок на S8 | как непосчитанный: без бейджа, срок относительный (`PlanGrouping`) |
| Q13 | Справочник ОСП | ручной ввод названия и адреса отдела на S4.4 (D55) |

## Документация (читать перед задачей — относящееся к ней)

**Продукт и система:**
- [docs/product-spec.md](docs/product-spec.md) — продукт, границы, зоны ответственности, этапы, критерии приёмки предпроекта, глоссарий
- [docs/architecture.md](docs/architecture.md) — система: принципы, цикл хода, модель, рабочие дни, данные и контракт (§7), правила клиента для модели
- [docs/documents-spec.md](docs/documents-spec.md) — каталог документов, конвенция шаблонов .docx, шаблоны предпроекта, плейсхолдеры → `facts`
- [docs/design-documentation.md](docs/design-documentation.md) — карта экранов и состояний
- [docs/design.md](docs/design.md) — дизайн-система: токены `Alg*`, статусы, каркас экрана, правила компонентов, чек-лист экрана
- [docs/api/openapi.yaml](docs/api/openapi.yaml) — набросок HTTP API основного проекта (AG-0001): каждый эндпоинт обсуждается в задаче своей фичи с аналитиком (`draft` → `proposed` → `confirmed`); `Remote` и моки — только по `proposed` и `confirmed`
- [docs/decisions.md](docs/decisions.md) — реестр решений (D1–D88) с обоснованиями; не пересматривать молча
- [docs/open-questions.md](docs/open-questions.md) — открытые вопросы (Q1–Q97) и риски
- [docs/followups.md](docs/followups.md) — отложенные задачи
- [docs/client/](docs/client/) — материалы клиента как есть, только чтение

**Инженерные правила:**
- [docs/code_rulebook.md](docs/code_rulebook.md) — работа с кодом: архитектура, DI, навигация, кодстайл, статический анализ, тесты
- [docs/testing.md](docs/testing.md) — тесты: golden-снимки и golden-кейсы, харнесс, метрики модели
- [docs/git.md](docs/git.md) — ветки, коммиты, код-ревью
- [docs/install.md](docs/install.md) — установка и запуск

Задача по экранам — `design-documentation.md` + `design.md` + `code_rulebook.md`; живой кит — дебаг-меню → «Галерея кита». Задача по данным, API, модели — `architecture.md` + `api/openapi.yaml` + `testing.md`. Задача по документам — `documents-spec.md`. Задача по продукту и объёму — `product-spec.md` + `decisions.md`.

## Когда сомневаешься

- Про экран или состояние — `docs/design-documentation.md`.
- Про данные, контракт, валидацию — `docs/architecture.md` §7; эндпоинты и ответы API — `docs/api/openapi.yaml` (`draft` — набросок, не решение: обсуждается с аналитиком в задаче).
- Про юридическую логику — не решаем; ⏳ в `docs/open-questions.md` и вопрос клиенту.
- Про объём — предпроект закрыт списком в `docs/product-spec.md` §5.1; всё сверх — §5.2, основной проект, не делаем сейчас.
