# План реализации — AG-0027

## Подход

Задача вертикальная: контракт → `reference` → `case_data` → кит → S7 (`modules/turn`) → Mockoon → документы.

**Что выяснилось при разборе кода:**
- `TurnValidator` и `Pseudonymizer` в коде нет, они живут на бэкенде. Правила валидатора и compact фиксируются в `openapi.yaml` и architecture §7.3, §7.7 и уходят ⏳ бэкенду; Dart-кода на них нет.
- `debtor.employer {name, address}` с `x-pii` в схеме facts уже есть. Добавляются только поля `debtor_profile`.
- Патч анкеты собирает ключи явно ([facts_patch_mapper.dart:128](../../../modules/intake/lib/data/mapper/facts_patch_mapper.dart)). Новые поля `debtor_profile` он не трогает, поэтому `DebtorProfile` ядра не расширяем: приложение эти поля не читает.
- В ядро идёт только `YearPeriod` — модель схемы контракта.

**Решения на стадии плана.** Пользователь сказал «итог» без возражений, поэтому рекомендации приняты:

1. **«Продолжить» активна всегда, проверка по нажатию.** Касается всех карточек S7, в том числе существующих `single` и `multi`, как в макете («Выберите ответ»). Ошибка — граница карточки error и строка под вариантами, прокрутка к первой карточке с ошибкой. Ошибки показываются после первого нажатия, дальше пересчитываются при каждом изменении.
2. **`AnswerChoice` расширяется плоско**, необязательными полями `fieldValues` и `period`. Черновик D53 читается без миграции. Черновик, который не подходит под вид вопроса, отбрасывается в `_fits`.
   *Не sealed:* пришлось бы разбирать JSON вручную и мигрировать старый черновик.
3. **ПДн в ответе хода.** Ответ `fields` — первый ответ хода с ПДн. В контракте он помечается `x-pii: true`. Бэкенд пишет его только в `debtor.*`; в `situation.clarifications` он попадает без значения и в логи не пишется. Это документ и ⏳ бэкенду.
4. **Повторный вопрос после «Не знаю»** (`employer` остаётся `null`; у `multi` с `null`, например q7_3, та же проблема). Правило валидатора в §7.7: отбрасывать вопрос, чей `question_id` уже есть в `situation.clarifications` дела. Это документ и ⏳ бэкенду.
5. **Мок — новый сценарий** по слову `group2` в `message`. Раунд 1: q5_7, q5_9, q5_10, q5_13 (все три вида). Раунд 2: q5_8, q5_11, q5_12. Ответы на раунд 2 ведут в `mock-ready`. Существующие `need_info` и `need_info-2` не меняются.

**Решения по мелочам:**
- Год вводится четырьмя цифрами и не позже текущего, `from ≤ to`. Один год (`from == to`) разрешён до ответа на К3.
- Длина: название ≤ 200, адрес ≤ 300 кодовых точек (`CodePointLengthFormatter`), значения обрезаются по краям (trim); пустая строка → `null`.
- Тексты ошибок для пустого названия и неверного года — черновики ⏳ К6.

## Шаги

1. **Контракт — отдельный коммит `[AG-0027] contract: …`, D66.** Файл `contract/` пока нет (D44), поэтому правки идут в `docs/api/openapi.yaml`:
   - `Question.type` получает `fields`.
   - У `Question` новые необязательные поля:
     - `fields: [{key, label, required}]` — только у типа `fields`;
     - `follow_up: {on_value, type: year_period} | null`.
   - У `QuestionOption` — `exclusive: boolean`, по умолчанию `false`. Исключающий вариант в ответ не попадает: «Ничего из этого» → `[]`.
   - Новая схема `YearPeriod {from_year: int, to_year: int}`.
   - `AnswerValue.oneOf` получает две новые формы:
     - объект по `fields[].key` (`{name, address}`, значения `string | null`), `x-pii: true`;
     - `FollowUpAnswer {status: yes|no|unknown, period: YearPeriod | null}`, где `period` не `null` только при `yes`.
     
     Описание `AnswerValue` переписывается: «ПДн нет» больше неверно для `fields`.
   - В facts `debtor_profile` — шесть полей, все `x-pii: false`:
     - `pension_kind` — `old_age|disability|military|null`;
     - `sick_leave` и `tax_deductions` — `FollowUpAnswer | null`;
     - `rents_out` и `property_other_region` — `YesNoUnknown`;
     - `license_exceptions` — `[array, null]` со значениями правила 10.
     
     `value` вариантов — латиница, предложение фронта ⏳ К1/К2.
   - architecture §7.2: убрать пометки «AG-0024» у этих полей и прописать формы.
   - architecture §7.3: `sick_leave` и `tax_deductions` уходят в модель целиком; работодатель уходит как `employer_known`; ответ `fields` в `clarifications` уходит без значения.
   - architecture §7.4: новый `type` и записи банка с id q5_7…q5_13.
   - architecture §7.7: объект `{status, period}` заполнен, когда `status ≠ null`; вопрос, на который уже ответили в деле (`clarifications`), отбрасывается.
   - `docs/decisions.md` — D66.
2. **Ядро `alimony_core`:**
   - `models/year_period.dart` — `YearPeriod(fromYear, toYear)`, `json_serializable`, `snake_case`; экспорт в `alimony_core.dart`.
   - Unit-тест на разбор и сериализацию.
3. **`modules/reference`:**
   - `QuestionDto` и `Question` получают:
     - `fields` — `List<QuestionFieldDto>` с `key`, `label`, `required`, по умолчанию пусто;
     - `followUp` — `QuestionFollowUp(onValue, kind)`, `kind` — enum с `year_period` и `unknown`;
     - `QuestionOption.exclusive`.
   - В `QuestionType` добавляется `fields`. `isSupported` расширяется: `fields` поддерживается, если у вопроса непустой `fields`. `follow_up` с незнакомым `kind` показывается как обычный `single`.
   - Проверка поддержки переезжает в метод `Question.isAnswerable`: она зависит не только от типа.
   - Кэш банка — тот же JSON (`toJson`). Старый кэш без новых ключей читается со значениями по умолчанию.
   - Тесты: `question_bank_remote_data_source_test`, `question_bank_repository_impl_test` — новые поля, старый кэш, незнакомый `type` и `kind`.
4. **`modules/case_data`:**
   - В sealed `AnswerValue` ([question_answer.dart](../../../modules/case_data/lib/domain/entities/question_answer.dart)) появляются:
     - `FieldsAnswerValue(Map<String, String?>)`;
     - `FollowUpAnswerValue(status: String, period: YearPeriod?)`.
   - `TurnInputMapper._answer` получает две ветки switch. `AnswerDto.value` остаётся `Object?`; `YearPeriod` уходит через `toJson`.
   - Комментарий «ПДн нет» уточняется: у `fields` ПДн есть.
   - Тест маппера: `{name, address: null}`, `{status: yes, period}`, `{status: no, period: null}`.
5. **Кит `modules/ui_kit` — `QuestionCard`:**
   - **Оболочка:** номер и вопрос, подсказка, тело, строка ошибки `errorText` (граница карточки error — как у полей кита), «Не знаю».
   - **Тела** — отдельные приватные виджеты:
     - `_OptionsBody` — `single`/`multi`. Исключающий вариант в `multi` отделён от остальных, как в макете. Под выбранным вариантом с индексом `followUpIndex` вставляется `followUp: Widget?`.
     - `_FieldsBody` — `AppTextField` по `QuestionCardField(label, hint, value, maxLength, errorText?)`. При «Не знаю» поля выключены и пусты.
   - **Раскрытие:** публичный `QuestionYearPeriodField` — `FollowUpBlock` «Период», два `AppTextField` «С года» и «По год», числовые, 4 цифры, hint «ГГГГ». Поле контролируемое: текст приходит снаружи, наружу уходит `onChanged`. Контроллеры живут внутри, как у остальных полей кита.
   - **Вид:** в `QuestionCardKind` добавляется `fields`. «Не знаю» у `fields` — переключатель: повторное нажатие снимает, по макету с отметкой check.
   - **«Не знаю» у `multi`:** варианты выключены (не только приглушены), пока «Не знаю» не снято. По макету это поведение только для `multi` с исключающим вариантом — флагом `disableOptionsWhenUnknown`; у остальных видов прежнее поведение (D53), чтобы не менять S7 сверх задачи.
   - Строки — новые ключи `kit*` в `app_ru.arb`.
   - Галерея: `gallery/sections/patterns_section.dart` — 3 вида × пусто / заполнено / «не знаю» / ошибка.
   - Тесты: `test/patterns/patterns_test.dart` — нажатия, выключение полей, ошибка. Golden-снимки в `patterns_golden_test.dart`, светлая тема (D48).
6. **`modules/turn` — домен S7:**
   - **`AnswerChoice`:**
     - `fieldValues: Map<String, String>`, по умолчанию `{}`;
     - `period: AnswerPeriodDraft?` — `{from: String, to: String}`, сырой ввод, чтобы черновик хранил недописанное;
     - `isAnswered` учитывает вид.
     
     JSON обратно совместим (`@JsonKey(defaultValue: …)`).
   - **Валидатор выбора** `AnswerChoiceValidator` в `domain`, чистый, возвращает `QuestionAnswerError?`:
     - `notAnswered`;
     - `periodMissing` — «Да» без периода;
     - `periodInvalid` — не 4 цифры, позже текущего года или `from > to`;
     - `requiredFieldEmpty`;
     - `nothingSelected` — `multi` с исключающим вариантом, ничего не отмечено.
     
     Текущий год — через `Clock` из `common_base`, если он есть; иначе параметр.
   - **`LoadQuestionRoundUseCase._fits`:** у `fields` подходят только ключи из `question.fields`. У `follow_up` период допустим только при `values = {on_value}`. Исключающий вариант не сочетается с другими. Чужая форма — черновик по этому вопросу отбрасывается.
   - **`SubmitAnswersUseCase._value`:**
     - `fields` → `FieldsAnswerValue` по всем ключам, пустое → `null`; «Не знаю» → `NullAnswerValue`;
     - `follow_up` → `FollowUpAnswerValue`: при «Да» период парсится, иначе `null`; «Не знаю» → `status: unknown`, без `NullAnswerValue` (по анализу «Не знаю» здесь значимо);
     - `multi` с исключающим вариантом → `[]`, если отмечен он; «Не знаю» → как сейчас.
     
     Перед отправкой — валидатор. Невалидный выбор — `ArgumentError`, как сейчас для неотвеченного.
   - Тесты: `load_question_round_use_case_test`, `submit_answers_use_case_test`, валидатор — на каждую ошибку и границы года.
7. **`modules/turn` — блок и экран S7:**
   - **События** `questions_event.dart`:
     - `QuestionFieldChanged(questionId, key, text)`;
     - `QuestionPeriodChanged(questionId, from, to)`.
     
     `QuestionMultiToggled` учитывает `exclusive`: отметка исключающего снимает остальные и наоборот. `QuestionSingleSelected` со сменой «Да» на другое стирает период. `QuestionUnknownTapped` у `fields` очищает поля; повторное нажатие снимает «Не знаю».
   - **`QuestionsState`:**
     - `showErrors: bool` — включается первым нажатием «Продолжить»;
     - `errors: Map<String, QuestionAnswerError>` — геттер через валидатор;
     - `canSubmit` больше не блокирует по ответам — только `phase` и `isSubmitting`.
   - **Отправка:** `QuestionsSubmitTapped` при ошибках ставит `showErrors` и шлёт команду `QuestionsScrollToCommand(questionId)`; без ошибок — как сейчас.
   - **Черновик:** сохраняется на каждое изменение, как сейчас. Для текста — с debounce, если сейчас его нет; смотреть `questions_bloc.dart`.
   - **`questions_view.dart`:**
     - `_QuestionItem` маппит `Question` → вид карточки, `followUp`, `fields`, `errorText` (ошибка → ARB);
     - прокрутка к карточке — по `GlobalKey` на id.
   - Тесты:
     - `test/presentation/questions/bloc` — каждое новое событие, взаимоисключения, «Да» → «Нет» стирает период, ошибки после «Продолжить»;
     - `questions_view_test` — состояния новых карточек, прокрутка к ошибке;
     - `questions_golden_test` — раунд с тремя видами и состояние с ошибками;
     - правка существующих тестов, завязанных на неактивную «Продолжить».
8. **Тексты.** В `packages/common_base/lib/localization/app_ru.arb`:
   - подписи «Название», «Адрес», hint, «Период», «С года», «По год», «ГГГГ»;
   - ошибки — «Выберите ответ», «Укажите период или выберите „Не знаю“», «Отметьте вариант или „Ничего из этого“»;
   - черновики ⏳ К6 — пустое название, неверный год.
   
   Формулировки вопросов и вариантов приходят из банка, не из ARB. После правки — регенерация локализации.
9. **Mockoon** `mockoon/alimentgo_mock.json`:
   - `/question-bank`: семь вопросов. Тексты клиента; q5_13 — полный список правила 10 и `{value: none, label: "Ничего из этого", exclusive: true}`; у q5_9 и q5_10 — `follow_up {on_value: yes, type: year_period}`. Версия банка поднимается, чтобы кэш перечитался.
   - `POST /turns`: правило по слову `group2` → `mock-need-info-g2`.
   - `GET` хода:
     - `mock-need-info-g2` — processing×3, затем `need_info` раунда 1;
     - ответы на него → `mock-need-info-g2-2` — раунд 2;
     - ответы на раунд 2 → `mock-ready`.
   - Описание сценария — в `documentation` роута и в `mockoon/docs/install.md`, если там перечислены слова.
10. **Документы:**
    - `docs/design-documentation.md`, строка S7 — три вида, «Продолжить» активна всегда, тексты ошибок, черновики;
    - `docs/design.md` — `QuestionCard` и `QuestionYearPeriodField`;
    - `docs/open-questions.md` — новый Q со ссылкой на `.workflow/tasks/AG-0027/docs/questions-client.md` (К1–К6) и ⏳ бэкенду: схемы, ПДн в ответе, правило `clarifications`;
    - Q55 — пометить (5)–(8) как закрытые с оговорками;
    - `CLAUDE.md` — строка AG-0027 в перечне задач.

## Затрагиваемые модули и файлы
- `docs/api/openapi.yaml`, `docs/architecture.md` §7.2–7.4, §7.7, `docs/decisions.md` (D66), `docs/design-documentation.md`, `docs/design.md`, `docs/open-questions.md`, `CLAUDE.md`
- `modules/alimony_core/lib/models/year_period.dart`, `alimony_core.dart`, тест
- `modules/reference/lib/domain/entities/question.dart`, `lib/data/dto/question_bank_response.dart` (+ `.g.dart`), тесты
- `modules/case_data/lib/domain/entities/question_answer.dart`, `lib/data/mapper/turn_input_mapper.dart`, тест маппера
- `modules/ui_kit/lib/cards/question_card.dart`, новый `QuestionYearPeriodField` (`lib/cards/` или `lib/inputs/`), `ui_kit.dart`, `gallery/sections/patterns_section.dart`, `test/patterns/*` и goldens
- `modules/turn/lib/domain/entities/answer_choice.dart` (+ `.g.dart`), новый `domain/…/answer_choice_validator.dart`, `domain/usecases/load_question_round_use_case.dart`, `submit_answers_use_case.dart`, `presentation/questions/bloc/*`, `presentation/questions/questions_view.dart`, тесты и goldens
- `packages/common_base/lib/localization/app_ru.arb` (+ generated)
- `mockoon/alimentgo_mock.json`

## Вне scope
- `TurnValidator`, `Pseudonymizer`, `PromptBuilder` в Dart и харнесс: их нет в коде, это зона бэкенда. Правила — только в документах.
- Поля `DebtorProfile` в ядре и чтение новых полей из дела: приложение их не показывает.
- Реквизиты аренды и адрес имущества в другом регионе — поля S9 при подготовке документа (ответ 8), отдельная задача.
- Группа 4 вопросов (ответ 14) и экран «Блоки» (Q58).
- Проверка «долг < 10 тыс.» кодом вместо пункта списка — ждём К2.
- Вариант «по сегодняшний день» у периода (К3) и «Не знаю» у вида пенсии (К5).
- Q56: снимок анкеты и ответы S7.

## Риски и запасные варианты
- **Клиент меняет id, варианты или период (К1–К5).** Варианты и тексты — в банке и моке, не в коде; код зависит только от `type`, `fields`, `follow_up`, `exclusive`. Смена «период годами» на другой вид — новый `follow_up.type`, незнакомый показывается как обычный `single`.
- **Бэкенд не примет форму `AnswerValue` или ПДн в ответе.** Запасной вариант — работодатель уходит полем S9 (`MissingField`), а не вопросом S7. Карточка `fields` в ките остаётся.
- **«Продолжить» активна всегда — меняется поведение существующих карточек.** Проверить все тесты S7 и golden-снимки. Если дизайнер против — флаг в состоянии вернуть нельзя дёшево, поэтому сверить с макетом до разработки (в макете ошибка «Выберите ответ» есть).
- **`QuestionCard` разрастается.** Тела держать приватными виджетами по видам, оболочку — без switch по видам внутри `build` дальше выбора тела.
- **Текстовые поля в черновике** — частая запись в SecureStorage. Debounce в блоке или запись по `onEditingComplete` / смене фокуса.
- **Старый черновик и старый кэш банка.** Покрываются тестами `_fits` и разбора кэша без новых ключей.
- **Golden-снимки auth и ui_kit уже падают** (дрейф рендеринга, не задача). Новые снимки генерировать только для своих тестов (`--update-goldens` по файлу), чужие не трогать.

## Критерии готовности
- **Анкета** `employment = official`, `drives_car = yes`, ситуация со словом `group2` → S7 раунда 1 показывает:
  - работодатель — два поля;
  - больничные и вычеты — «Да» раскрывает период;
  - исключения — список правила 10 и «Ничего из этого».
- **Поведение карточек:**
  - взаимоисключения и «Не знаю» — по анализу;
  - «Да» → «Нет» стирает период;
  - ошибки появляются только после «Продолжить», прокрутка к первой ошибке.
- **Тело `POST /turns`:** `{name, address: null}`, `{status: "yes", period: {from_year, to_year}}`, `[]` для «Ничего из этого», `null` для «Не знаю» у `fields` и `multi`, `{status: "unknown", period: null}` у раскрытия.
- **Черновик S7** восстанавливает поля, период и отметки после перезапуска. Черновик и кэш банка старого формата экран не ломают.
- **Незнакомый `type` или `follow_up.type`** — карточка как сейчас для неподдерживаемого вопроса, без падения.
- **Документы:** контракт изменён отдельным коммитом, D66 записан, Q с К1–К6 заведён, строка S7 и `design.md` обновлены.
- **Тесты:** unit — `YearPeriod`, DTO и кэш банка, маппер ответов, валидатор выбора, `_fits`, `_value`, блок S7; widget — состояния новых карточек и S7; golden — 3 вида × 4 состояния в ките и S7 с ошибками (светлая тема).
- **Проверки:** `fvm dart run melos run analyze` чист, `fvm dart run melos run test` зелёный (кроме известных падающих golden-снимков auth и ui_kit, не задача).
