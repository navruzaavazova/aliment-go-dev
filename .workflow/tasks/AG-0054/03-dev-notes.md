# Заметки разработки — AG-0054

Часть 1 плана (шаги 1–8): контракт, ядро, материалы, моки, домен S7/S8, доки — разделы ниже. Часть 2 — экраны
S7/S8/S4.5b, кит, «Мои подачи» по `01b-design.md` (шаги 9–18) — раздел «Часть 2» в конце файла. Ветка
`feature/AG-0054`, коммиты части 1 `17c638e`…`6cef6fb`, не запушено.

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

## Исправления по ревью/тестам (итерация 1)

По `04-review.md` (часть 1): исправлены 3 важных и 7 из 8 незначительных замечаний. Коммиты `8cd6a9b`…`f5494cb`.

### Важные
- **Вход в блок и «Пройти заново» учитывают в `show_if` ответы на вопросы «по кнопке» из `facts`.**
  - `LoadQuestionRoundUseCase._block` собирает ответы для `show_if` из двух частей: вопросы входа (как было) и вопросы
    `on_demand` блока. Плашка «Часть ответов уже есть» по-прежнему только по вопросам входа.
  - Тесты use case на фикстуре: «Торги — Нет» → этап торгов скрыт; «Пройти заново» после «Арест — Нет»; всё видимое
    отвечено → `BlockAllAnswered`.
  - Тесты use case на реальном банке v5: до опросника, после «Арест — Нет», порядок отметки. Тест «вход в «Арест»» из
    `bank_v5_ask_test.dart` повторял код use case — он удалён, проверка переехала сюда.
- **Исключение `show_if` уточнено.** Условие по целевому `on_demand` без ответа не проверяется, только если не скрыт
  сам целевой по своей цепочке `show_if` (рекурсивно, с ответами из `facts`).
  - `BlockQuestionRules.visibleQuestions` получает вопросы `onDemand` по id, а не их id;
    `QuestionRound` и `QuestionsState` — тоже.
  - Обновлены описание `show_if` в `contract/question.schema.json` (отдельный коммит `contract: v0.2` — версия та же,
    v0.2 не смержен), D89 вместе со списком «Для бэкенда», architecture §7.4, таблица «Ареста» в `rules/v3`.
  - Тесты правила: до опросника, «Арест — Нет», «Оценка — Нет», «Торги — Нет»/«Да».
- **Мок иска при бездействии.** В шаге «Подайте административный иск» хода `mock-block-admin-claim-inaction` и плана
  `blk-admin-claim-inaction` добавлена плашка `inaction_no_limit` («Законом не ограничен, но не затягивайте»).
  Обновлён `docs/install.md`. Проверено живым Mockoon.

### Незначительные
- **«Не возбуждено → срок истёк».** В моке у жалоб прокурору и уполномоченному текст «Срок ответа — до 30 дней,
  контроля срока нет». Адресаты общих мок-жалоб `complaint_base_mock_02/03` не менял — они используются и в других
  моках (заявлено до работы).
- **Коды только для приложения.** `submit_hint`, `not_expired_yet`, `overdue_motion` отсекаются в `steps[].warnings[]` и
  `blocks[].warnings[]` (`PlanGrouping._appOnlyCodes`). Тесты для шага и для блока.
- **«6 рабочих дней»** выбирается по `plan.algorithm == notOpened`, а не по статусу дела. Тесты:
  - план другого алгоритма при статусе «Не возбуждено» → обычная ОСП;
  - раздел блока → обычная ОСП.
- **Якорь оценки** — только при аресте «Да» (как `show_if` у `q12_8`). Тест переписан со старой датой оценки при
  «Арест — Нет»; добавлен тест «арест «Да» без даты — оценка считается». D89 и architecture §6 дополнены.
- **Тесты `not_before`.**
  - «Срок шага, бейдж, ближайший срок» — теперь на шаге со своим сроком (25.11 при «можно с» 15.12).
  - Новые: документы шага поданы → плашки нет; прежняя версия → плашки нет.
  - `submit_hint` у «Ареста».
  - В тестовом каталоге у жалобы по ст. 85 стоит шаблон: без него документ не становится «подан» (D61).
- **Устаревшие описания.** Описание `addressee` в `contract/catalog_item.schema.json` (отдельный коммит
  `contract: v0.2`) и `@planSubmitHint` в ARB (локализация перегенерирована).
- **Цель S7.** Отметка создаётся только именованным конструктором `BlockQuestionsTarget.ask`, у основного параметра
  `ask` нет — совместить с `isRestart` или `replyKey` нельзя на уровне конструкции. Роут и тесты переведены.
  Добавлен тест: часть id отметки незнакома банку → банк перезапрошен, известные вопросы показаны.

### Не исправлял
- **Коммиты `02a7747`…`200f8e7` без `collection` в навигации** — `git bisect` по ветке на них сломан. По ревью лечить
  не нужно, закроется squash-мержем.

### Проверка
- **analyze.** `fvm dart run melos run analyze` — чисто: analyzer, dart_code_linter, bloc_lint, l10n, кит.
- **test.** `fvm dart run melos run test`:
  - зелёные: `alimony_core` 225, `contract_test` 42, `case_data` 247, `cases` 245, `reference` 90, `turn` 266,
    `plan` 425, `navigation` 129, `intake` 823, остальные пакеты;
  - приложение (`fvm flutter test`) — 49;
  - падают те же голдены `auth` (27) и `ui_kit` (19) — дрейф до задачи.
- **Моки — живой Mockoon CLI 9.9.0** (`docs/mock-check/`):
  - `live_check.py` — `BAD: []`;
  - плашка `inaction_no_limit` в плане и в ходе;
  - текст «до 30 дней» в `mock-not-opened-expired` — с 4-го запроса, после стадий `processing`.
- **На устройстве: не прогонял** — как в части 1: кнопки отметки на S8 до части 2 нет.

## Исправления по ревью/тестам (итерация 2)

По повторному ревью (`04-review.md`, итерация 2): исправлены важное замечание и 3 незначительных. Коммиты
`d95c3f0`…`02a56a1`.

### Важные
- **Регрессия мока `mock-not-opened-expired`.** В трёх ответах `processing` (`received`, `analyzing`, `validating`)
  вернул `"message": "Пристав бездействует"`. В `ready` оставил `null` — текст стёрт после итога (D72).
  - Причина: при правке итерации 1 хелпер скопировал `input` из `ready` во все стадии.
  - Исправлено разовым скриптом. Тела этих трёх ответов побайтно совпадают с версией до `ca221de`; формат файла
    сохранён (проверено round-trip).
  - Как проверить: `ErasedMessageTurnInput` даётся только в `ready`, поэтому «Повторить» на S6 повторяет ход с текстом,
    а не уводит к делу (`turn_mapper.dart:36`).

### Незначительные
- **`rules/v3`, `q12_3`.** В колонке «Показывать» источник теперь указан точно: при входе — всегда (К-16 (в)), пока
  опросник не пройден; после — по п. 7 ответа 27.11. Ответ 27.11 старше 16.11: «Нет» обрывает опросник, этап торгов —
  после «Передано на торги — Да». Это колонка формата, текст клиента не трогал.
- **Тест раунда модели с цепочкой.** В `load_question_round_use_case_test.dart`, группа «need_info с block_id», —
  два теста на банке v5, `need_info` блока `arrest_sale` с `[q12_3]`:
  - до опросника — вопрос задаётся;
  - «Арест — Нет» в `facts` — `QuestionsUnavailableFailure`.

  На правиле до итерации 1 второй тест упал бы.
- **D89.** Уточнено: вариант подсказки «Не возбуждено» (6 рабочих дней) выбирается по `algorithm: not_opened` плана,
  а не по статусу дела.

### Не исправлял
- **`git bisect` на `02a7747`…`200f8e7`** — как в итерации 1: закроется squash-мержем.

### Проверка
- **analyze.** `fvm dart run melos run analyze` — чисто (exit 0).
- **test.** `turn` — 268, зелёные. Код приложения не менялся, только тест и мок, поэтому полный прогон не повторял:
  он был в итерации 1.
- **Моки — живой Mockoon CLI 9.9.0.**
  - `live_check.py` — `BAD: []`.
  - Опрос хода `mock-not-opened-expired`: три стадии `processing` с «Пристав бездействует», затем `ready` с `null`.

---

# Часть 2 — экраны по 01b (шаги 9–18)

Пакет 01b — `.workflow/design/project/tasks/AG-0054/` (`SPEC.md` v1 от 02.12), копия — `docs/design/plan-ask/`.
Коммиты `6f67761`…`cdc4a07`, не запушено. Контракт не менялся: v0.2 из части 1.

## Что сделано
- **Шаг 9 — правила вопросов блока в `case_data`** (`6f67761`).
  - `BlockQuestionRules` и `AnsweredFact` переехали из `turn` в `case_data/lib/domain/block_questions/`:
    `factValues`, `isAnsweredInFacts`, `answeredInFacts`, `visibleQuestions`, `askSet`. Зависимость
    `case_data → reference`, цикла нет.
  - `visibleQuestions` принимает выбор хода значениями (`Map<String, Set<String>>`). В `turn` — адаптер
    `selectedValues` у `Map<String, AnswerChoice>`: «Не знаю» анкеты — пустое множество.
  - В `turn` остались черновик S7 (`AnswerChoice`) и выбор из фактов — `BlockChoiceFromFacts.of`.
  - Тесты правил переехали к коду: `case_data` 247 → 271 (20 тестов правил + 4 на банке v5). В `turn` — тесты
    `BlockChoiceFromFacts` и адаптера. Ожидания не правились.
- **Шаг 10 — кит** (`e5c0807`).
  - `StepMark` (`cards/step_mark.dart`) в трёх видах: только кнопка; панель «Вы отметили» + кнопка; панель без
    кнопки. Ни ответов, ни `onTap` — не рисуется.
  - `StepCard.mark` — после `notes`, перед «Перейти к блоку».
  - `AlgIcons.hourglassTop`, секция галереи `StepMarkSection`.
  - Тесты: widget на три вида и семантику, порядок слотов `StepCard`, golden `step_mark.png`.
- **Шаг 11 — домен S8** (`b1b4b80`).
  - `PlanStepAsk.answers` — `PlanAskAnswer` (вопрос, вариант, подпись даты, дата). Считает `PlanAskAnswers.of`
    поверх `BlockQuestionRules`: набор отметки, видимые по `show_if` при фактах дела и отвеченные в них, порядок банка.
  - Вариант — без точки на конце. У варианта с раскрытием `date`, когда даты нет, — без хвоста «— …»
    (решение 03.12): «Да, получил(а) — укажите дату.» → «Да, получил(а)».
  - `PlanStepNote`: вид `notExpiredYet` и дата `until`. `PlanGrouping.build` получает `rawFacts` дела.
- **Шаг 12 — вид S8** (`3132268`).
  - Слот `mark`: «Отметить» / «Вы отметили» + «Изменить отметку». Нажатие → `PlanStepAskTapped` (часть 1). При
    `isReadOnly` (D70) — без кнопки, а без ответов слота нет.
  - Плашка `not_before` — `hourglass_top`, заголовок «Срок по закону — до {дата}».
  - Относительный срок: «{N} с вручения копии», «с наложения ареста», «с оценки», «с получения определения»,
    `months` — плюрал вместо `null`.
  - Пилюля иска: «Срок подачи прошёл ({N} рабочих дней)», N — из `deadline` шага; не рабочие дни — прежний текст.
- **Шаг 13 — S7** (`31dcf5f`). `QuestionAnswerError.dateInFuture` — «Дата не может быть позже сегодняшней»;
  `dateInvalid` — только формат, 31.02 и раньше 1900 («Дата — дд.мм.гггг»). Отправка не изменилась.
- **Шаг 14 — «Мои подачи»** (`5fbaaac`). Трек без `due_at` в состоянии «Ждём» — без полосы и меты, подпись
  «Срок ответа — {response_term}» из каталога; нет `response_term` — без подписи. Порядок «Активных» и пилюля S3
  («Ждём ответ», не просрочка) — тестами, код не менялся.
- **Шаг 15 — мок** (`a197529`). В дело по умолчанию `GET cases/{case_id}` добавлена подача
  `complaint_prosecutor_mock` (почтой 26.11) с треком `waiting` без `due_at`. Правка и удаление — по шаблону соседних
  подач; правка без ответа оставляет трек без срока, ответ — `closed`/`fulfilled`. Строка в `docs/install.md`.
- **Шаг 16 — S4.5b** (`440f806`). «Дата получения ответа (копии)», подсказки S4.5b-edit «с вручения копии».
- **Шаги 17–18 — ARB и доки** (`cdc4a07`, строки ARB — в коммитах своих шагов).
  - Пакет 01b — побайтно в `docs/design/plan-ask/` (`SPEC.md`, `screens.html`, `support.js`), строка в
    `docs/design/README.md`.
  - `design.md` — `StepMark`, слот `mark`, плашка «Срок по закону»; `design-documentation.md` — S4.5b, S7, S8,
    «Мои подачи».
  - D89 — абзац «Экраны (часть 2)»; `architecture.md` §7.4 — где правила вопросов блока на клиенте.
  - Q72 — наш текст части 2; `followups.md` §35; `CLAUDE.md`.

## Отклонения от плана
| Пункт плана | Что сделано вместо | Почему |
|---|---|---|
| Шаг 12: число дней пилюли — в домен или из шага | Из `step.deadline` во виде | `PlanStepItem.deadline` уже есть — домен не менялся |
| Шаг 15: пересчитать счётчики дела по умолчанию (S2, S3 `digest`, S10) | Не пересчитывал, записал в `followups.md` §35 | Счётчики статичные с AG-0023 и не сходились и раньше (`digest.submissions` 7 в деле, 3 в списке при 11 подачах); `live_check.py` сверяет только демо-дела спецблоков |
| Шаг 17: отдельный шаг ARB | Строки — в коммите шага, где они нужны; шаг 17 — Q72 | Каждый коммит собирается и проходит `analyze:l10n` |
| — | D89, «Для бэкенда»: трек прокуратуры и ведомств — `waiting` без `due_at` (было `sent`) | 01b и план части 2: «Ждём» с «Срок ответа — …», а `sent` — «Направлено, сроки не отслеживаем». v0.2 ещё не смержен |

## Ключевые решения
- **В `case_data` — только правила «банк + факты».** `AnswerChoice` — черновик S7 (json в `SecureStorage`); тащить
  его в доменный модуль ради одного поля `values` незачем. Правила в `reference` — справочник знал бы о деле
  (`RawFacts`).
- **Ответы на S8 — та же видимость, что у S7 при «Изменить отметку».** Выбор «хода» — ответы набора из фактов,
  вопросы блока вне набора — `answeredInFacts`, целевые `on_demand` — исключение D89. Устаревший ответ, скрытый по
  `show_if` (например «Передано на торги» при «Арест — Нет»), строкой не показывается.
- **Обрезка подписи варианта — в домене** (`PlanAskAnswers`). Это формат текста клиента (точка, подсказка после
  « — »), не локализация. Дата остаётся `DateTime`, формат «ДД.ММ.ГГГГ» — в виде.
- **`dateInFuture` своим ключом ARB** (`questionsAnswerDateInFuture`) с тем же текстом, что `intakeErrorDateInFuture`:
  ключи — по экрану.
- **Подача прокуратуры в моке — в деле по умолчанию**, а не отдельным демо-делом: «Мои подачи» AG-0023 смотрят
  его; правка и удаление шаблонизированы так же, как у соседей.

## Затронутые файлы
- `modules/case_data`: `pubspec.yaml`, `lib/case_data.dart`, `lib/domain/block_questions/{block_question_rules,
  answered_fact}.dart`; `test/domain/block_questions/block_question_rules_test.dart`, `test/support/block_fixture.dart`.
- `modules/turn`: `domain/services/block_choice_from_facts.dart` (новый; `block_question_rules.dart` и
  `answered_fact.dart` удалены), `answer_choice.dart` (`selectedValues`), `answer_choice_validator.dart`,
  `load_question_round_use_case.dart`, `question_round_outcome.dart`, `questions_bloc.dart`, `questions_state.dart`,
  `questions_view.dart`; тесты: `block_choice_from_facts_test.dart` (новый), `answer_choice_validator_test.dart`,
  `load_question_round_use_case_test.dart`, `questions_bloc_test.dart`, `block_questions_view_test.dart` + golden
  `questions_block_ask_date_in_future.png`; `bank_v5_ask_test.dart` и `block_question_rules_test.dart` уехали в
  `case_data`.
- `modules/ui_kit`: `cards/step_mark.dart` (новый), `cards/step_card.dart`, `theme/alg_icons.dart`, `ui_kit.dart`,
  `gallery/sections/step_mark_section.dart` (новый), `gallery/ui_kit_gallery_screen.dart`; тесты
  `patterns/step_mark_test.dart`, `patterns/step_mark_golden_test.dart` + `goldens/step_mark.png`, `step_help_test.dart`.
- `modules/plan`: `domain/plan_ask_answers.dart` (новый), `entities/plan_screen_data.dart`, `plan_grouping.dart`,
  `usecases/load_plan_use_case.dart`, `presentation/plan_view.dart`; тесты `plan_ask_answers_test.dart`,
  `plan_step_ask_test.dart`, `plan_step_mark_view_test.dart` (новый) + golden `plan_step_mark.png`,
  `plan_admin_claim_view_test.dart` + golden `plan_admin_claim.png` (текст пилюли), `support/plan_harness.dart`.
- `modules/submissions`: `presentation/submission_card_mapper.dart`; тесты маппера, билдера, вида + golden
  `s7_no_term.png`, `support/submissions_fixture.dart` (подача `prosecutor` — не в `all`, каталог +1 позиция).
- `modules/cases`: тест `case_state_resolver_test.dart`.
- `modules/intake`: `submission_form/submission_due_caption.dart` (комментарии); тесты формы + 5 goldens
  (`submission_form_{koap,refusal_details,essence_other,certificate,notice}.png`); `modules/navigation`:
  `test/routes/intake_flow_test.dart`.
- `packages/common_base`: `app_ru.arb` и сгенерированная локализация.
- `mockoon/alimentgo_mock.json`, `docs/install.md`.
- `docs/design/plan-ask/` (новая), `docs/design/README.md`, `docs/design.md`, `docs/design-documentation.md`,
  `docs/decisions.md` (D89), `docs/architecture.md`, `docs/open-questions.md` (Q72), `docs/followups.md` (§35),
  `CLAUDE.md`.

## Проверка
- **analyze.** `fvm dart run melos run analyze` — чисто (exit 0). Строки `WARNING` в выводе — отчёт метрик
  `dart_code_linter`, он был и до задачи.
- **test.** `fvm dart run melos run test`:
  - зелёные: `alimony_core` 225, `contract_test` 42, `case_data` 271, `cases` 246, `reference` 90, `turn` 247,
    `plan` 444, `submissions` 70, `navigation` 129, `intake` 823, остальные пакеты;
  - приложение (`fvm flutter test`) — 49;
  - падают голдены `auth` (27) и `ui_kit` (19) — дрейф рендеринга до задачи, число то же; новые тесты кита зелёные.
- **Голдены обновлены осознанно:** `plan_admin_claim.png` — текст пилюли с числом дней; пять снимков S4.5b —
  подпись поля даты ответа. Новые: `step_mark.png`, `plan_step_mark.png`, `questions_block_ask_date_in_future.png`,
  `s7_no_term.png`. Все сверены глазами с кадрами 01b (`#kit`, А3, Б3, `#wait30`, `#terms`).
- **Моки — живой Mockoon CLI 9.9.0:** `live_check.py` — `BAD: []`; дело по умолчанию — 12 подач и 12 треков,
  новая подача `waiting` без `due_at`; PUT с отпиской → `closed`, PUT без ответа → `waiting` без срока, DELETE —
  11 и 11.
- **На устройстве — не прогонялось.** Для тестировщика это блокер, а не примечание: кадры 01b `#ask`, `#s7`,
  `#notbefore`, `#wait30`, `#koap`, `#terms` на `FLAVOR=dev` против Mockoon — `blk-uk157*`, `blk-arrest*`
  (`blk-arrest-no-appraisal` — плашка «Срок по закону»), `blk-koap*`, `blk-search-wanted`, `blk-admin-claim*`,
  дело по умолчанию («Мои подачи»). Чек-лист клиента 4.x–5.x, заблокированный в части 1 кнопкой, — теперь.
- **Харнесс бэкенда** — не запускался: бэкенда нет (D87). Контракт хода в части 2 не менялся; кейсы — в D89.

## Ревьюверу смотреть особо
- **Перенос правил** (`6f67761`) — поведение S7 не должно измениться: адаптер `selectedValues` («Не знаю» → пусто)
  повторяет прежнее `!choice.isUnknown && choice.values…`.
- **`PlanAskAnswers.of`** — какие ответы попадают в «Вы отметили»: устаревшие ответы за скрытыми вопросами,
  вопросы набора, чья цель вне набора, `on_demand` без ответа.
- **Обрезка подписи** — только у варианта-раскрытия `date` и только по « — »; другие тире в подписях клиента
  не трогаются.
- **D89, трек прокуратуры `waiting`** — пометка для бэкенда изменена в части 2; сверить с 01b и `SubmissionCardMapper`.
- **Шаблон новой подачи в моке** — ветки правки: отказ прокурора — `closed` без срока (⏳ Q101).

## Известные ограничения / TODO
- Варианты банка с точкой на S7 («Да.») — в макетах без точки; на S8 точку убираем. Вопрос к дизайнеру —
  `followups.md` §35.
- Ответы на шаге-отметке в прежней версии плана не показываются: истории ответов нет (бэкенд и контракт) —
  `followups.md` §35.
- `POST …/submissions` мока даёт любой новой подаче трек по линии ФССП (13 рабочих дней) — жалоба в прокуратуру,
  отмеченная формой, получит срок. Срок трека — бэкенд (D89); мок не правили.
- Счётчики дела по умолчанию в моке не сходятся с числом подач с AG-0023 — `followups.md` §35.
- Холст 01b не опубликован (нет доступа аккаунта Claude Code); зеркало — `docs/design/plan-ask/`.
- Наш текст части 2 — на согласовании клиента (⏳ Q72).

## Исправления по ревью части 2 (итерация 1)

По `04-review.md`, «Часть 2 — ревью экранов по 01b»: исправлены важное и все 6 незначительных замечаний. Коммиты
`af1388c`…`5891eba`.

### Важные
- **Мок: жалоба в прокуратуру в ответах POST, PUT, DELETE подач** (`af1388c`). Блоки подачи `…012` и её трека — побайтно
  те же, что в `GET cases/:case_id` (блоки `…011` в четырёх ответах совпадают побайтно) — вставлены в ответы по
  умолчанию `POST …/submissions`, `PUT` и `DELETE …/submissions/:submission_id`. Проверено **по телам ответов** на
  живом Mockoon CLI 9.9.0:
  - PUT и DELETE подачи `…001` — в ответе 12 и 11 подач, `…012` на месте (`waiting` без срока);
  - PUT `…012` с отказом — `closed` без срока; DELETE `…012` — 11 подач, её нет;
  - POST новой подачи — 13, `…012` на месте; `live_check.py` — `BAD: []`.

### Незначительные
- **`openapi.yaml`, `SubmissionTrack.state`** (`84c3c34`) — у `waiting` дописано: у прокуратуры, Минюста,
  Росимущества и уполномоченного срока нет — `waiting` без `due_at`, `deadline_kind: none` (D89). Схема не менялась,
  `contract_test` 42/42.
- **«Мои подачи» в завершённом деле** (`c83b642`) — у «Ждём» без срока подписи «Срок ответа — …» нет: ответа больше
  не ждём. Подписи остальных состояний (у «Проверки» 157 УК и др.) не тронуты. Тест маппера; строка «Подачи» в
  `design-documentation.md`.
- **Дата отметки без подписи раскрытия** (`5891eba`) — `PlanAskAnswer.date` хранится независимо от
  `follow_up.label`; вид подставляет «Дата» (`kitQuestionDate`, как `QuestionDateField` в S7). Тест домена и вида
  («Дата: 14.11.2026» на банке v5 без подписи у `q12_7`).
- **Копия разбора даты** (`5891eba`) — `PlanAskAnswers` вызывает `CaseDeadlineAnchors.dateOf`. Проверка `status: yes`
  у неё не сужает поведение: у всех раскрытий `date` банка v5 `on_value: yes`.
- **Тесты S8** (`5891eba`):
  - «устаревшие ответы за скрытым целевым — не строки»: `q12_7 = no`, а `q12_8 = {yes, дата}`, `q12_5 = no`,
    `q12_9 = yes` остались в фактах → одна строка `q12_7`; без правила цепочки тест упадёт;
  - вид: «10 суток с вручения копии», «10 суток с получения определения», «2 месяца с наложения ареста»,
    «5 месяцев с наложения ареста».
- **`followups.md` §35** (`84c3c34`) — «7 при 12 подачах» в деле «Иванов И. И.»; тройка была `digest` другого
  демо-дела.

### Не исправлял (по ревью — «отмечено, не править»)
- `multi` с `[]` и исключающим вариантом, факты не по схеме, пара `anchors` + `rawFacts`, роль списка у панели.

### Проверка
- `fvm dart run melos run analyze` — чисто (exit 0).
- test: `plan` — 447 (было 444: +1 вид подписей сроков, +1 вид даты без подписи, +1 домен даты без подписи; тест
  цепочки заменён), `submissions` — 71 (+1), `contract_test` — 42. Код других модулей не менялся.
- Мок — живой Mockoon CLI 9.9.0, тела ответов POST/PUT/DELETE (выше).
- На устройстве — не прогонялось; для тестировщика по-прежнему блокер (раздел «Тестировщику (часть 2)» в ревью).
