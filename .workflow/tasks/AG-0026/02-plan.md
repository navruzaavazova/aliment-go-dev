# План реализации — AG-0026

## Подход
- **Контракт правится на месте по D44:** новая запись `D65` в `docs/decisions.md` и отдельный коммит
  `[AG-0026] contract: …`, **без `contract_version`** — `contract/` ещё нет (так же сделано в D63, D64).
  Анализ просит новую `contract_version` — это расходится с D44; идём по D44.
- **Новые поля подачи** — в `Submission` ядра. Подача сериализуется `toJson`, своего DTO в `case_data`
  нет, поэтому черновик анкеты, `addSubmission`, `updateSubmission` и `getCase` получают поля без правок.
- **S9** — расширение `MissingField`: `kind: multiline`, `max_length`, `notice`. Плашка ставится под
  заголовком группы по `notice` первого поля группы (не по тексту `group`). «Открыть сайт» — адрес
  из ядра по `enforcement.region` дела, которое S9 уже загружает.
- **Отвергнуто:** ссылка на сайт ГУФССП от бэкенда — лишнее поле контракта, которого анализ не заложил;
  мокать новые обстоятельства на `complaint_osp_head` — на нём сценарий «шаблон готовится».

## Шаги
1. **Контракт и docs — отдельный коммит `[AG-0026] contract: …`.**
   - `docs/api/openapi.yaml`:
     - `Submission` — `tracking_number` (`^\d{14}$`, `x-pii: true`), `response_doc_kind`
       (`ruling | certificate | notice | other | null`, `x-pii: false`), `response_number` (≤50, `x-pii: true`),
       `response_essence` (`refuse_debt_calc | refuse_account_arrest | refuse_special_right_limit |
       refuse_accounting_check | refuse_address_visit | refuse_search | refuse_admin_liability | other | null`,
       `x-pii: false`), `response_essence_text` (≤300, `x-pii: true`);
     - `Enforcement.ufssp { name, address }`, оба `x-pii: true`; `ufssp_head_name` остаётся на месте;
     - `MissingField` — `kind` с `multiline`, `max_length: [integer, null]`,
       `notice: [ufssp_instruction, document_only, null]` (неизвестное → без плашки).
   - Эндпоинты не меняются, статус остаётся `proposed`.
   - `docs/architecture.md` §7.2 — поля с пометкой AG-0026; `docs/decisions.md` — D65.
2. **Ядро `modules/alimony_core`.**
   - Enum `ResponseDocKind` и `ResponseEssence` с `@JsonValue` и `unknown`; экспорт в `alimony_core.dart`.
   - `Submission` — пять полей (`unknownEnumValue` у enum), `props`, регенерация `.g.dart`.
   - `Enforcement.ufssp` — модель `Ufssp` по образцу `Osp`.
   - `FsspRegionSite.url(String? regionCode) → Uri?` — `https://r{код}.fssp.gov.ru`. Без кода или с кодом
     не из `RuRegions` — `null`.
   - Тесты: `facts_test` (старый JSON без полей читается, неизвестное значение enum → `unknown`),
     `enums_test`, тест `FsspRegionSite`.
3. **Форма S4.5b, `modules/intake`.**
   - `SubmissionField`: `trackingNumber` после `deliveredAt`; после `responseAt` — `responseDocKind`,
     `responseNumber`, `responseEssence`, `responseEssenceText`.
   - `SubmissionForm`: новые поля (текст — строкой, enum — nullable). Геттеры видимости:
     `showsTracking` — почтой; `showsDocKindAndEssence` — отписка или отказ; `showsNumber` — как
     `showsResponseAt`; `showsEssenceText` — суть «иное».
   - `fromArgs` подтягивает поля подачи, `unknown` → `null`. `withDocument` и `_copy` переносят поля.
   - `validate`: почтой, не пусто и не `^\d{14}$` → `IntakeError.trackingNumberInvalid` (текст
     «Нужно 14 цифр», черновик). Остальные новые поля ошибок не дают.
   - `toSubmission` — скрытое уходит `null` (D64): лично — идентификатор; «Ответа пока нет» — вид, номер,
     суть, текст; «выполнено» — вид, суть, текст (номер остаётся); суть не «иное» — текст. Пустая строка
     тоже `null`.
   - Bloc: события `TrackingNumberChanged`, `ResponseDocKindSelected` (повторное нажатие снимает выбор),
     `ResponseNumberChanged`, `ResponseEssenceSelected`, `ResponseEssenceTextChanged`. Правка поля снимает
     его ошибку; прокрутка к ошибке — по порядку `SubmissionField`, как сейчас.
   - `submission_form_view.dart`, только виджеты кита:
     - идентификатор — `AppTextField`, `digitsOnly` и `LengthLimitingTextInputFormatter(14)`;
     - вид — `IntakeChoiceChips`;
     - номер — `AppTextField` с лимитом 50;
     - суть — `PickerField` и выбор из списка (лист сверить с макетом);
     - текст «иное» — `AppTextArea`, `maxLength: 300`.
   - Подписи вида и сути — `submission_labels.dart`; строки — ARB, в `@description` пометка
     «черновик, Q55».
   - Не меняются: карточки S4.5, `submission_response_label`, `SubmissionCard`, треки «Моих подач».
4. **`modules/case_data`.**
   - `document_response.dart` — `multiline`, `max_length`, `notice` с `unknownEnumValue`.
   - `MissingField` — `MissingFieldKind.multiline`, `maxLength`,
     `MissingFieldNotice { ufsspInstruction, documentOnly, unknown }`; маппер и его тест.
5. **S9, `modules/documents`.**
   - `DocumentFields`: `_parse` для `multiline` — строка; `check` — `FieldBadFormat` при превышении
     `maxLength` (страховка от вставки в обход форматтера).
   - `DocumentFieldsForm`:
     - `multiline` → `AppTextArea` со счётчиком по `maxLength`; у `text` с `maxLength` — форматтер;
     - под `SectionCaps` группы — плашка по `notice` первого поля группы с `notice`:
       `ufsspInstruction` → `InfoBanner info` с сокращённой инструкцией клиента и «Открыть сайт»
       (только если адрес есть); `documentOnly` → `InfoBanner` с иконкой `lock`, тон `surface`,
       «Попадёт только в этот документ.»;
     - `unknown` — без плашки.
   - `DocumentState.isPii` не учитывает поля с `documentOnly`, иначе рядом встанет дубль плашки
     `documentPiiBanner`.
   - `DocumentLinks` (domain) и `DocumentLinksImpl` (data) через `AppUrlLauncher` — по образцу
     `IntakeLinks`. Адрес сайта считает `LoadDocumentUseCase`: `FsspRegionSite.url` от
     `caseEntity.facts.enforcement?.region`, результат кладётся в outcome и state. Событие
     `DocumentRegionSiteTapped`. Регистрация в `document_di_module.dart`.
6. **Моки `mockoon/alimentgo_mock.json`.**
   - Каталог: `complaint_ufssp_head_mock` (жалоба 2-го уровня) и `complaint_service_check_mock`
     (заявление о служебной проверке), `has_template: true`. Оба — в план-фикстуру, чтобы дойти с S8.
   - Ответы рендера `missing_fields`:
     - 2-й уровень — `enforcement.ufssp.address` и `enforcement.ufssp_head_name` с `ufssp_instruction`
       и два `multiline`, `transient`, `document_only`, `max_length: 1000`;
     - служебная проверка — только поля ГУФССП;
     - `complaint_base_mock_01` — только новые обстоятельства;
     - вариант «регион не выбран» — ещё `enforcement.ufssp.name` в группе ГУФССП.
   - `complaint_osp_head` не трогаем: на нём «шаблон готовится».
7. **Тесты** (`docs/testing.md`).
   - `submission_form_test` — видимость, сброс скрытых в `toSubmission`, 14 цифр, `fromArgs` старой подачи.
   - `submission_form_bloc_test` и `submission_form_case_bloc_test` — новые события, снятие ошибки,
     повторное нажатие на вид.
   - `facts_patch_mapper_test` и `intake_draft_test` — поля проходят.
   - `document_fields_test` — `multiline`, лимит.
   - `document_bloc_test` — событие сайта, `isPii`.
   - Widget-тест `DocumentFieldsForm` — обе плашки; без адреса — без кнопки; неизвестный `notice` — без
     плашки; неизвестный `kind` — текстовое поле.
   - Golden-снимки, только светлая тема (D48):
     - S4.5b — почтой с ошибкой идентификатора; отказ с видом, номером и сутью; «иное» с текстом;
     - S9 — 2-й уровень с плашкой ГУФССП; заполненные новые обстоятельства.
8. **Docs.**
   - `docs/design-documentation.md` — S4.5b и S9.
   - `docs/decisions.md` — D65, а в D64 ссылка на D65 в группе 3.
   - `docs/open-questions.md` — в Q55 пункты 3, 10, 11, 12 закрыты с оговорками; в «ждём» — 3.2, 3.7,
     3.8 и адрес сайта ГУФССП.
   - `docs/followups.md` — паспорт S9 для ГУФССП.
   - `CLAUDE.md` — строка AG-0026 в перечне задач.

## Затрагиваемые модули и файлы
- `docs/api/openapi.yaml`, `docs/architecture.md`, `docs/decisions.md`, `docs/open-questions.md`,
  `docs/design-documentation.md`, `docs/followups.md`, `CLAUDE.md`
- `modules/alimony_core`: `models/submission.dart`, `models/enforcement.dart`, новые `models/ufssp.dart`,
  `models/enums/response_doc_kind.dart`, `models/enums/response_essence.dart`,
  `domain/fssp_region_site.dart`, `alimony_core.dart`
- `modules/intake`: `presentation/submission_form/*` (форма, bloc, view, labels),
  `presentation/shared/intake_error*.dart`
- `modules/case_data`: `data/dto/document_response.dart`, `data/mapper/document_mapper.dart`,
  `domain/entities/missing_field.dart`
- `modules/documents`: `domain/document_fields.dart`, `domain/usecases/load_document_use_case.dart`,
  `domain/entities/document_outcome.dart`, новые `domain/services/document_links.dart` и
  `data/service/document_links_impl.dart`, `presentation/bloc/*`, `presentation/document_view.dart`,
  `presentation/widgets/document_fields_form.dart`, `di/document_di_module.dart`
- `packages/common_base/lib/localization/app_ru.arb`
- `mockoon/alimentgo_mock.json`

## Вне scope
- Паспорт S9 для ГУФССП (адресат «Руководитель ГУФССП по …», «Уровень», «Обжалуем») и разбор
  `addressee` у документа каталога — в followups.
- Реквизиты ответа в карточках S4.5, `SubmissionCard`, S9-submitted и треках.
- ФИО супруги, аренда и характеристики имущества в моках.
- Сохранение новых обстоятельств между сборками.
- `Pseudonymizer`: его ещё нет; хватит пометок `x-pii` в схеме.

## Риски и запасные варианты
- Адрес `r{код}.fssp.gov.ru` — догадка. Логика в одной функции ядра: если клиент даст другой адрес или
  список, правится только она.
- По ответу на 3.7 справка и уведомление могут стать видом `response` — тогда вторая правка контракта
  и правка треков. Enum вида изолирован, переход дешёвый.
- Тексты ARB — черновики до Q55, помечены в `@description`.
- Падающие golden-снимки auth и ui_kit — известный дрейф рендеринга, не трогаем.

## Критерии готовности
- `fvm dart run melos run analyze` чист; `fvm dart run melos run test` зелёный, кроме известных падений
  golden-снимков auth и ui_kit.
- На Mockoon проходят сценарии анализа:
  - подача почтой с идентификатором и отказ с реквизитами — во всех трёх источниках формы;
  - S9 жалобы 2-го уровня — плашка, «Открыть сайт», сборка;
  - без региона — название ГУФССП в полях, кнопки нет;
  - старые подачи и дела открываются без ошибок.
- Контракт — отдельным коммитом; D65 и профильные docs обновлены.
