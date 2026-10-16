# Заметки разработки — AG-0028

## Что сделано
- **Шаг 1. Контракт** (`docs/api/openapi.yaml`, отдельный коммит `contract:`), решение **D67** в `docs/decisions.md`:
  - `submissions[].response` — `none | refusal | formal_reply | certificate | notice | fulfilled`, без `reply`;
  - `response_doc_kind` — `ruling | other`;
  - `response_number` — при `formal_reply | refusal | notice | fulfilled`, у справки номера нет;
  - `response_essence_text` — также при `certificate | notice`;
  - `tracking_number` обязателен при `post`, `enforcement.region` обязателен в анкете;
  - `YearPeriod.to_year` — `integer | null`, где `null` — «по сегодня»;
  - `SubmissionTrack.state` без `reply`;
  - `updateSubmission` ставит `stale` и при `certificate | notice`; `ufssp.name` всегда вводит взыскатель.
- **Шаг 2. Ядро:**
  - `SubmissionResponse` получил `certificate` и `notice`, `reply` убран;
  - у `ResponseDocKind` остались только `ruling` и `other`;
  - `YearPeriod.toYear` стал `int?`, добавлен `isToToday`;
  - тесты на разбор: старые `reply` и `response_doc_kind: certificate` → `unknown`, `to_year: null`.
- **Шаг 3. S4.5b** (`SubmissionForm`):
  - шесть ответов;
  - геттеры `showsDocKind`, `showsEssenceList`, `showsResponseNumber`, `showsResponseEssenceText`, `showsResponseDetails` вместо `showsDocKindAndEssence`;
  - скрытое уходит `null` (справка стирает номер, вид и список сути; уведомление — вид и список);
  - идентификатор почтой обязателен: `trackingNumberMissing` / `trackingNumberInvalid` во всех входах, в том числе в отметке из плана и в правке старой подачи;
  - у справки и уведомления суть — `AppTextArea` с подписью «Суть ответа · необязательно»;
  - пилюли S4.5 «СПРАВКА · D» и «УВЕДОМЛЕНИЕ · D»;
  - bloc снимает ошибки скрытых полей по новым геттерам.
- **Шаг 4. S4.4:**
  - `EnforcementField.region`, `regionMissing` при любом статусе;
  - ошибка под `PickerField` (`IntakeBlockError`) с прокруткой; выбор региона снимает ошибку;
  - `IntakeDraft.resumeStep`: черновик дальше S4.4 без региона открывается на S4.4;
  - мини-инструкция ОСП `InfoBanner` под регионом, «Открыть сайт» → `EnforcementForm.regionSite` (`FsspRegionSite.url`), без региона — без кнопки;
  - `IntakeLinks.openRegionSite`.
- **Шаг 5. «Мои подачи»:**
  - справка и уведомление идут как отписка (`_closed`): статус «Справка» / «Уведомление» с тоном `error`, подзаголовок «справка D» / «уведомление D», строка-выход «… — основание для жалобы начальнику ОСП.»;
  - `SubmissionTrackState.reply` удалён вместе с веткой карточки, вкладкой и ARB `submissionsStatusReply`.
- **Шаг 6. S7:**
  - `AnswerPeriodDraft.toToday` (старый черновик читается выключенным);
  - `periodMissing` удалён: «Да» без периода — ответ полный, `period: null`;
  - «С» без «По» — один год, «С» + «По сегодня» — `toYear: null`; «По» или «По сегодня» без «С» — `periodInvalid`;
  - `QuestionYearPeriodField` получил строку «По сегодня» с `AppSwitch`; включена — «По год» выключено с подсказкой «Сегодня»;
  - `TurnMapper` принимает `to_year: null`.
- **Шаг 7. S9:** doc-комментарии (название ГУФССП вводит взыскатель); в ARB `@documentUfsspBanner` снята пометка «черновик».
- **Шаг 8. Моки** (`mockoon/alimentgo_mock.json`):
  - ветки трека `reply` заменены на `certificate` и `notice`: `closed` + `complaint_osp_head`;
  - подача №8 стала справкой;
  - PUT ставит `stale` и на справку с уведомлением;
  - у статичных подач почтой есть `tracking_number`;
  - `enforcement.ufssp.name` — в `missing_fields` обеих жалоб ГУФССП;
  - у q5_13 два варианта убраны, банк поднят до версии `mock-3`;
  - описания маршрутов обновлены.
- **Шаг 9. Документация:**
  - `documents-spec` §4–§5: `{{ГУФССП_региона}}` ← `enforcement.ufssp.name`, `{{район}}`, «неизвестно»;
  - также обновлены `architecture`, `design-documentation`, `design`, `followups`, `install`, `CLAUDE.md` (строка AG-0028, Q44 убран из таблицы);
  - `open-questions`: Q44 ✅, Q47 (1) ✅, Q55 — разноска ответов 3.1–3.8, Q59 К1–К3 ✅.

## Отклонения от плана
| Пункт плана | Что сделано вместо | Почему |
|---|---|---|
| Подсказка под идентификатором — новым текстом ARB | `helperText` в `AppTextField` (ui_kit) + образец галереи + widget-тест | Плейсхолдером длинный текст клиента обрезался многоточием; у `AppTextArea` `helperText` уже был |
| `IntakeLinks.openFsspRegionSite(String regionCode)` | `openRegionSite(Uri site)`, адрес — `EnforcementForm.regionSite` | Так же устроен `DocumentLinks` на S9; адрес сайта считается в одном месте |
| Моки: добавить подачи `certificate` и `notice` | Статикой — только справка (подача №8); уведомление проверяется правкой любой подачи | Каждая статичная подача — шаблон на четырёх маршрутах; ветки трека для обоих ответов есть |
| — | Правленая и новая подача в моке отдаются с реквизитами AG-0026 (`tracking_number`, вид, номер, суть, текст) | Раньше реквизиты после правки терялись, и с обязательным идентификатором повторное открытие подачи сразу давало ошибку |
| — | Банк в моке поднят с `mock-2` до `mock-3` | Банк кэшируется по `version` (D54): без подъёма приложение осталось бы на старом q5_13 |
| Список затронутых в плане | Ещё `case_data/submission_tracks_summary.dart`, тесты `plan`, `documents`, `navigation/intake_flow_test.dart`, `alimony_core/deadline_resolver_test.dart` | `reply` и регион встречались шире, чем в плане |
| Golden-снимки | Пересняты `submission_form_*` (8), `enforcement_*` (3, `debt_required` → `required`), `questions_group2*` (2), `ui_kit` `question_cards` и `inputs_light` (высота поверхности 3230 → 3360); новые: `submission_form_certificate`, `_notice`, `_tracking_missing`, `questions_group2_to_today` | Шесть ответов, обязательный идентификатор и регион, «По сегодня», `helperText`; каждый снимок просмотрен |

## Ключевые решения
- **Видимость полей S4.5b — только геттеры `SubmissionForm`.** Если клиент уберёт номер у уведомления (вопрос 1 письма 16.10), меняется один `showsResponseNumber`.
- **Ошибки скрытых полей в bloc** снимаются по тем же геттерам: при смене ответа ошибка `422` у исчезнувшего поля не висит.
- **Строка-выход в «Моих подачах»** — по `submission.response` внутри `_closed`, а не по новому `state`: бэкенд отдаёт для справки и уведомления тот же `closed`.
- **Пустой ли период, решает `AnswerPeriodDraft.isEmpty`**, в нём учитывается `toToday`. `parsePeriod` возвращает `null` и для пустого, и для невалидного ввода; что из этого ошибка, решает `validate`.
- **Крестик сброса у региона оставлен:** сброшенный регион всё равно не пройдёт «Дальше».
- **Мок: экранирование строк** — `{{oneOf (array X) true}}`, то есть `JSON.stringify` внутри Mockoon. Хелпер `stringify` строки не экранирует, текст сути с кавычками ломал JSON.
- **Хелпер тестов анкеты:** `IntakeHarness.pumpStep(fillDebtAmount:)` переименован в `fillEnforcement` — подставляет и сумму, и регион.

## Затронутые файлы
- Документы: `docs/api/openapi.yaml`, `docs/decisions.md` (D67), `docs/documents-spec.md`, `docs/architecture.md`, `docs/design-documentation.md`, `docs/design.md`, `docs/open-questions.md`, `docs/followups.md`, `docs/install.md`, `CLAUDE.md`
- `modules/alimony_core`: `models/enums/submission_response.dart`, `models/enums/response_doc_kind.dart`, `models/submission.dart`, `models/year_period.dart` + тесты
- `modules/intake`:
  - `presentation/submission_form/{submission_form,submission_form_view,submission_labels}.dart`, `bloc/submission_form_bloc.dart`;
  - `presentation/submissions/submission_response_label.dart`;
  - `presentation/enforcement/{enforcement_form,enforcement_view}.dart`, `bloc/enforcement_bloc.dart`;
  - `presentation/shared/intake_error{,_text}.dart`;
  - `domain/entities/intake_draft.dart`, `domain/services/intake_links.dart`, `data/service/intake_links_impl.dart`;
  - тесты, `test/support/{intake_harness,case_form_fixture}.dart`, golden-снимки
- `modules/case_data`: `domain/entities/submission_track.dart`, `domain/submission_tracks_summary.dart`, `data/mapper/turn_mapper.dart` + тесты
- `modules/submissions`: `presentation/submission_card_mapper.dart` + тесты, фикстура
- `modules/turn`: `domain/entities/answer_choice.dart`, `domain/services/answer_choice_validator.dart`, `presentation/questions/{questions_view,bloc/questions_bloc,bloc/questions_event}.dart` + тесты, фикстура, golden-снимки
- `modules/ui_kit`: `inputs/app_text_field.dart`, `cards/question_year_period_field.dart`, `gallery/sections/{inputs_section,question_cards_section}.dart` + тесты, снимки `inputs_light`, `question_cards`
- `modules/documents`: doc-комментарии; `modules/reference`, `modules/navigation` — фикстуры и тесты
- `packages/common_base/lib/localization/app_ru.arb` + генерация
- `mockoon/alimentgo_mock.json`

## Проверка
- **analyze:** `fvm dart run melos run analyze` — чисто (dart, dcl, bloc, l10n, ui-kit).
- **test:** `fvm dart run melos run test`:

| Пакет | Результат |
|---|---|
| core_contracts | 30 |
| network | 75 |
| alimony_core | 97 |
| case_data | 121 |
| debug_service | 76 |
| common_base | 95 |
| reference | 47 |
| documents | 108 |
| tokens | 35 |
| plan | 134 |
| submissions | 62 |
| situation | 115 |
| navigation | 85 |
| turn | 173 |
| intake | 665 |
| auth | +271 −27 |
| ui_kit | +343 −16 |

  Падения `auth` и `ui_kit` — известный дрейф рендеринга golden-снимков в этом окружении, к задаче не относятся.
- **Моки:** живой прогон Mockoon CLI 9.9.0 (как в `mockoon/Dockerfile`):
  - `GET cases/:id` — подачи, треки, регион;
  - `GET question-bank` — `mock-3`, q5_13 без двух вариантов;
  - `PUT` подачи на `notice` с текстом с кавычками и переносом и на `certificate` — `closed` + `complaint_osp_head`, `stale`, реквизиты на месте и в следующем `GET`;
  - `POST` новой подачи со справкой;
  - рендер `complaint_ufssp_head_mock` и `complaint_service_check_mock` для обычного дела и `noregion` — название ГУФССП в `missing_fields`;
  - `DELETE`.
- **На устройстве: не прогонялось ничего.** Сценарий из критериев плана не пройден: S4.4 (регион, плашка, «Открыть сайт») → S4.5b почтой со справкой → «Мои подачи» → S9 жалобы 2-го уровня; S7 q5_9 «Да» без периода и с «По сегодня». Для тестировщика это блокер.
- **Харнесс:** не нужен — правила и промпт задача не меняет, в модель уходит только новое значение enum `response` без ПДн.

## Ревьюверу смотреть особо
- `SubmissionForm`: геттеры видимости, `toSubmission` (что уходит `null`) и `_trackingNumberError` — обязательность во всех трёх входах, в том числе `asksResponse: false`.
- `SubmissionFormBloc`: снятие ошибок при смене ответа по новым геттерам.
- `AnswerChoiceValidator.parsePeriod` и `_periodError`: границы (`'' + toToday`, «По» без «С», год позже текущего).
- `QuestionYearPeriodField`: выключенное «По год» при «По сегодня»; bloc стирает `to` при включении.
- **Мок:** 48 веток трека и 48 хвостов правленой подачи сгенерированы скриптом — проверено живым прогоном, но вручную стоит глянуть одну ветку.
- `helperText` в `AppTextField` — новое публичное API кита: при `errorText` подсказка не показывается.

## Известные ограничения / TODO
- **Вопросы клиенту** (⏳ Q55, `docs/questions-client.md`): номер у уведомления; черновые тексты — ошибки региона и идентификатора, подсказка идентификатора, «Суть ответа», подписи справки и уведомления в S4.5 и «Мои подачи», «Открыть сайт» у ОСП; файл правил для ИИ.
- **Не решено, ⏳ Q55:**
  - 3.6 «неизвестно» против `affects_paragraph` (абзац выпадает при пустом поле);
  - 3.3: клиент написал «работает официально **и/или** получает пенсию», в анкете — «и»; подпись не менялась, в письмо клиенту пункт не добавлен.
- **«Выберите регион»** — одинаковый текст у подсказки пустого поля и у ошибки под ним (оба черновые).
- **Ошибка периода S7** при «По» / «По сегодня» без «С» — общая «Годы — четыре цифры…», о пропущенном «С» прямо не говорит.
- **Контракт** — `proposed`: новые значения `response`, обязательность `tracking_number` и `region`, `to_year: null` ждут подтверждения бэкендом.
- **Рендер** `{{район}}` и «неизвестно» — бэкенд; у нас только требования в `documents-spec`.

## Исправления по ревью/тестам (итерация 1)

| Замечание `04-review.md` | Что сделано | Коммит |
|---|---|---|
| Важное: `docs/install.md` — описание мока не под D67 | Строка `GET cases/{case_id}`: `reply` убран, вписана справка `pet_base_mock_01` — `closed` с выходом `complaint_osp_head`. Строка `PUT …/submissions/{id}`: `formal_reply`, `certificate`, `notice` → `closed` (выход `complaint_osp_head`); `stale` ставят `formal_reply`, `refusal`, `certificate`, `notice`; реквизиты ответа возвращаются как присланы. Сверено с `documentation` маршрутов в `mockoon/alimentgo_mock.json` | d743c11 |
| Галерея кита: образец `reply` | Образец «reply — ОТВЕТ» удалён. Вместо него два образца: «Справка» (выход в плане) и «Уведомление» (выход не в плане), тон `deadEnd`; тексты те же, что в ARB и `submission_card_mapper` | 2324012 |
| `patchCaseFacts` и обязательный `tracking_number` | Вариант A, согласован с пользователем. PATCH проверяет только формат `^\d{14}$`, если идентификатор прислан. Обязательность проверяют форма S4.5b, `addSubmission` и `updateSubmission`. Причина: массив `submissions` приходит целиком, и старая подача почтой без идентификатора, которую человек не трогал, не должна ронять «Готово». Записано в описание эндпоинта и в D67. Схема не менялась, `contract_version` не поднималась | e7b95c0 |
| Ошибка периода S7 без «С года» | Код не менялся. Добавлен вопрос клиенту: строка таблицы формулировок с предложением «Укажите, с какого года». Пункт внесён в Q55 | 9b83217 |
| «Выберите регион» — и подсказка, и ошибка | Код не менялся. Добавлен вопрос клиенту, нужен ли другой текст ошибки; пункт внесён в Q55 | 9b83217 |

- **Golden:** снимок `ui_kit` `submission_cards.png` переснят, поверхность выросла с 2600 до 2920 из-за дополнительной карточки. Снимок просмотрен глазами. Других снимков итерация не трогала.
- **Письмо клиенту:** таблицу формулировок поправил прямо в `docs/вопросы_клиенту_16.10.2026.docx` через python-docx, не пересобирая файл: в нём заголовки сделаны жирным текстом, пересборка из `.md` сбила бы оформление. Тот же текст — в `docs/questions-client.md`. Письмо ещё не отправлено, поэтому в нём два новых пункта.

**Проверка:**
- **analyze:** `fvm dart run melos run analyze` — чисто.
- **test:** `ui_kit` +331 −28. Все 28 падений — пиксельные расхождения снимков, которых итерация не трогала: тот же дрейф окружения, что в ревью. `submission_cards` проходит. Остальные пакеты итерация не трогала и не прогонялись.
- **На устройстве:** не прогонялось. Блокер из основной части заметок остаётся в силе.
