# Заметки разработки — AG-0037

Ветка `feature/AG-0037`, шесть коммитов по шагам: `reference` → `case_data` → `ui_kit` → `turn` (+ роут) → `plan` → `docs`. Контракт не тронут — всё нужное в `openapi.yaml` с AG-0036.

## Что сделано
- **Шаг 3 плана, `modules/reference`** (сделан первым — от него зависят остальные):
  - `QuestionBank.blocks` (`QuestionBlock {id, title, hint, order, closedReasons, checklists}`, сортировка по `order`), `block(id)`, `questionsOf(blockId)`;
  - `Question.showIf` (`QuestionShowIf {questionId, values}`); `QuestionFollowUp` + `label`, `maxLength`, виды `monthPeriod`, `date`, `text`; `supportedFollowUp` — у `single` любой известный вид, у `multi` только `text`;
  - кэш: ответ DTO без ключа `blocks` — кэш клиента до AG-0037, считается протухшим; ответ сервера без `blocks` пишется в кэш `[]` (`withBlocks`), чтобы не перезапрашивать вечно.
- **Шаг 2, `modules/case_data`:**
  - `BlockTurnInput {blockId, answers}`, `CreateTurnRequest.block`; разбор `Turn.input` с `block_id` (в том числе `answers: []`) — S10 и «Повторить» не падают в `UnsupportedTurnInput`;
  - формы ответа D74: `MonthFollowUpAnswerValue`, `DateFollowUpAnswerValue`, `TextFollowUpAnswerValue`, `MultiFollowUpAnswerValue` — в запрос и из JSON;
  - `NeedInfoTurnResult.blockId`;
  - `Case.rawFacts` (`RawFacts`, `at(path)` → `FactPresent` / `FactAbsent`) — сырой `facts` из `CaseResponse` через `readValue`.
  - `modules/history`: `ClarificationResolver` показывает новые формы подписью варианта (без даты, месяцев и текста) — иначе не компилировался исчерпывающий `switch`.
- **Шаг 1, `modules/ui_kit`:** `BlockRow` (`notStarted` · `inPlan` · `closed`), `BlockList` (свёрнут после 4, «Ещё N» / «Свернуть»); в `StepCard` — `blockLabel` и `goToLabel` + `onGoTo`; `QuestionDateField`, `QuestionTextField`, `QuestionMonthPeriodField`; `FollowUpBlock.title` необязательный, `ValueTextField.helperText`, `DateMaskFormatter.month()`, `QuestionToTodayRow` (вынесен из периода годами), `AlgIcons.arrowDownward`; секция галереи `SpecialBlocksSection`, снимок `special_blocks.png`.
- **Шаг 4, `modules/turn`, S7 блока:**
  - цель экрана `QuestionsTarget`: `RoundQuestionsTarget(TurnTarget)` | `BlockQuestionsTarget {caseId, blockId, isRestart}`; черновик — по `draftKey` (`block:{case}:{block}`), репозиторий черновика не менялся;
  - `BlockQuestionRules`: «отвечено в `facts`» по architecture §7.4 (значение из вариантов вопроса, `[]` — только при `exclusive`), видимость по `show_if` (по выбору хода, для отброшенного целевого — по `facts`, скрытый целевой — скрыт и зависимый), обратный маппинг `facts` → выбор для «Пройти заново»;
  - `LoadQuestionRoundUseCase`: блок — банк (перезапрос, если блока нет) + дело; всё отвечено или скрыто — `BlockAllAnswered`; у раунда с `block_id` — блок для шапки;
  - `SubmitAnswersUseCase`: ход блока, формы по виду раскрытия; отправляются только видимые вопросы;
  - `QuestionsBloc` / вид: шапка «{Блок} · вопросы» без прогресса, плашка «Часть ответов уже есть в анкете…» только у входа из S8 и только если что-то пропущено, у `need_info` с `block_id` — обычная плашка раунда; `BlockAllAnswered` → сразу ход и S6 (ошибка — экран ошибки с «Повторить»); «Назад» у блока — `QuestionsRouter.back` (снять S7); события `QuestionDateChanged`, `QuestionTextChanged`; текст «Другое» живёт, пока отмечен его вариант; раскрытие вынесено в `_FollowUpField`.
- **Шаг 5, `modules/plan`:** `PlanBlocks` (список, метка, переход), `PlanBlockItem`, `PlanBlockLink`; `PlanGrouping.build(bank:)`, `PlanStepItem.blockTitle` / `goToBlock`, `PlanScreenData.blocks`; `LoadPlanUseCase` берёт банк, не загрузился — план без блоков; события `PlanBlockTapped`, `PlanGoToBlockTapped`, команды `PlanOpenBlockCommand`, `PlanScrollToStepCommand`; `PlanRouter.openBlock`; секция в виде после подсказки о способе подачи, перед «Мои подачи».
- **Шаг 6, `modules/navigation`:** `BlockQuestionsScreenWrapper`, роут `/plan/block` с гвардом поверх S8; `QuestionsRouterImpl.back`, `PlanRouterImpl.openBlock`. Совпадение `go_to_block` и «Пришёл ответ» на одном шаге: в моках нет (`go_to_block` — у `action` без `condition`), но `StepCard` показывает оба действия.
- **Шаг 7, ARB:** строки кита, S7 и S8 по таблице «Наш текст» макета — с пометкой «⏳ Q72» в `description`.
- **Документы:** `design-documentation.md` (S7, S8), `design.md` (`StepCard`, `BlockRow`, `BlockList`, три поля раскрытия), D74 — абзац «Вход в блок на клиенте», строка состояния в `CLAUDE.md`.

## Отклонения от плана
| Пункт плана | Что сделано вместо | Почему |
|---|---|---|
| Порядок: кит первым | `reference` → `case_data` → кит → `turn` → `plan` | слои снизу вверх: кит без моделей не проверить на экране. Согласовано |
| Шаг 1: поля раскрытия только в ките | Поддержка `date` / `text` / `month_period` / `multi`+`text` во всех слоях: `reference`, `case_data`, `turn` | без неё вопросы блоков на S7 — карточка «Не знаю». Согласовано |
| Шаг 4: «отвечено в `facts`» | По `Case.rawFacts` (сырой JSON), а не по `Facts` ядра | `Facts` не разбирает `facts.blocks` и часть `liability`/`debtor_profile` (AG-0036). Согласовано |
| Шаг 6: роут — в навигации отдельным шагом | Роут и `QuestionsRouter.back` — в коммите `turn` | без них не собирался `navigation` после смены цели S7 |
| — | Ссылка «Открыть реестр розыска» в вопросе (П2) не делалась | решение пользователя: вне scope |
| — | `history`: новые формы в `ClarificationResolver` | исчерпывающий `switch` по `AnswerValue`; S10 не в задаче — минимально, подписью варианта |
| Макет Д-144: «По сегодня» чипом, «По месяц» с текущим месяцем | Переключатель `QuestionToTodayRow` и пустое «По месяц» с «Сегодня», как у годов | один паттерн на S7 (D67); записано в D74 |

## Ключевые решения
- **«Не знаю» у вопросов блока — только вариантом клиента** (Д-135): `QuestionCardUnknown.none`, вариант `unknown` из банка не прячется. Блок без такого варианта «Не знаю» не принимает. `choiceFromFacts` по той же причине кладёт `unknown` вариантом, а не `AnswerChoice.unknown()`.
- **Дата и текст раскрытия необязательны** — пустое уходит `null` (контракт `FollowUpAnswer`, по образцу D67). Ошибка даты — только у введённой неполной/будущей даты; месяца — не `мм.гггг`, будущий, «по» без «с»; «по» раньше «с» — «Раньше начала периода».
- **Текст «Другое» (ПДн) — в `SecureStorage`**: хранится в `AnswerChoice.fieldValues` под ключом `AnswerChoice.textKey`, мимо JSON черновика. У вопросов с раскрытием полей `fields` нет — ключи не пересекаются.
- **Видимость `show_if` считается в состоянии** (`QuestionsState.visibleQuestions`): ошибки, нумерация карточек, прокрутка к ошибке и отправка — по видимым; выбор скрытого остаётся в черновике.
- **Всё отвечено — без экрана вопросов:** блок шлёт ход с `answers: []` из фазы `loading`; если ход не ушёл (сеть, 5xx) — экран ошибки S7 с «Повторить» (повтор — снова загрузка и ход). 409 `turn_in_progress` — на S6 идущего хода (как раньше).
- **Состояние строки S8 — по шагам:** есть шаги с `block_id` → «в плане» (номера min–max), иначе `closed` из `Plan.blocks` → «закрыт», иначе «не начат». Блок вне банка — ни строки, ни метки, ни перехода. Переход в закрытый блок — как «Пройти заново».
- **Метки — и на прежней версии плана**, переход и список — нет (там нельзя запускать ходы). В завершённом деле переход прячет вид (`isReadOnly`), блок игнорирует события.
- **Порядок в «Пройти заново»:** прежние ответы из `facts`, черновик поверх по вопросу — правки, сделанные до ухода с экрана, не теряются.

## Затронутые файлы
- `modules/reference/lib/`: `domain/entities/{question,question_bank,question_block}.dart` (`question_block` — новый), `data/dto/question_bank_response.dart` (+ `.g.dart`), `data/mapper/question_bank_mapper.dart`, `data/repository/question_bank_repository_impl.dart`, `reference.dart`; тесты `test/domain/question_test.dart`, `test/data/dto/question_bank_v2_test.dart`, `test/data/repository/question_bank_repository_impl_test.dart`, `test/support/question_bank_fixture.dart`
- `modules/case_data/lib/`: `domain/entities/{raw_facts (новый),case,question_answer,turn_input,turn_result}.dart`, `data/dto/{case_response,create_turn_request}.dart` (+ `.g.dart`), `data/mapper/{case_mapper,turn_input_mapper,turn_mapper,answer_value_mapper}.dart`, `case_data.dart`; тесты `test/data/mapper/{turn_mapper,turn_input_mapper (новый),case_mapper}_test.dart`, `test/domain/entities/raw_facts_test.dart` (новый)
- `modules/history/lib/domain/clarification_resolver.dart`, `test/domain/clarification_resolver_test.dart`
- `modules/ui_kit/lib/`: `lists/{block_row,block_list}.dart`, `cards/{question_date_field,question_text_field,question_month_period_field}.dart` (новые), `cards/{step_card,follow_up_block,question_year_period_field}.dart`, `inputs/{value_text_field,date_field}.dart`, `theme/alg_icons.dart`, `gallery/sections/special_blocks_section.dart` (новый), `gallery/ui_kit_gallery_screen.dart`, `ui_kit.dart`; тесты `test/patterns/special_blocks_{test,golden_test}.dart` + `goldens/special_blocks.png` (новые), `test/gallery/ui_kit_gallery_screen_test.dart`
- `modules/turn/lib/`: `domain/entities/{questions_target (новый),answer_choice,question_round_outcome}.dart`, `domain/services/{block_question_rules (новый),answer_choice_validator}.dart`, `domain/usecases/{load_question_round,submit_answers}_use_case.dart`, `presentation/questions/{questions_view,questions_screen}.dart`, `presentation/questions/bloc/*`, `di/questions_di_module.dart`, `router/questions_router.dart`, `turn.dart`; тесты `test/domain/services/block_question_rules_test.dart`, `test/presentation/questions/block_questions_view_test.dart` + `goldens/questions_block_{search,follow_ups}.png` (новые), `test/support/block_fixture.dart` (новый), правки существующих тестов S7 и `questions_harness.dart`
- `modules/plan/lib/`: `domain/{plan_blocks (новый),plan_grouping}.dart`, `domain/entities/{plan_block_item (новый),plan_screen_data}.dart`, `domain/usecases/load_plan_use_case.dart`, `presentation/plan_view.dart`, `presentation/bloc/{plan_bloc,plan_event,plan_command}.dart`, `router/plan_router.dart`, `di/plan_di_module.dart`; тесты `test/domain/plan_blocks_test.dart`, `test/presentation/plan_blocks_view_test.dart` + `goldens/plan_blocks.png` (новые), `test/domain/load_plan_use_case_test.dart`, `test/presentation/plan_bloc_test.dart`, `test/support/{plan_fixture,plan_harness}.dart`
- `modules/navigation/lib/`: `screen_wrappers/{block_questions_screen_wrapper (новый),questions_screen_wrapper}.dart`, `router_impls/{questions,plan}_router_impl.dart`, `routes/app_router.dart` (+ `.gr.dart`); `test/routes/app_router_test.dart`
- `packages/common_base/lib/localization/app_ru.arb` + сгенерированная локализация
- `docs/design-documentation.md`, `docs/design.md`, `docs/decisions.md` (D74), `CLAUDE.md`

## Проверка
- `fvm dart run melos run analyze` → 0 issues (analyzer, dart_code_linter, bloc_lint, l10n, ui-кит).
- `fvm dart run melos run test` → зелёные: core_contracts 30, network 83, alimony_core 125, case_data 230, common_base 97, history 54, app_update 15, debug_service 76, documents 119, reference 58, profile 60, cases 228, tokens 51, situation 122, plan 195, submissions 66, navigation 122, turn 226, intake 744; приложение (`fvm flutter test` в корне, отдельно — цепочка `&&` остановилась на падениях ниже) 49. Красные: **auth +283 −27, ui_kit +402 −19** — дрейф golden-снимков; список падений `ui_kit` сверен со `staging` (`git stash`) — совпадает один в один, `auth` задачей не тронут. Не чинил (память проекта).
- Новые golden-снимки (светлая тема, D48) сняты осознанно: `ui_kit/test/patterns/goldens/special_blocks.png`, `turn/.../goldens/questions_block_search.png`, `questions_block_follow_ups.png`, `plan/.../goldens/plan_blocks.png`. Существующие снимки не перегенерировались.
- Смоук галереи: в `ui_kit_gallery_screen_test` добавлена точка «СПЕЦБЛОКИ (AG-0037)» — секция длиной ~5300 px не давала `scrollUntilVisible` дойти до «Обратной связи».
- **На устройстве: не запускалось** — ни против Mockoon, ни иначе. Для тестировщика блокер: вход из списка S8 и по `go_to_block`, «Пройти заново», «всё отвечено» → S6, старый план без `block_id` и `blocks`, банк v2 из Mockoon (в том числе первый запуск с кэшем банка от прошлой сборки — должен перезапроситься).
- Харнесс: не относится — промпт, валидатор и контракт хода не тронуты; живой модели нет (Q1).

## Ревьюверу смотреть особо
- `BlockQuestionRules.visibleQuestions` и `isAnsweredInFacts` — сверка с architecture §7.4 (правила 1–2), особенно `[]` у `multi` и целевой вопрос, которого нет ни среди заданных, ни среди отброшенных (сейчас — зависимый скрыт).
- `LoadQuestionRoundUseCase._fits` / `_fitsFollowUp` — черновик чужой формы должен отбрасываться (дата у периода, текст не у `text` и т. п.).
- `QuestionsBloc._submit` из фазы `loading` (всё отвечено): какие ошибки дают экран ошибки, какие — команды.
- `AnswerChoice.textKey` в `fieldValues` — ПДн текста «Другое» уходит в `SecureStorage` вместе с полями работодателя; в лог не пишется.
- Кэш банка: `QuestionBankResponse.hasBlocks` / `withBlocks` — сервер без `blocks` не должен вызывать перезапрос на каждый вход.
- `PlanBlocks.list`: «в плане» по шагам важнее `Plan.blocks: closed` (в фикстуре 5.35.1 так и сделан).
- Сложность `PlanGrouping._item` — 8 параметров (было 7, метрика dart_code_linter не фатальная); `_QuestionItem.build` возвращён к прежней сложности выносом `_FollowUpField`.

## Известные ограничения / TODO
- Подписи «наш текст» (`questionsBlockTitle`, `questionsBlockSkipped`, ошибки даты и месяца, `planBlocksTitle`, `planBlockSteps`, `planBlockStep`, `planGoToBlock`, кит) — на просмотр клиенту, ⏳ Q72 (2). Текстов ошибок даты и «будущего месяца» в макете нет — придуманы.
- Отход от макета Д-144: «По сегодня» — переключатель, «По месяц» пустое с «Сегодня» (записано в D74) — подтвердить с дизайнером.
- Ссылка «Открыть реестр розыска» в вопросе (П2) не сделана — вне scope по решению пользователя.
- S10 показывает ответы блоков только подписью варианта — дата, месяцы и текст не выводятся.
- Q56 / Q72 (13) из AG-0036 остаются: S4.6 стирает `not_appearing`, ответ q17_2 перезаписывает `partial`.
- Главный экран «Блоки» и список на S3 — вне задачи (Q58). Шаг изнутри, «ПОДАТЬ ДО», «Действий не требуется» — AG-0038; «Пришёл ответ» → ход блока — AG-0039.

## Исправления по ревью/тестам (итерация 1)
Коммиты: `ec9183a` (turn: `show_if` по `facts` в раунде модели, цепочка), `51927c5` (turn: экран ошибки S7 блока), `99c698d` (plan + docs).

- **Критичное — `answeredInFacts` в раунде `need_info` с `block_id`.** `LoadQuestionRoundUseCase._round` при `block_id` перечитывает дело (`CaseRepository.getCase`) и собирает вопросы блока, отвеченные в `facts` и не заданные в раунде (`BlockQuestionRules.answeredInFacts`). Q4_2 при q4_1 «Нет» в анкете и q17_2 при q17_1 «Да» теперь видны. Дело не загрузилось (`AppFailure`) — раунд без этих данных и предупреждение в лог, а не экран ошибки: раунд с независимыми вопросами продолжает работать. Тесты: use case (зависимый при целевом в `facts`; дело не загрузилось; раунд без `block_id` дело не читает), bloc (карточка видна и уходит ходом блока).
- **Важное — «Перейти к блоку» в блок «в плане».** Решение владельца: как строка списка. `PlanBlockLink.firstStep` — первый шаг блока; есть — `PlanScrollToStepCommand`, без хода; нет — S7 как раньше (закрытый — «Пройти заново»). Тесты: `PlanBlocks.linkOf`, bloc.
- **Незначительное — `_blockSubtitle`** перенесён под класс `_Step`: doc-комментарий снова у класса.
- **Незначительное — порядок строк блоков:** ~~сравнение пары «состояние, индекс блока в банке»~~ — **в итерации 1 не исправлено**: правка скриптом не нашла строку после `dart format` и молча не применилась, отметка и сообщение коммита `99c698d` ошибочны. Исправлено в итерации 2.
- **Незначительное — цепочка через отброшенный по `facts` вопрос.** `answeredInFacts` теперь `Map<String, AnsweredFact>` (вопрос + значения, `domain/entities/answered_fact.dart`); `visibleQuestions` проверяет и `show_if` отброшенного целевого. Тест: q17_1 «Нет» + устаревшее `works_served: no` — q17_3 скрыт; q17_1 «Да» — виден.
- **Незначительное — подпись второй кнопки ошибки S7 блока:** «Вернуться к плану» — новый ключ `questionsBackToPlan` (текст как у S9 `documentBackToPlan`, свой ключ — у экрана свои строки), ⏳ Q36; у раунда — по-прежнему «Вернуться к делу». Widget-тест.
- **Документы:** `design-documentation.md` (S7 — ошибка блока и `show_if` раунда модели; S8 — переход в блок «в плане»), D74 — дополнение.

Проверка: `fvm dart run melos run analyze` → 0 issues. `fvm dart run melos run test` → зелёные, turn 233, plan 197, остальные как в основном итоге; красные те же — **auth +283 −27, ui_kit +402 −19** (дрейф снимков, задачей не тронуты); приложение `fvm flutter test` в корне → +49. Снимки не перегенерировались. На устройстве по-прежнему не запускалось — блокер для тестировщика (сценарии — раздел «Тестировщику» в `04-review.md`).

Осознанно не исправлялось: нет. Метрика dart_code_linter `PlanGrouping.build` — 11 параметров (было 10, тревога не фатальная и была до задачи) — оставлена.

## Исправления по ревью/тестам (итерация 2)
Коммиты: `3032cd4` (plan: сортировка), `turn` + docs + заметки — следующий коммит ветки.

- **Возвращено в работу — порядок строк блоков.** `PlanBlocks.list` сравнивает пару «состояние, индекс блока в банке» (`bank.blocks` уже по `order`). Тест на 40 блоках со смешанными состояниями — длиннее 32, где `List.sort` в Dart уже не вставками: на коде итерации 1 падает (проверено `git stash`), на новом проходит. Причина пропуска в итерации 1 — правка скриптом без проверки, что замена сработала; теперь каждая замена в скриптах — с `assert`.
- **Новое (важное) — сбой загрузки дела в раунде модели с `block_id`.** `_answeredInRound` больше не глотает `AppFailure`: `getCase` упал — ошибка наверх, S7 показывает экран ошибки с «Повторить» (`CaseNotFoundFailure` — к делу, как и было). Отдельно в `_round`: видимых по `show_if` вопросов нет — предупреждение в лог (только id) и `QuestionsUnavailableFailure`, экран ошибки вместо пустого S7 с ходом `answers: []`. Вход из S8 не менялся: там «видимых ноль» — «всё отвечено», ход уходит сразу (D74). Альтернатива «при неизвестных `facts` показывать зависимый» отвергнута — спросили бы отвеченное в анкете и перезаписали поле; записано в D74.
  - Тесты use case: «дело не загрузилось — ошибка» (заменил тест итерации 1, закреплявший обход), «видимых вопросов нет — `QuestionsUnavailableFailure`». Экран ошибки по `QuestionsUnavailableFailure` и `NoConnectionFailure` уже покрыт тестами bloc и снимком `questions_error.png` — отдельный widget-тест не добавлял.
- **Документы:** `design-documentation.md` (S7), D74 — дополнение.

Проверка: `fvm dart analyze --fatal-infos` по `turn` и `plan` — 0 issues, dart_code_linter — без новых предупреждений (метрики сложности `QuestionsBloc._onMultiToggled`, `WatchTurnUseCase` — прежние); `fvm flutter test`: turn 234, plan 198 — зелёные. Полный `fvm dart run melos run analyze` → 0 issues; `fvm dart run melos run test` → зелёные, красные те же — **auth +283 −27, ui_kit +402 −19** (дрейф снимков); приложение → +49. На устройстве не запускалось — блокер для тестировщика.
