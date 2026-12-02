# Заметки разработки — AG-0054

Часть 1 плана (шаги 1–8): контракт, ядро, материалы, моки, домен S7/S8, доки. Часть 2 — экраны S7/S8/S4.5b — после
`01b-design.md`, этот файл дополнится. Ветка `feature/AG-0054`, коммиты `17c638e`…`6cef6fb`, не запушено.

## Что сделано
- **Шаг 1 — контракт v0.2** (`17c638e`, отдельным коммитом). Что изменилось:
  - `question`: `ask_when: on_demand`; исключение `show_if` для вопроса `on_demand`, которого нет в ходе и в `facts`;
    коды `notes`, которые читает только приложение;
  - `plan`: `PlanStep.ask`, `PlanStep.not_before`, `Deadline.kind: months`, `from: arrest_imposed | appraisal_done |
    ruling_received`; у `refusal` — описание «от получения копии»;
  - `facts`: `blocks.uk_157.outcome` вместо `sentenced`, `punishment` + `unknown`; у `arrest_sale` — `arrest_imposed`,
    `appraisal_done`, `auction_transferred`; у `koap_5_35_1` — `ruling_received`. Все новые поля — `x-pii: false`;
  - `turn_request`: в ходе по кнопке скрытые вопросы уходят `null`;
  - формат векторов: входы `*_at` для новых якорей;
  - `VERSION` и `appContractVersion` — `0.2`, модели `alimony_core`, D89.
- **Шаг 2 — ядро** (`d9d897f`):
  - `WorkingDayCalendar.addMonths` по ст. 16 ФЗ-229 (⏳ Q103);
  - `DeadlineAnchors` вместо `lastReplyAt`, `months` в `DeadlineResolver`;
  - 12 новых векторов, в том числе 3.2 чек-листа (16.11 → 03.12), 157 УК, КоАП от копии, месяц от ареста (с переносом
    и концом месяца), 20 рабочих дней от оценки.
- **Шаг 3 — якоря в `case_data`** (`b22b6e8`). `PlanLastReply` заменён на `CaseDeadlineAnchors` с четырьмя датами.
  S3 (`CaseHubBuilder`) теперь тоже считает сроки с якорями и учитывает ходатайство на прошедший срок, как S8 (D83).
- **Шаг 4 — материалы** (`7dfdc16`):
  - `rules/v3` = v2 + слой «Ответы 27.11», парами с нашими вопросами 24.11; [ФОРМАТ] под вопросы по кнопке,
    `not_before`, `months`, прокуратуру без таймера и коды плашек;
  - `question_bank/v5.json`: `q16_7` вместо `q16_4`, опросник `q12_7`–`q12_9`, `q12_5` — в опроснике, `q12_3` под
    `q12_9`, `q15_3`, `notes` 27.11;
  - каталог мока v5: жалобы «Ареста» по уровням, жалобы по УПК, адресаты прокуратуры и Минюста;
  - Mockoon и Docker на банке v5, пакет клиента 27.11 — в `docs/client/`.
- **Шаг 6 — S7** (`02a7747`):
  - `Question.onDemand`;
  - `BlockQuestionsTarget.ask` и `BlockQuestionRules.askSet` — вопросы отметки и все зависимые от них, отвеченные —
    заново;
  - вход в блок и «Пройти заново» — без `on_demand`;
  - исключение `show_if` (`onDemandIds` в раунде и в состоянии S7);
  - `SubmitAnswersParams.cleared` — скрытые вопросы отметки уходят `null`;
  - роут S7 и `PlanRouter.openBlock(ask:)`.
- **Шаг 7 — S8, домен** (`18a46c0`):
  - `PlanStepItem.ask` (`PlanStepAsk`) и событие `PlanStepAskTapped` → `PlanOpenBlockCommand(ask:)`;
  - `not_before`: пока дата не прошла, первой плашкой шага идёт `not_expired_yet`;
  - `PlanSubmitHint` стал классом: ОСП, «Не возбуждено» (6 рабочих дней), суд, текст блока. Над прокуратурой,
    ФНС и `other` подсказки нет;
  - `overdue_motion` — последней плашкой при прошедшем сроке иска;
  - `PlanBlocks.ownNoteOf` — поиск кода только в своём блоке.
- **Шаг 5 — моки** (`200f8e7`):
  - 5.35.1: Путь А / Б, цепочка жалоб и «Получил определение» (`ask: [q15_3]`), «Должник привлечён» вместо `q17_1`;
  - 157 УК: «Отметьте, что пришло» (`ask: [q16_7]`) и семь ходов по исходам;
  - «Арест»: опросник (`ask: [q12_7]`) и четыре хода по ответам;
  - «Розыск», «Расчёт», «Контроль»: прокуратура и Минюст отдельным шагом без таймера; ст. 117 СК;
  - счётчики на S2, S3 и S10 пересчитаны;
  - новое демо-дело `blk-arrest-no-appraisal`;
  - `docs/install.md`.
- **Шаг 8 — доки** (`6cef6fb`):
  - D89 целиком, со списком «Для бэкенда»;
  - Q85–Q95 → ✅, новые Q99–Q103, пополнен Q72;
  - `architecture.md` §6 и §7, `CLAUDE.md`.
- **Исправление** (`6505f91`): в `navigation` добавлена зависимость `collection 1.19.1` и импорт в `app_router.dart`.
  Сгенерированные аргументы роута со списком (`ask`) используют `ListEquality`. `dart analyze` этого не ловил:
  `.gr.dart` исключён из анализа. Падало только при компиляции тестов.

## Отклонения от плана
| Пункт плана | Что сделано вместо | Почему |
|---|---|---|
| Порядок: шаг 5 (моки) перед шагами 6–7 | Шаги 6–7 сделаны раньше, шаг 5 — после | Домен строится от контракта; моки удобнее править, когда понятно, что экран из них читает |
| Шаг 5: «мок проходит `contract_test` v0.2» | `contract_test` моки не проверяет (D88). Моки проверены разово живым Mockoon CLI 9.9.0 и схемами контракта — `docs/mock-check/` | Согласовано в начале разработки |
| Шаг 5: новые демо-дела «нет ареста», «нет оценки», «нет торгов» | Одно новое дело — `blk-arrest-no-appraisal` | Мок не сохраняет ответы отметки в `facts`. Дата для плашки «срок не истёк» есть только в фактах демо-дела, поэтому одного дела хватает, чтобы показать плашку. Остальные ветки достижимы ходами |
| Часть 1 «без UI» | Строка ARB `planSubmitHintNotOpened` (наш текст, ⏳ Q72) и минимальная отрисовка новых видов подсказки в `plan_view.dart` (`InfoBanner`, как у ОСП) | Без этого не собиралось: исчерпывающий `switch` по `PlanSubmitHint` |
| Шаг 7: плашка `not_before` как отдельное поле шага | Плашка идёт первой в `PlanStepItem.notes` | Существующий UI плашек показывает её на устройстве уже сейчас; если 01b решит иначе — поправим в части 2 |
| — | `CaseHubBuilder`: ходатайство на прошедший срок теперь в счёте S3 | После якорей S3 знает дату ответа. Без этой правки счётчики S3 и S8 разошлись бы (D83 — «общая с S3») |
| — | Описание D89 «Получил определение» — вопрос `q15_3` по кнопке, а не правка подачи | Решение 4 плана; пересмотр решения анализа записан в D89 |

## Ключевые решения
- **Порядок вопросов в банке — порядок на S7.** «Арест» в v5 переставлен: `q12_1`, `q12_2`, `q12_7`, `q12_8`, `q12_5`,
  `q12_9`, `q12_3`, `q12_4`, `q12_6`. Так вход в блок и опросник показываются в нужном порядке без сортировки в коде.
- **`askSet` транзитивен.** Отметка `q12_7` тянет `q12_3` и `q12_4` (они `in_block`), потому что их цепочка `show_if`
  ведёт к `q12_7`. Набор «Ареста» — ровно 6 вопросов, это лимит хода блока. Тест на реальном банке v5
  (`bank_v5_ask_test.dart`) поймает рост набора.
- **Исключение `show_if`** — параметр `onDemandIds` в `BlockQuestionRules.visibleQuestions`. Целевой вопрос
  `on_demand`, которого нет ни в ходе, ни в `facts`, — условие не проверяется. Целевой `in_block` без ответа —
  зависимый по-прежнему скрыт.
- **У отметки свой черновик**: `block-ask:{case}:{block}:{ids}`. Не смешивается с входом в блок. Выбор берётся из
  `facts`, поверх — черновик.
- **Подсказка ОСП в группе одна**, какой бы ни был её вариант (`_slotOf`). «Не возбуждено» распознаётся по статусу
  дела и документу, который не жалоба (`complaint_*` — тот же признак, что у «Сначала подать жалобы»). В ветке
  «срок истёк» — жалобы, там 13 дней.
- **Коды только для приложения** (`submit_hint`, `not_expired_yet`, `overdue_motion`) ищутся строго в своём блоке
  (`ownNoteOf`). Общий `noteOf` ищет и во всём банке — тогда «Розыск» подхватил бы подсказку 157 УК.
- **Месяцы** — ст. 16 ФЗ-229 до ответа на Q103: то же число; нет числа — последний день месяца; нерабочий —
  следующий рабочий. Ожидания векторов посчитаны независимо, по JSON календаря.
- **Моки правились скриптом**: шаблоны Handlebars заменяются метками, правится JSON, метки возвращаются. uuid новых
  роутов — uuid5, как у остальных. Формат файла (`indent=2`, без экранирования) сохранён — дифф только по делу.

## Затронутые файлы
- `contract/`: `question`, `plan`, `facts`, `turn_request` схемы; `vectors/deadlines.schema.json`, `vectors/deadlines.json`,
  `VERSION`; `lib/config/contract_config.dart`.
- `modules/alimony_core`:
  - модели: `enums/deadline_kind.dart`, `enums/deadline_from.dart`, `plan/plan_step.dart` (+ `.g.dart`);
  - домен: `working_day_calendar.dart`, `deadline_resolver.dart`, новый `deadline_anchors.dart`;
  - тесты: календарь, резолвер, векторы.
- `modules/case_data`: новый `domain/case_deadline_anchors.dart`, экспорт, тест.
- `modules/cases`: `domain/case_hub_builder.dart`, тест, `test/support/cases_fixture.dart`.
- `modules/reference`: `question.dart`, `question_bank_mapper.dart`, `question_bank_response.dart`, новый
  `question_bank_v5_test.dart`.
- `modules/turn`:
  - домен: `questions_target.dart`, `question_round_outcome.dart`, `block_question_rules.dart`,
    `load_question_round_use_case.dart`, `submit_answers_use_case.dart`;
  - S7: `questions_bloc.dart`, `questions_state.dart`;
  - тесты и `block_fixture.dart`, новый `bank_v5_ask_test.dart`.
- `modules/plan`:
  - домен: `plan_grouping.dart`, `plan_blocks.dart`, `plan_block_section.dart`, `plan_screen_data.dart`;
    `plan_last_reply.dart` удалён; `load_plan_use_case.dart`;
  - S8: `bloc/*`, `router/plan_router.dart`, `plan_view.dart` (подсказка);
  - тесты: новый `plan_step_ask_test.dart`, `plan_admin_claim_test.dart`, `plan_bloc_test.dart`, `plan_harness.dart`,
    `plan_fixture.dart`.
- `modules/navigation`: `block_questions_screen_wrapper.dart`, `plan_router_impl.dart`, `app_router.dart`
  (+ `.gr.dart`), `pubspec.yaml`.
- `modules/intake/…/submission_form_bloc.dart`, `modules/documents/…/document_state.dart` — ветка `months` в
  исчерпывающих `switch`.
- `packages/common_base`: `app_ru.arb` (`planSubmitHintNotOpened`) и сгенерированная локализация.
- Материалы: `rules/v3/special_blocks.md`, `rules/README.md`, `question_bank/v5.json`, `question_bank/README.md`,
  `docs/client/` (три файла 27.11 и README).
- Моки и сборка: `mockoon/alimentgo_mock.json`, `mockoon/Dockerfile`, `.dockerignore`.
- Доки: `docs/decisions.md` (D89), `docs/open-questions.md`, `docs/architecture.md`, `docs/install.md`, `CLAUDE.md`.

## Проверка
- **analyze.** `fvm dart run melos run analyze` — чисто: analyzer, dart_code_linter, bloc_lint, l10n, кит.
  Метрики `dart_code_linter` по новому коду без новых предупреждений; число параметров у `CaseHubBuilder.build` и
  `_digest` было и до задачи.
- **test.** `fvm dart run melos run test`:
  - зелёные: `alimony_core` 225, `contract_test` 42, `case_data` 246, `cases` 245, `reference` 90, `turn` 256,
    `plan` 418, `navigation` 129, `intake` 823, остальные пакеты;
  - приложение (`fvm flutter test`) — 49;
  - **падают голдены `auth` (27) и `ui_kit` (19)** — дрейф рендеринга, был и до задачи, по договорённости не трогаем.
    Из-за них цепочка `melos run test` обрывается до тестов приложения, поэтому `fvm flutter test` запускался
    отдельно.
- **Моки — живым Mockoon CLI 9.9.0** (`docs/mock-check/`):
  - все 19 тел отметок попадают в нужный ход правилами `POST turns`;
  - у 15 демо-дел план, сводка, лента и список совпадают — и в варианте «Спецблоки» (28 дел), и в списке из 13 дел
    (`MOCKOON_BLK_CASES=yes`);
  - банк v5, каталог мока, факты дел, шаги планов и ходов, ввод ходов проходят схемы контракта v0.2.
- **На устройстве: не прогонял.** Кнопки шага-отметки на S8 нет до части 2. Без UI на устройстве можно проверить:
  - подсказки о подаче: прокуратура без подсказки, текст 157 УК и «Ареста», 6 дней у «Не возбуждено»;
  - плашку «Срок ещё не истёк» на `blk-arrest-no-appraisal`;
  - отдельные шаги прокуратуры и Минюста;
  - вход в блок без вопросов опросника.

  **Для тестировщика это блокер:** приёмка по чек-листу 4.x и 5.x — после части 2.
- **Харнесс бэкенда: не запускался** — бэкенда нет (D87), модель приложение не вызывает. Контракт хода изменился
  (`PlanStep.ask`, `not_before`, новые `from` и `months` — часть `response_format`). Кейсы для прогона — в D89,
  «Для бэкенда», пункт «харнесс».

## Ревьюверу смотреть особо
- `BlockQuestionRules.visibleQuestions`: исключение `show_if` должно совпасть с правилом `TurnValidator` (D89). Это
  договор двух сторон.
- `SubmitAnswersUseCase`: `null` за скрытые вопросы отметки. Лимит хода — 6 ответов, «Арест» занимает его ровно.
- `PlanGrouping._hintsOf` и `_slotOf`: подсказки по адресату и блоку, одна подсказка ОСП на группу. Особенно ветка
  «Не возбуждено», где различие идёт по префиксу `complaint_`.
- `CaseHubBuilder`: на S3 изменилось поведение — ходатайство на прошедший срок иска теперь в счёте.
- Моки:
  - «выполнено» по 5.35.1 на `blk-koap` → «Должник привлечён» при любом ответе: мок не видит вид ответа;
  - «судимость погашена» в 157 УК — только по делу `blk-uk157-restart`: мок не читает `facts`;
  - на `blk-uk157-restart` теперь «К подаче 1» (ходатайство УФСИН), раньше было 0.
- Форматер workspace дважды менял посторонний `plan_shown_documents.dart` (и его тест). Откатывал: на `staging`
  файл не отформатирован. Это не наша правка.

## Известные ограничения / TODO
- **Часть 2, по 01b:**
  - кнопка шага-отметки на S8 и шапка S7 отметки;
  - «Дата получения ответа (копии)» на S4.5b;
  - «{N} с вручения копии» вместо `planDeadlineFromRefusal`;
  - «Срок подачи прошёл (10 рабочих дней)»;
  - относительная подпись для `months` — сейчас `null`;
  - вид плашки `not_before`, если не через `notes`;
  - ожидание без таймера «до 30 дней» — сейчас только текст шага;
  - golden- и widget-тесты новых состояний, `docs/design-documentation.md`.
- Проверка даты в опроснике «раньше подачи заявлений» не сделана. Сейчас проверяется только «не позже сегодня» —
  решить в 01b.
- Ждём клиента:
  - ⏳ Q99 — финал «Контроля», правило 4.9;
  - ⏳ Q100 — переход «Должник привлечён» → «Контроль» сделан по нашему предложению;
  - ⏳ Q101 — после отказа прокурора шага нет;
  - ⏳ Q102 — плашка до срока, даты под «Да», напоминание не делали;
  - ⏳ Q103 — «возбуждено», правило месяца;
  - ⏳ Q72 — весь наш текст.
- Не трогали:
  - `docs/backend/` — список «Для бэкенда» в D89 переносит AG-0055 часть 2;
  - постоянную проверку моков в CI — эпик роадмапа бэкенда (D88).
