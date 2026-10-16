# План реализации — AG-0028

## Подход
Ответы клиента от 14.10 (раздел 3) ложатся точечными правками в готовые модули — нового модуля,
эндпоинта, экрана нет. Контракт правится на месте по D44 (`contract/` ещё нет) отдельным коммитом
`[AG-0028] contract: …`, решения — новой записью **D67** с пересмотром D64 (регион) и D65 (справка
и уведомление, ГУФССП, идентификатор).

Опора на то, что уже собрано в одном месте:
- видимость и проверка полей S4.5b — `SubmissionForm` (`shows*`, `answers`, `validate`, `toSubmission`);
  все три входа формы (анкета, S9, «Мои подачи») идут через него — правка одна;
- возврат на шаг анкеты — `IntakeDraft.resumeStep` (по образцу суммы долга, AG-0024);
- сайт ГУФССП — `FsspRegionSite.url` в ядре, плашка `InfoBanner` с кнопкой — как на S9 (`DocumentLinks`).

Договорённости обсуждения:
1. **Трек справки и уведомления — как у отписки:** `state: closed`, `deadline_kind: none`,
   `exit_template_id: complaint_osp_head`. «16 рабочих дней» — срок ответа на саму жалобу
   (10 + 3 + 3, `docs/architecture.md`, раздел о рабочих днях), он уже в каталоге; своего срока у справки нет.
2. **Подписи справки и уведомления в карточках** (пилюля S4.5, статус и строка-выход «Моих подач»,
   ответ в подзаголовке) — черновики ⏳ Q55, добавлены в п. 4 `docs/questions-client.md`
   и `docs/вопросы_клиенту_16.10.2026.docx`.
3. **Период S7 — вариант (a):** `YearPeriod.to_year: integer | null`, `null` — «по сегодня»
   (как `Period.to` долга); один год — `to_year` = `from_year`. Переключатель «По сегодня»
   в `QuestionYearPeriodField`. Отвергнуто: «по сегодня» = текущий год — смысл теряется со сменой года.
4. **План устаревает** (`plan_status: stale`) и при смене ответа на `certificate` / `notice` —
   им нужен документ-выход, как отписке.
5. **`SubmissionTrack.state: reply` удаляется** вместе с `response: reply` — источника у него нет;
   незнакомое значение у клиента и так `unknown`.

## Шаги

### 1. Контракт (отдельный коммит `[AG-0028] contract: …`)
`docs/api/openapi.yaml`, эндпоинты не меняются, затронутое — `x-status: proposed` (ждёт бэкенда):
- `submissions[].response`: `[none, refusal, formal_reply, certificate, notice, fulfilled]` (без `reply`);
- `response_doc_kind`: `[ruling, other, null]`, только при `formal_reply | refusal`;
- `response_number`: при `formal_reply | refusal | notice | fulfilled` (у справки нет);
- `response_essence`: только `formal_reply | refusal` (без изменений);
- `response_essence_text`: при `essence = other`, а также при `certificate | notice`;
- `tracking_number`: обязателен при `channel = post` (`^\d{14}$`), описание D65 → D67;
- `enforcement.region`: обязателен в анкете (описание; `null` у старых дел допустим при чтении);
- `YearPeriod`: `required: [from_year]`, `to_year: [integer, null]` — `null` «по сегодня»;
  убрать «„по сегодня“ нет (⏳ Q59 К3)»;
- `SubmissionTrack.state`: убрать `reply`;
- описания `updateSubmission` / `addSubmission`: `stale` при смене на `formal_reply | refusal |
  certificate | notice`; `enforcement.ufssp.name` — всегда `missing_fields`, бэкенд по региону
  не подставляет;
- `docs/decisions.md`: **D67** (что, почему, отвергнутое; пересмотр D64, D65, уточнение D66 по периоду).

### 2. Ядро `modules/alimony_core`
- `SubmissionResponse`: убрать `reply`, добавить `certificate`, `notice` (`@JsonValue`), `unknown` остаётся.
- `ResponseDocKind`: убрать `certificate`, `notice`; doc-комментарий — «только отписка и отказ».
- `Submission`: doc-комментарии полей по новым правилам (D67).
- `YearPeriod`: `toYear` → `int?`, геттер `isToToday`; doc-комментарий.
- `build_runner`; тесты: `enums_test`, `submission_test`, `year_period_test`, `facts_test` (разбор
  `certificate` / `notice`, старые `reply` и `response_doc_kind: certificate` → `unknown`, `to_year: null`).

### 3. Форма S4.5b — `modules/intake/lib/presentation/submission_form/`
- `SubmissionForm`:
  - `answers`: Ответа нет · Отписка · Отказ (или два вида отказа, D59) · Справка · Уведомление · Выполнено;
  - `docKinds`: `ruling`, `other`;
  - `showsDocKindAndEssence` → разделить: `showsDocKind` / `showsEssenceList` — `formal_reply | refusal`;
    `showsResponseNumber` — `formal_reply | refusal | notice | fulfilled`;
    `showsResponseEssenceText` — `essence = other` **или** `certificate | notice`;
  - `fromArgs`: `reply` и `unknown` → ответ не выбран (как сейчас); `responseDocKind` `unknown` → `null`;
  - `validate`: идентификатор при `post` обязателен — пусто → `IntakeError.trackingNumberMissing`,
    не 14 цифр → `trackingNumberInvalid`; действует во всех входах, в том числе из плана
    (`asksResponse: false`) и при правке старой подачи почтой;
  - `toSubmission`: скрытое → `null` по новым `shows*` (справка стирает номер, вид, список сути;
    уведомление — вид и список сути; «Ответа нет» — всё).
- `SubmissionLabels.answer` — «Справка», «Уведомление»; `docKind` — без справки и уведомления.
- `submission_form_view.dart`: поля по новым `shows*`; подсказка под идентификатором — новый текст.
- `IntakeError`: `trackingNumberMissing` + `intake_error_text.dart`.
- `submissions/submission_response_label.dart`: тон и пилюля справки и уведомления (`deadEnd`,
  «Справка · дата», «Уведомление · дата»); ветка `reply` уходит.
- Тесты: `submission_form_test` (видимость, стирание, обязательный идентификатор, старая подача почтой
  без идентификатора), `submission_form_bloc_test`, `submission_form_case_bloc_test`, view-тесты и
  golden-снимки формы (справка, уведомление, ошибка идентификатора), `submissions_view_test`,
  `submissions_golden_test`, `facts_patch_mapper_test`, `intake_draft_test`.

### 4. S4.4 — `modules/intake`
- `EnforcementField.region` — первым в группе ОСП, для ошибки и прокрутки.
- `EnforcementForm.validate`: `region == null` → `IntakeError.regionMissing` (при любом статусе);
  doc-комментарий класса (регион обязателен, D67).
- `IntakeDraft.resumeStep`: черновик дальше S4.4 без региона → S4.4 (одним условием с суммой долга);
  doc-комментарий.
- `IntakeLinks.openFsspRegionSite(String regionCode)` + `IntakeLinksImpl` через `AppUrlLauncher`
  и `FsspRegionSite.url`; мок в `test/support/intake_mocks.dart`.
- `enforcement_view.dart`: ключ и `errorText` у `_RegionField`; под ним `InfoBanner info` с мини-инструкцией
  (текст из письма 14.10, одобрен клиентом в 3.2) и «Открыть сайт», если `FsspRegionSite.url(region)`
  не `null`; без региона — плашка без кнопки.
- Тесты: `enforcement_form_test` (ошибка региона), `intake_draft_test` (`resumeStep`), bloc / view
  (кнопка есть / нет, тап → `openFsspRegionSite`), golden S4.4 (ошибка региона, плашка с кнопкой и без).

### 5. «Мои подачи» — `modules/submissions`
- `submission_card_mapper.dart`: в `_closed` — статус «Справка» / «Уведомление» (тон `error`, как
  отписка); `_subtitle` — «справка {date}» / «уведомление {date}»; `_exitText` — «Справка —
  основание для жалобы начальнику ОСП.» / «Уведомление — …»; ветка `SubmissionTrackState.reply`
  и её строки удаляются (`SubmissionTrackState` — `reply` из enum и разбора трека в `case_data`).
- Тесты: `my_submissions_view_test`, фикстура `submissions_fixture.dart`, golden карточек
  справки и уведомления; `case_repository_impl_test` / маппер трека — без `reply`.

### 6. S7 — `modules/turn` и кит
- `AnswerPeriodDraft`: поле `toToday` (`bool`, по умолчанию `false` — старые черновики читаются).
- `AnswerChoiceValidator`: убрать `periodMissing`. Пусто оба поля и «По сегодня» выключено → ответ
  полный, `period: null`. «С» без «По» → один год; «С» + «По сегодня» → `toYear: null`; «По» без
  «С» или «С» позже «По» → `periodInvalid`. `parsePeriod` — по этим правилам.
- Сборка ответа (`FollowUpAnswer` в `case_data`) — `period: null` при пустом вводе.
- `QuestionYearPeriodField` (ui_kit): переключатель «По сегодня» (`AppSwitch`, как на S4.4),
  включён — поле «По год» выключено и пусто; новый колбэк `onToTodayChanged`; галерея.
- `questions_view.dart`: проброс `toToday`; убрать ветку `periodMissing`.
- ARB: удалить `questionsAnswerPeriodMissing`, добавить `kitQuestionYearToToday` «По сегодня».
- Тесты: `answer_choice_validator_test`, `questions_bloc_test`, `submit_answers_use_case_test`,
  `turn_mapper_test`, `turn_repository_impl_test`, widget и golden `QuestionYearPeriodField`
  (выключено / включено «По сегодня»), golden S7.

### 7. S9 — `modules/documents`
- Код плашки не меняется. Doc-комментарии `load_document_use_case.dart`, `document_outcome.dart`,
  `document_fields_form.dart`: название ГУФССП вводит взыскатель всегда (D67).
- ARB `@documentUfsspBanner`: убрать «черновик ⏳ Q55» — текст одобрен (3.2).

### 8. Моки — `mockoon/alimentgo_mock.json`
- Подачи и треки: `reply` → убрать; добавить подачи `certificate` и `notice` (трек `closed`,
  выход `complaint_osp_head`); правка подачи на `certificate` / `notice` → такой же трек и `stale`;
  `response_doc_kind` `certificate | notice` нигде не остаётся.
- `missing_fields` жалобы 2-го уровня и служебной проверки: `enforcement.ufssp.name` — всегда.
- Банк вопросов q5_13: убрать `debt_under_10k` и `not_driving`; фикстуры
  `reference/test/support/question_bank_fixture.dart`, `turn/test/support/questions_fixture.dart`
  и тесты с `not_driving` — на другой вариант.
- Подачи почтой в моках — с `tracking_number`; дела без региона — для проверки возврата на S4.4.
- `documentation` маршрутов — по изменениям.

### 9. Документация
- `docs/documents-spec.md`: `{{район}}` — район из названия отдела, нет района — «ВАП» (3.1); пустой
  необязательный реквизит — «неизвестно», строка остаётся, не прочерк (3.6); ГУФССП — ввод взыскателя.
- `docs/architecture.md` §7.2 / §7.4: поля подачи, обязательный регион, `YearPeriod`, q5_13.
- `docs/design-documentation.md`: S4.4 (регион обязателен, плашка ОСП), S4.5b (список ответов,
  идентификатор), S7 (период необязателен, «По сегодня»), S9 (ГУФССП), «Мои подачи».
- `docs/open-questions.md`: Q44 ✅ (регион обязателен); Q47 п. 1 ✅ (`reply` удалён, «частично» не нужен);
  Q55 — ✅ 3.1–3.3, 3.7, 3.8, остаток (номер уведомления, черновые тексты) — со ссылкой на
  `docs/questions-client.md`; Q59 — К2, К3 ✅.
- `docs/followups.md` — если что-то откладываем.
- `CLAUDE.md`: строка AG-0028 в истории задач; таблица открытых решений — Q44 убрать.

## Затрагиваемые модули и файлы
- `docs/api/openapi.yaml`, `docs/decisions.md` (D67), `docs/documents-spec.md`, `docs/architecture.md`,
  `docs/design-documentation.md`, `docs/open-questions.md`, `CLAUDE.md`
- `modules/alimony_core`: `models/enums/submission_response.dart`, `models/enums/response_doc_kind.dart`,
  `models/submission.dart`, `models/year_period.dart` + тесты
- `modules/intake`: `presentation/submission_form/*`, `presentation/submissions/submission_response_label.dart`,
  `presentation/enforcement/*`, `presentation/shared/intake_error*.dart`, `domain/entities/intake_draft.dart`,
  `domain/services/intake_links.dart`, `data/service/intake_links_impl.dart` + тесты и golden-снимки
- `modules/submissions`: `presentation/submission_card_mapper.dart` + тесты
- `modules/case_data`: трек (`SubmissionTrackState`), сборка `FollowUpAnswer` + тесты
- `modules/turn`: `domain/entities/answer_choice.dart`, `domain/services/answer_choice_validator.dart`,
  `presentation/questions/*` + тесты
- `modules/ui_kit`: `cards/question_year_period_field.dart`, галерея, golden
- `modules/documents`: doc-комментарии
- `packages/common_base/lib/localization/app_ru.arb`
- `mockoon/alimentgo_mock.json`

## Вне scope
- Блоки (разделы 1–2 ответов, Q58) — отдельная задача.
- Рендер `{{район}}` и «неизвестно» — бэкенд; у нас только требования в `documents-spec`.
- Правила для ИИ («Не знаю» → ходатайство, долг < 10 тыс.) — файл правил пришлёт клиент.
- Миграция старых подач почтой без идентификатора и дел без региона — данных до прода нет;
  ошибка при правке и возврат на S4.4.
- Подтверждение бэкендом (`proposed` → `confirmed`), `contract/` и `contract_version` — после.
- Предупреждение на S9 о «неизвестно» — не делаем.

## Риски и запасные варианты
- **Хвост `certificate | notice` в `response_doc_kind`** (форма, подписи, моки, тесты AG-0026) —
  финальная проверка `grep -rn "ResponseDocKind.certificate\|ResponseDocKind.notice\|'reply'"`.
- **Клиент уберёт номер у уведомления** (вопрос 1) — правка одного геттера `showsResponseNumber`.
- **Обязательный регион и идентификатор блокируют старые черновики** — тесты `resumeStep`
  и правки старой подачи почтой во всех трёх входах формы.
- **Черновик S7 до AG-0028 без `toToday`** — дефолт `false` в `fromJson`, тест разбора старого черновика.
- **Бэкенд не примет `to_year: null`** — откат к варианту (b) правится в `parsePeriod` и сборке ответа.
- **Golden-снимки** auth и ui_kit, упавшие от дрейфа рендеринга, не трогаем (память проекта);
  обновляем только снимки, затронутые задачей.

## Критерии готовности
- S4.4: без региона «Дальше» не проходит, ошибка у поля, прокрутка к нему; старое дело без региона
  открывается на S4.4; плашка ОСП с «Открыть сайт» при выбранном регионе, без кнопки — без региона.
- S4.5b во всех трёх входах: шесть ответов; справка — дата и суть текстом; уведомление — номер, дата,
  суть текстом; отписка и отказ — вид (постановление · иной) и суть списком; скрытое уходит `null`;
  почтой без идентификатора или не 14 цифр — ошибка при сохранении, в том числе у старой подачи.
- «Мои подачи» и S4.5: справка и уведомление со своими подписями, трек — жалоба начальнику ОСП.
- S7: «Да» без периода проходит, `period: null`; один год и «по сегодня» сохраняются.
- Моки: q5_13 без двух вариантов, `ufssp.name` всегда в `missing_fields`, нет `reply`.
- Unit, widget и golden на каждое новое состояние; `fvm dart run melos run analyze` и
  `fvm dart run melos run test` зелёные (кроме известных падений auth / ui_kit вне задачи).
- Документы обновлены, D67 записан, контракт — отдельным коммитом.
- На устройстве (Mockoon): пройти S4.4 → S4.5b почтой со справкой → «Мои подачи» → S9 жалобы
  2-го уровня; S7 с q5_9 «Да» без периода и с «По сегодня». Харнесс не нужен: правил и промпта
  задача не меняет, в модель уходит только новое значение `response` (enum без ПДн).
