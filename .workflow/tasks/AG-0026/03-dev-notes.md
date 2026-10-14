# Заметки разработки — AG-0026

Ветка `feature/AG-0026`, 8 коммитов по шагам плана (контракт — отдельным `[AG-0026] contract: …`).

## Что сделано
- **Шаг 1, контракт и docs.** `openapi.yaml`: в `facts.submissions[]` — `tracking_number` (`^\d{14}$`, `x-pii`),
  `response_doc_kind` (`ruling | certificate | notice | other`), `response_number` (≤ 50, `x-pii`),
  `response_essence` (8 значений клиента, последнее `other`), `response_essence_text` (≤ 300, `x-pii`);
  `enforcement.ufssp { name, address }` (`x-pii`); `MissingField` — `kind: multiline`, `max_length`, `notice`
  (`ufssp_instruction | document_only`). Эндпоинты и статус `proposed` не менялись. architecture §7.2, D65.
- **Шаг 2, ядро.** Enum `ResponseDocKind`, `ResponseEssence` (с `unknown` и `wireValue`), пять полей
  `Submission`, модель `Ufssp` и `Enforcement.ufssp`, `FsspRegionSite.url(code)` → `https://r{код}.fssp.gov.ru`,
  код не из `RuRegions` — `null`.
- **Шаг 3, форма S4.5b** (анкета, S9, «Мои подачи»):
  - почтой под датами — «Почтовый идентификатор»: цифры, до 14; введён и не 14 цифр — `IntakeError.trackingNumberInvalid`
    «Нужно 14 цифр» по «Сохранить»;
  - под «Дата ответа»: вид ответа — `IntakeChoiceChips` (повторное нажатие снимает); номер — до 50; суть —
    `PickerField` → `OptionSheet`, крестик сбрасывает; при «Иное» — `AppTextArea` до 300;
  - видимость: вид и суть — отписка и отказ; номер — любой ответ, кроме «нет»; текст — суть «Иное»;
  - `toSubmission`: скрытое и пустое уходит `null` (D64); `fromArgs`: `unknown` → не выбрано;
  - смена канала «Лично» снимает ошибку идентификатора; смена ответа снимает ошибки скрытых полей;
    422 по путям `tracking_number`, `response_*` ставит ошибку у своего поля.
- **Шаг 3+, кит.** `OptionSheet<T>` — лист выбора одного значения из списка; обвязка листа вынесена в
  `SheetFrame`, `ActionSheet` переведён на неё (внешний вид не менялся). Галерея, тест, снимок.
- **Шаг 4, `case_data`.** `MissingFieldKind.multiline`, `MissingField.maxLength`, `MissingFieldNotice`
  (`unknown` для незнакомого), DTO и маппер.
- **Шаг 5, S9.**
  - `DocumentFieldsForm`: `multiline` → `AppTextArea` со счётчиком (без `max_length` — 1000); `text` с `max_length`
    режет ввод; под `SectionCaps` группы — плашка по `notice` первого поля группы с ним:
    `ufsspInstruction` → `InfoBanner info` + «Открыть сайт» (только если есть адрес), `documentOnly` →
    `InfoBanner lock`, тон `surface`; `unknown` — без плашки;
  - `DocumentFields.check`: сверх `maxLength` — `FieldBadFormat`;
  - `DocumentState.isPii` не учитывает поля `documentOnly` — плашка реквизитов не дублируется;
  - `LoadDocumentUseCase` кладёт `regionSite` (из `enforcement.region` дела) в `DocumentNeedsFields` → состояние;
  - `DocumentLinks` / `DocumentLinksImpl` через `AppUrlLauncher`, регистрация в `DocumentDiModule`.
- **Шаг 6, моки.** Каталог: `complaint_ufssp_head_mock`, `complaint_service_check_mock` (с шаблоном),
  `complaint_base_mock_01` — теперь с шаблоном; все три — в шаге «если» плана `mock-ready`. Рендер:
  жалоба 2-го уровня — ГУФССП + новые обстоятельства до `PATCH` с `enforcement.ufssp.address`, потом `ready`;
  `case_id` `noregion` — ещё название ГУФССП; служебная проверка — только ГУФССП; `complaint_base_mock_01` —
  только новые обстоятельства без `transient_facts`. `GET cases` — `region: "54"` (`noregion` — `null`).
  Сценарии — `docs/install.md`.
- **Шаг 7, тесты** — см. «Проверка».
- **Шаг 8, docs.** design-documentation (S4.5b, S9), design.md (`SheetFrame`, `OptionSheet`), decisions D65
  и ссылка из D64, open-questions Q55 ((3), (10), (11), (12) закрыты с оговорками, «ждём» — 3.2, 3.7, 3.8,
  адрес сайта), followups §20, CLAUDE.md.

## Отклонения от плана
| Пункт плана | Что сделано вместо | Почему |
|---|---|---|
| Событие `DocumentRegionSiteTapped` в `DocumentBloc` | `DocumentLinks` инжектится во `DocumentView` из `document_screen.dart`, блок не участвует | Так открываются ссылки ФССП в `intake` (`IntakeLinks`); состояния у перехода нет. Согласовано с владельцем задачи |
| Суть — `PickerField` и «лист сверить с макетом» | Новый виджет кита `OptionSheet` + `SheetFrame` | Листа выбора из списка в ките не было; согласовано с владельцем задачи |
| — | Переименован `SubmissionFormDateChangedEvent` → `SubmissionFormTextChangedEvent`, `withDate` → `withText` | Событие обслуживает теперь и текстовые поля; `toString` события не печатает значение (ПДн) |
| — | Тон плашки lock — `surface`, а не `neutral` из макета | `neutral` в ките запрещён (SPEC кита §4), так же сделана `documentPiiBanner` |
| — | Переснят снимок `feedback_golden` кита (light и textScale 1.3) | В секции галереи появился образец `OptionSheet` |

## Ключевые решения
- **Скрытое не стирается в форме, а обнуляется в `toSubmission`.** Вернули «Почтой» или «Иное» — введённый
  текст на месте; в подачу уходит только видимое.
- **Плашка по `notice` первого поля группы с ним**, а не по `group`: тексты групп — данные шаблона клиента.
- **`regionSite` считает клиент** (`FsspRegionSite`), бэкенд ссылку не присылает — так в плане; вся логика адреса
  в одной функции ядра.
- **Новые обстоятельства** в фикстурах и моках — `transient: true`: уходят только в `transient_facts`, `PATCH facts`
  их не получает (механизм D61, без новой ветки кода).
- **Путь полей новых обстоятельств** в моках — `complaint.new_circumstances`, `complaint.new_property`: в `facts`
  такой ветки нет, путь — только ключ `transient_facts`; реальные пути задаст бэкенд.

## Затронутые файлы
- docs: `docs/api/openapi.yaml`, `architecture.md`, `decisions.md`, `design-documentation.md`, `design.md`,
  `open-questions.md`, `followups.md`, `install.md`, `CLAUDE.md`
- `modules/alimony_core`: `models/submission.dart`, `models/enforcement.dart`, `models/ufssp.dart`,
  `models/enums/response_doc_kind.dart`, `models/enums/response_essence.dart`, `domain/fssp_region_site.dart`,
  `alimony_core.dart`
- `modules/ui_kit`: `sheets/sheet_frame.dart`, `sheets/option_sheet.dart`, `sheets/action_sheet.dart`,
  `ui_kit.dart`, `gallery/sections/feedback_section.dart`
- `modules/intake`: `presentation/submission_form/` (форма, bloc, события, view, labels),
  `presentation/shared/intake_error*.dart`
- `modules/case_data`: `data/dto/document_response.dart`, `data/mapper/document_mapper.dart`,
  `domain/entities/missing_field.dart`
- `modules/documents`: `domain/document_fields.dart`, `domain/entities/document_outcome.dart`,
  `domain/usecases/load_document_use_case.dart`, `domain/services/document_links.dart`,
  `data/service/document_links_impl.dart`, `presentation/bloc/document_bloc.dart`, `document_state.dart`,
  `presentation/document_screen.dart`, `document_view.dart`, `widgets/document_fields_form.dart`,
  `di/document_di_module.dart`
- `packages/common_base/lib/localization/app_ru.arb` + генерация
- `mockoon/alimentgo_mock.json`
- тесты: см. ниже; `modules/navigation/test/routes/intake_flow_test.dart`

## Проверка
- `fvm dart run melos run analyze` → чисто (dart, dcl, bloc lint, l10n, кит).
- `fvm dart run melos run test`:
  - зелёные: core_contracts 30, network 75, alimony_core 92, case_data 115, common_base 95, reference 34,
    tokens 35, debug_service 76, documents 108, plan 134, submissions 61, situation 115, turn 120, intake 645;
  - navigation: в полном прогоне 2 падения — `intake_flow_test` вводил дату ответа в последнее поле, а им
    стал «Номер документа»; второе — каскад первого. Тест исправлен (поле по подписи «Дата ответа»),
    `intake_flow_test` отдельно — зелёный; полный прогон navigation после правки не повторял;
  - auth −27, ui_kit −18 — известный дрейф рендеринга снимков, тот же набор, что на `staging` до задачи
    (ui_kit сверен: без моих правок те же падения, кроме `feedback`, который переснят). Не трогал.
- Новые тесты: `fssp_region_site_test`, `submission_test` (реквизиты), `facts_test` (`ufssp`);
  `option_sheet_test` + снимок; `submission_form_test` (видимость, обнуление, 14 цифр, правка, старая подача,
  смена документа), `submission_form_bloc_test` (идентификатор, вид, суть), `submission_form_view_test`
  (лист сути, идентификатор почтой), `facts_patch_mapper_test`, `intake_draft_test`;
  `documents_remote_data_source_test`, `document_repository_impl_test`, `case_repository_impl_test`;
  `document_fields_test` (multiline, лимит), `load_document_use_case_test` (сайт по региону),
  `document_bloc_test` (сайт, `isPii`), `document_view_test` (обе плашки, «Открыть сайт», без региона,
  незнакомый `notice`).
- Снимки (светлая тема, D48): новые — `submission_form_tracking_error`, `_refusal_details`, `_essence_other`,
  `document_complaint_ufssp`, `document_complaint_circumstances`, `ui_kit/sheets/option_sheet`; пересняты
  осознанно — `submission_form_error`, `_koap`, `_post_edit` (ниже в форме появились новые поля),
  `ui_kit/feedback_light`, `feedback_large_text` (образец `OptionSheet`).
- **На устройстве: не прогонялось** ни в одном режиме, Mockoon не запускался — для тестировщика это блокер.
  Сценарии для прогона — критерии готовности плана и таблица `docs/install.md` (AG-0026).
- Харнесс: не нужен — промпт, валидатор и контракт хода не тронуты (в модель уходят новые enum `facts`,
  но `Pseudonymizer` и `PromptBuilder` ещё нет).

## Ревьюверу смотреть особо
- `SubmissionForm.toSubmission` — правила обнуления скрытых полей и пустых строк.
- `DocumentFieldsForm._noticeOf` — поиск `notice` в пределах группы; группы идут подряд, как и раньше.
- `DocumentState.isPii` — исключение `documentOnly`.
- `ActionSheet` после выноса в `SheetFrame` — визуально не должен измениться (его снимки в `feedback`
  пересняты вместе с `OptionSheet`, сравнить диф).
- Mockoon: шаблоны Handlebars в новых ответах рендера проверены разбором JSON, но живым Mockoon — нет.

## Известные ограничения / TODO
- Адрес сайта `r{код}.fssp.gov.ru` — догадка до ответа клиента (⏳ Q55).
- Мок «регион не выбран» на устройстве неполный: флажок «по умолчанию» даёт поле названия, но регион дела
  остаётся 54 и кнопка видна; полный сценарий — `case_id` `noregion`.
- Паспорт S9 для ГУФССП, реквизиты в карточках подач, хранение новых обстоятельств между сборками,
  «выполнено частично», подтверждение схем бэкендом — followups §20.
- Подписи, плейсхолдеры, «Нужно 14 цифр», лимиты 300/1000, сокращение инструкции — черновики ⏳ Q55.

## Исправления по ревью/тестам (итерация 1)

Коммит `[AG-0026] исправления по ревью: …`. Все пять замечаний `04-review.md` исправлены.

- **Критичное — снимок `feedback` кита с overflow.** Высоты в `feedback_golden_test` подняты: 3660 → 4000,
  4560 → 4960. Оба снимка пересняты и проверены глазами: штриховки нет, `EmptyKind`, `StepProgress`
  и `Spinner` целые. Тест зелёный без `--update-goldens`. Прошлое утверждение в «Проверке» про ui_kit было
  неверным: при пересъёмке я не проверил, что тест проходит.
- **Важное — 422 по реквизитам ответа молчал.** У вида ответа, сути и текста «Иное» ошибка теперь
  встаёт под полем через `IntakeBlockError`. Текст сервера берётся из `field_messages`, без него —
  «Проверьте это поле». `AppTextArea` с ошибкой красится `FieldState.error`. `IntakeBlockError` получил
  необязательный `text`. Ключи прокрутки перенесены на обёртку поля вместе с ошибкой. Общий хелпер
  `_errorTextOf` во view; его же использует `_SubmissionText`.
- **Пустой блок при «Ответа пока нет».** `_ResponseDetails` рисуется только при `showsResponseNumber`,
  лишнего `screenGap` внизу нет. Из-за этого пересняты `submission_form_error` и
  `submission_form_tracking_error`: форма прокручивается к ошибке иначе, содержимое то же.
- **Длина: графемы против кодовых точек.** В кит добавлен `CodePointLengthFormatter` — бывший приватный
  форматтер `AppTextArea`, теперь общий; `AppTextArea` на нём. Его используют `text` с `max_length` на S9
  и номер документа на S4.5b. Ввод и `DocumentFields.check` считают одинаково — в кодовых точках, как
  контракт.
- **`regionSite` не обнулялся.** `DocumentState.copyWith(regionSite:)` принимает `Uri? Function()?`,
  блок передаёт `() => regionSite`.

Тесты: `case_view_test` — 422 по виду, сути и тексту (тексты сервера и общий под полем, тоста нет);
`view_test` — при «нет ответа» блока нет, при «выполнено» только номер; `code_point_length_formatter_test`
в ките; `document_fields_test` — эмодзи-флаг на пределе; `document_bloc_test` — обнуление `regionSite`.

Проверка после исправлений:
- `fvm dart run melos run analyze` → exit 0.
- intake и documents — полные прогоны зелёные; navigation — полный прогон зелёный (в итерации 0 не повторялся);
  ui_kit — 16 падений, все из известного дрейфа, `feedback` среди них нет; auth не трогал.
- На устройстве и в Mockoon по-прежнему не прогонялось — блокер для тестировщика.
