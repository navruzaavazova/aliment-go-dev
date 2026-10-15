# Заметки разработки — AG-0027

Ветка `feature/AG-0027`, 7 коммитов по шагам плана. Контракт — отдельным коммитом `[AG-0027] contract: …`.

## Что сделано
- **Шаг 1, контракт и docs (D66).** В `openapi.yaml`:
  - `Question.type` получил `fields`, у `Question` — необязательные `fields[]` (`QuestionField {key, label, required}`) и `follow_up` (`QuestionFollowUp {on_value, type: year_period} | null`);
  - у `QuestionOption` — `exclusive` (по умолчанию `false`);
  - новые схемы `YearPeriod {from_year, to_year}` и `FollowUpAnswer {status, period}`;
  - `AnswerValue` получил объект `fields` (`x-pii: true`) и `FollowUpAnswer`;
  - `debtor_profile`: `pension_kind`, `sick_leave`, `tax_deductions`, `rents_out`, `property_other_region`, `license_exceptions` — все `x-pii: false`;
  - у `clarifications` ответ `fields` пишется как `answer: null`.

  Architecture: §7.2 — формы полей, §7.3 — что уходит в модель, §7.4 — таблица q5_7…q5_13, §7.7 — правило «`status` ≠ `null`» и «вопрос из `clarifications` не задаётся повторно». Q59 (К1–К6 клиенту и вопросы бэкенду). OpenAPI-линт: 0 ошибок, 14 предупреждений, как на `staging`.
- **Шаг 2, ядро.** `YearPeriod` (`json_serializable`, snake_case), тест.
- **Шаг 3, `reference`:**
  - `Question.fields`, `Question.followUp`, `QuestionOption.exclusive`, `QuestionType.fields`, `QuestionFollowUpKind` (`yearPeriod | unknown`);
  - `QuestionType.isSupported` заменён на `Question.isAnswerable`: `fields` поддерживается только с непустым `fields`;
  - `Question.supportedFollowUp` возвращает раскрытие только у `single`, известного вида и на значение из вариантов, иначе `null`;
  - кэш без новых ключей читается со значениями по умолчанию.
- **Шаг 4, `case_data`:**
  - `FieldsAnswerValue(Map<String, String?>)` и `FollowUpAnswerValue(status, period)`;
  - `TurnInputMapper` пишет их в тело запроса;
  - `TurnMapper` разбирает их обратно из `turn.input.answers` для «Повторить» (см. отклонения).
- **Шаг 5, кит:**
  - `QuestionCard`:
    - `QuestionCardKind.fields`;
    - `QuestionCardField`;
    - `followUp` и `followUpIndex`;
    - `QuestionCardOption.isExclusive` — в конце, за разделителем;
    - `QuestionCardUnknown` — `link`, `toggle` (галка, повторное нажатие снимает, ввод выключен) или `none`;
    - `isError` и `errorText`;
    - `QuestionErrorText`.
  - Тела карточки — приватные `_OptionsBody` и `_FieldsBody`.
  - `QuestionYearPeriodField`: `FollowUpBlock` «Период», «С года» · «По год», 4 цифры.
  - `ValueTextField` — внутренний, не экспортируется: значение приходит снаружи, контроллер внутри.
  - Галерея: новая секция `QuestionCardsSection` — 3 вида × пусто, заполнено, «не знаю», ошибка.
  - Тесты `question_card_test.dart`, снимок `question_cards.png`.
- **Шаг 6, домен S7 (`turn`):**
  - `AnswerChoice.period` (`AnswerPeriodDraft` — сырой ввод) и `AnswerChoice.fieldValues` (в JSON не попадают);
  - `AnswerChoiceValidator` (чистый): `notAnswered`, `periodMissing`, `periodInvalid`, `requiredFieldEmpty`, `nothingSelected`; плюс `emptyRequiredFields` и `parsePeriod`;
  - `_fits` проверяет форму черновика по виду вопроса;
  - `_value` строит `fields`, `FollowUpAnswer` и `[]` для «Ничего из этого», перед отправкой прогоняет валидатор;
  - текущий год берётся из `AppClock`.
- **Шаг 7, блок и экран S7:**
  - события `QuestionFieldChanged` и `QuestionPeriodChanged`;
  - взаимоисключение «Ничего из этого» с вариантами;
  - «Не знаю» переключателем у полей и у `multi` с исключающим вариантом;
  - повторный выбор «Да» период не стирает, смена ответа — стирает;
  - в состоянии `showErrors`, `errors` и `visibleErrors`; `canSubmit` больше не проверяет ответы;
  - команда `QuestionsScrollToCommand`, прокрутка по `GlobalKey`;
  - черновик: нажатие пишется сразу, ввод — с задержкой 400 мс (`Debouncer`), на `close` — дописывается.
- **Шаг 8, тексты в ARB:**
  - кит: «Период», «С года», «По год», «ГГГГ»;
  - S7: «Выберите ответ», «Укажите период или выберите „Не знаю“», «Годы — четыре цифры, не позже {year}. „С года“ — не позже „По год“», «Заполните поле или нажмите „Не знаю“», «Отметьте вариант или „Ничего из этого“», «{label} · необязательно».

  Черновики помечены ⏳ Q59 К6.
- **Шаг 9, Mockoon:**
  - банк `mock-2`, семь вопросов q5_7…q5_13 с текстами клиента там, где они есть;
  - список исключений правила 10 — дословно, плюс «Ничего из этого» с `exclusive`;
  - `group2` в `message` → `mock-need-info-g2` (q5_7, q5_9, q5_10, q5_13);
  - ответы (первый — q5_7) → `mock-need-info-g2-2` (q5_8, q5_11, q5_12) → `mock-ready`;
  - сценарии описаны в `docs/install.md`.
- **Шаг 10, документы:**
  - строка S7 в `design-documentation.md`;
  - `QuestionCard` и `QuestionYearPeriodField` в `design.md`;
  - Q55 (5)–(8) закрыты с оговорками;
  - решения разработки дописаны в D66;
  - строка AG-0027 в `CLAUDE.md`.

## Отклонения от плана
| Пункт плана | Что сделано вместо | Почему |
|---|---|---|
| Черновик S7 целиком в `LocalStorage` (план не трогал хранилище) | Значения полей `fields` — отдельным ключом `turn_answer_fields` в `SecureStorage` (`{turn_id, choices, sent}`). Варианты и период — по-прежнему в `LocalStorage`. Очередь записей статическая, как у S5. `TurnLocalReset` стирает оба ключа | Название и адрес работодателя — ПДн. Черновик S7 был в `LocalStorage` с обоснованием «ПДн нет». Решение пользователя |
| Обратный разбор ответов в плане не упоминался | `TurnMapper._objectAnswerValue` поднимает `{status, period}` и объект `fields`. `Period` (`from`) по-прежнему не поднимается | Иначе ход с новыми ответами после `failed` становился бы `UnsupportedTurnInput` и «Повторить» его не повторил бы |
| «Не знаю» у раскрытия: план предполагал ссылку и `status: unknown` | По макету «Не знаю» — радио-строка (вариант `unknown` банка), ссылки нет (`QuestionCardUnknown.none`). Черновик со ссылочным «Не знаю» у такого вопроса отбрасывается | Макет AG-0027, решение пользователя |
| Ошибка пустого названия — по ключу | Один общий текст «Заполните поле или нажмите „Не знаю“» под пустым обязательным полем | В макете — «Укажите адрес…», но обязательность приходит из банка, а текст по ключу привязал бы экран к ключам. Решение пользователя |
| `Clock` из `common_base` | `AppClock` из `core_contracts` (`SystemAppClock` в DI) | Такой уже есть, у `plan` тоже; свой `Clock` в `turn` был бы третьим дублем |
| Галерея и снимки в `patterns_section.dart` и `patterns_golden_test.dart` | Отдельная секция `QuestionCardsSection` и `question_card_golden_test.dart` | Не пересоздавать три снимка `PatternsSection` (light, dark, textScale). Образец — `SubmissionCardsSection` (AG-0023) |
| `disableOptionsWhenUnknown` флагом | Режим `QuestionCardUnknown.toggle`: переключатель и выключенный ввод — одно поведение | Меньше флагов; в макете так у полей и у «Ничего из этого» |
| Подсказки полей (hint) в ARB | У полей карточки подсказок нет | Подписи полей приходят из банка, подсказок в контракте нет. Подсказки «ООО «Ромашка»» и «Город, улица, дом» есть только в галерее |
| — | Тест навигации «Назад с S7» прокручивает кадры (`frames`) вместо `pumpAndSettle` | У всегда активной «Продолжить» (`primaryGlow`) бесконечное свечение, `pumpAndSettle` не завершается |

## Ключевые решения
- **`AnswerChoice` плоский.** `fieldValues` помечено `includeToJson/FromJson: false`, ключ `isUnknown` остался в camelCase. Черновик D53 читается без миграции, есть тест на старый JSON.
- **Главный — черновик в `LocalStorage`.** Нет его или он другого хода — поля из `SecureStorage` не поднимаются и стираются. Метка установки, как у S5, не нужна: после переустановки черновика в `LocalStorage` нет. Ошибки чтения и записи полей пишутся в лог только типом (`error.runtimeType`): `FormatException` несёт обрывок значения.
- **Память об отправке (`sentChoices`)** хранит поля тоже, иначе после перезапуска тот же выбор получил бы новый ключ идемпотентности.
- **Ошибки считаются геттером** `QuestionsState.errors` от `currentYear` в состоянии, год ставится при создании блока. Видимые ошибки — только после первого «Продолжить», дальше пересчитываются сами.
- **Где строка ошибки:** у периода — под полями внутри `QuestionYearPeriodField`, у полей — под самим полем, у остальных — под вариантами (`errorText` карточки). Граница error у карточки при любой ошибке.
- **Год как `String` в плейсхолдере** ARB: `int` с `decimalPattern` дал бы «2 026».
- **Пределы длины** `name` ≤ 200 и `address` ≤ 300 — словарь по ключу на экране, ввод режет `CodePointLengthFormatter`. Отмечено в D66 как кандидат в контракт.
- **Тексты клиента:** «Уходил ли должник на больничный?», «Получал ли должник налоговые вычеты?», виды пенсии, список правила 10 (с его пунктуацией, правлены только пробелы). Остальные формулировки — черновики ⏳ Q59 К6.

## Затронутые файлы
- Контракт и docs: `docs/api/openapi.yaml`, `docs/architecture.md`, `docs/decisions.md` (D66), `docs/open-questions.md` (Q55, Q59), `docs/design-documentation.md`, `docs/design.md`, `docs/install.md`, `CLAUDE.md`
- `modules/alimony_core`: `lib/models/year_period.dart` (+ `.g.dart`), `lib/alimony_core.dart`, `test/models/year_period_test.dart`
- `modules/reference`: `lib/domain/entities/question.dart`, `lib/data/dto/question_bank_response.dart` (+ `.g.dart`), `lib/data/mapper/question_bank_mapper.dart`, тесты `test/domain/question_test.dart`, `test/data/**`, `test/support/question_bank_fixture.dart`
- `modules/case_data`: `lib/domain/entities/question_answer.dart`, `lib/data/mapper/turn_input_mapper.dart`, `lib/data/mapper/turn_mapper.dart`, `lib/data/dto/answer_dto.dart`, тесты `turn_mapper_test.dart`, `turn_repository_impl_test.dart`
- `modules/ui_kit`: `lib/cards/question_card.dart`, `lib/cards/question_year_period_field.dart`, `lib/inputs/value_text_field.dart`, `lib/ui_kit.dart`, `lib/gallery/sections/question_cards_section.dart`, `lib/gallery/ui_kit_gallery_screen.dart`, `test/patterns/question_card_test.dart`, `test/patterns/question_card_golden_test.dart`, `test/patterns/goldens/question_cards.png`
- `modules/turn`:
  - `pubspec.yaml` (+ `alimony_core`);
  - сущности: `lib/domain/entities/answer_choice.dart` (+ `.g.dart`), `answers_draft.dart`;
  - домен: `lib/domain/services/answer_choice_validator.dart`, `lib/domain/usecases/load_question_round_use_case.dart`, `submit_answers_use_case.dart`;
  - данные: `lib/data/repository/answers_draft_repository_impl.dart`, `lib/data/storage/turn_storage_key.dart`, `lib/data/service/turn_local_reset.dart`;
  - DI: `lib/di/questions_di_module.dart`;
  - экран: `lib/presentation/questions/bloc/*`, `lib/presentation/questions/questions_view.dart`;
  - тесты: `test/**`; снимки `questions_empty.png` (обновлён), `questions_group2.png`, `questions_group2_errors.png` (новые).
- `modules/navigation/test/routes/questions_flow_test.dart`
- `lib/di/core_di_module.dart` — `TurnLocalReset` получает `SecureStorage`
- `packages/common_base/lib/localization/app_ru.arb` (+ сгенерированные файлы)
- `mockoon/alimentgo_mock.json`

## Проверка
- `fvm dart run melos run analyze` — чисто: analyzer, dcl, bloc_lint, l10n, правило кита.
- `fvm dart run melos run test`:

  | Пакет | Пройдено | Упало |
  |---|---|---|
  | `alimony_core` | 94 | — |
  | `case_data` | 120 | — |
  | `common_base` | 95 | — |
  | `core_contracts` | 30 | — |
  | `debug_service` | 76 | — |
  | `documents` | 108 | — |
  | `intake` | 647 | — |
  | `network` | 75 | — |
  | `plan` | 134 | — |
  | `reference` | 45 | — |
  | `situation` | 115 | — |
  | `submissions` | 61 | — |
  | `tokens` | 35 | — |
  | `turn` | 165 | — |
  | `navigation` | 85 | — (после исправления теста) |
  | приложение | 49 | — |
  | `auth` | 271 | 27 |
  | `ui_kit` | 340 | 16 |

  Упавшие в `auth` и `ui_kit` — те же снимки, что падают на `staging` (дрейф рендеринга, не задача). Новых падений нет, сверено прогоном `ui_kit` на `staging`.
- **Снимки обновлены осознанно:**
  - `turn/questions_empty.png` — изменилась только «Продолжить», она теперь активна (isolatedDiff проверен);
  - новые: `ui_kit/question_cards.png`, `turn/questions_group2.png`, `turn/questions_group2_errors.png` — сверены глазами с макетом AG-0027.
- **На устройстве — НЕ ПРОГОНЯЛОСЬ.** Ни `FLAVOR=dev` против Mockoon, ни сценарий `group2`. Для тестировщика это блокер. Отдельно стоит проверить:
  - восстановление черновика с полями после убийства приложения (keychain и `SecureStorage` на iOS и Android);
  - прокрутку к ошибке, когда открыта клавиатура.
- **Харнесс не запускался.** Задача меняет контракт хода (`AnswerValue`, банк), но `TurnValidator`, `Pseudonymizer` и `PromptBuilder` в коде нет — они на бэкенде, а ключа модели нет (Q1).

## Ревьюверу смотреть особо
- **`AnswersDraftRepositoryImpl`** — два хранилища и статическая очередь `_exclusive`. Проверить согласованность: что будет, если запись в `LocalStorage` прошла, а в `SecureStorage` нет (сейчас — поля потеряются, выбор останется), и ветку «нет черновика → стереть поля» при каждом `read`.
- **`LoadQuestionRoundUseCase._fits`** — все комбинации старого и чужого черновика: ссылочное «Не знаю» у раскрытия, период не под `on_value`, исключающий вариант вместе с другими.
- **`TurnMapper._objectAnswerValue`** — эвристика «объект `fields` vs `Period`» по ключу `from`. Если в банке появится поле с ключом `from`, разбор сломается.
- **`QuestionsBloc._onSingleSelected`** — повторное нажатие того же варианта теперь ничего не делает (раньше эмитился тот же выбор и шла запись черновика).
- **«Продолжить» активна всегда** — поведение поменялось и для старых `single` и `multi` (D66). Дизайнеру на сверку: в макете AG-0027 это видно только у новых карточек.
- **`ValueTextField.didUpdateWidget`** при внешнем изменении ставит курсор в конец. При быстром вводе с задержкой черновика это не должно перебивать курсор: значение блока совпадает с текстом контроллера. Стоит глянуть на устройстве.

## Известные ограничения / TODO
- ⏳ Q59:
  - К1 — номера вопросов временные;
  - К2 — «долг < 10 тыс.» и «не управляет ТС» в списке, поведение ИИ при «Не знаю»;
  - К3 — один год и «по сегодня»;
  - К4 — хватит ли одного названия работодателя;
  - К5 — «Не знаю» у вида пенсии (сейчас нет: «Не знаю» ссылкой уходит `null`);
  - К6 — черновые тексты.
- ⏳ Бэкенду (Q59):
  - схемы `Question`, `AnswerValue` и поля `debtor_profile`;
  - ответ `fields` с ПДн пишется только в `debtor.employer`, в `clarifications` — `answer: null`;
  - правило валидатора «вопрос из `clarifications` не задаётся повторно»: без него «Не знаю» у работодателя или у `multi` модель спросит снова.
- **Пределы длины полей** живут на экране по ключам банка — перенести в `QuestionField` контракта (`max_length`).
- **Вне scope** по плану: реквизиты аренды и адрес имущества в другом регионе (поля S9), группа 4, Q56.
