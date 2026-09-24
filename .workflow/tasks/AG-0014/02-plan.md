# План реализации — AG-0014

## Подход
S7 — второй экран модуля `modules/turn`: S6 и S7 — один цикл одного хода, у них общие
`TurnTarget`, `TurnRepository` и роутер. Отдельный модуль не заводим — фича от фичи зависеть
не может, а половина домена была бы общей. Контракт уже поднят аналитиком
(`GET /question-bank` — `proposed`, вариант `answers` у `POST /turns` — `proposed`),
`contract_version` не меняется.

- **Разбор `Turn.result`** — в `case_data` (D46): sealed `TurnResult` с `NeedInfoTurnResult`
  и `UnsupportedTurnResult`. Симметрично `TurnInput`: `ready` и `stop` разберёт задача плана,
  до неё незнакомый результат ведёт к делу, а не роняет экран.
- **Вопросы раунда S7 берёт перезапросом `getTurn`**, а не аргументами роута с S6. Так экран
  переживает перезапуск приложения и возврат из списка дел, а кейс «ход уже не `need_info`»
  (отменён или упал с другого устройства) разбирается сам собой. Аргументы роута — только
  `case_id` + `turn_id`, как у S6.
- **Вариант `answers` — в sealed `TurnInput`**, а `TurnRepository.createTurn` начинает принимать
  `TurnInput` вместо `String message`. Это закрывает followups §11: из `RestartTurnUseCase`
  уходит `StateError`, и повтор хода с ответами на S6-err работает тем же кодом. Альтернатива
  (отдельный метод `createAnswersTurn`) дешевле на два файла, но дублирует `Idempotency-Key`
  и оставляет повтор нерабочим.
- **Банк вопросов — `data` внутри `modules/turn`.** Это справочник, а не состояние дела,
  в `case_data` ему не место; отдельный `modules/reference` заводим, когда за справочниками
  придёт вторая фича (`/catalog` на S8) — вынос дешёвый, код уже разложен по слоям.
- **Кэш банка — `LocalStorage`**, одной JSON-строкой `{version, questions}`: ПДн в банке нет,
  `SecureStorage` не нужен. Перезапрос — только когда среди `questions` раунда встретился id,
  которого в кэше нет.
- **Черновик ответов — `LocalStorage`**, привязан к `turn_id`. В отличие от черновика S5 там
  нет ПДн (значения вариантов банка, `x-pii: false`), поэтому без метки установки и очереди
  записей. Стирается вместе с сессией через `LocalDataReset`.
- **`QuestionCard` — в `ui_kit`** (доменный паттерн кита, `docs/design.md` §182), собирается
  из готовых `GlassPanel`, `SheetOptionRow`, `ChecklistRow`, `TextLink`.
- **Типы ответа — `single` и `multi`.** Остальные пять рисуются карточкой, где единственный
  доступный ответ — «Не знаю»: цикл раундов не ломается, поле уходит в допущение на S8.
  Раунд 3 из 3 выглядит как остальные (⏳ Q35).

## Шаги

1. **`case_data` — разбор результата хода.**
   - `domain/entities/turn_result.dart`: sealed `TurnResult` → `NeedInfoTurnResult(round,
     questionIds, reason)` | `UnsupportedTurnResult` (`ready`, `stop`, незнакомое).
   - `Turn` получает поле `result` (`TurnResult?` — у идущего хода его нет).
   - `TurnResponse` получает сырой `result` (`Map<String, dynamic>?`), как `input`; разбор —
     в `turn_mapper` по `status` (дискриминатор контракта).
   - Тесты маппера: `need_info` со всеми полями, `ready`/`stop` → `Unsupported`, незнакомый
     `status` → `Unsupported`, `result: null` у `processing`.

2. **`case_data` — ответы и запуск хода по `TurnInput`.**
   - `domain/entities/answer.dart`: `Answer(questionId, AnswerValue)`; sealed `AnswerValue` →
     `StringAnswerValue` | `StringListAnswerValue` | `NullAnswerValue`. Что значит «Не знаю»,
     решает слой с банком — сюда приходит готовое значение.
   - `TurnInput`: `AnswersTurnInput(List<Answer>)`; `UnsupportedTurnInput` остаётся только для
     незнакомого варианта с сервера. `turn_mapper._input()` разбирает и `answers`.
   - `data/dto`: `AnswerDto` (`json_serializable`), `CreateTurnRequest` собирается из
     `TurnInput` (`message` либо `answers`).
   - `TurnRepository.createTurn({required String caseId, required TurnInput input,
     required String idempotencyKey})` — интерфейс, `TurnRepositoryImpl`, тесты.
   - Спутники: `SubmitSituationUseCase` (`situation`) передаёт `MessageTurnInput`;
     `RestartTurnUseCase` теряет `StateError` и проверку `is! MessageTurnInput`, вслед за ним —
     `TurnBloc._restart` (повтор доступен и для `AnswersTurnInput`) и их тесты.

3. **`modules/turn` — банк вопросов, domain.**
   - `domain/entities/question.dart`: `Question(id, block, text, type, options, field)`,
     `QuestionOption(value, label)`, `QuestionType` enum с `@JsonValue` и `unknown`
     (незнакомый тип с сервера не роняет разбор, а показывается карточкой «Не знаю»).
     `ask_when` клиенту не нужен — не маппим.
   - `domain/entities/question_bank.dart`: `QuestionBank(version, questions)` + доступ по id.
   - `domain/repository_interfaces/question_bank_repository.dart`:
     `Future<QuestionBank> get({bool refresh = false})`.

4. **`modules/turn` — банк вопросов, data.**
   - `data/reference_urls.dart`: `/api/v1/question-bank`.
   - `QuestionBankRemoteDataSource` + DTO `QuestionBankResponse` / `QuestionDto` /
     `QuestionOptionDto` (`json_serializable`, `FieldRename.snake`).
   - `QuestionBankLocalDataSource` на `LocalStorage`, ключ `TurnStorageKey.questionBank`;
     битый JSON → «кэша нет» + стирание, как в черновиках S5.
   - `QuestionBankRepositoryImpl`: `refresh: false` — кэш, иначе сеть с перезаписью кэша.

5. **`modules/turn` — черновик ответов.**
   - `AnswersDraft(turnId, answers, idempotencyKey, sentAnswers)` — по образцу `SituationDraft`:
     тот же набор ответов повторяется с тем же ключом, другой — с новым.
   - `AnswersDraftRepository` (`LocalStorage`, один черновик): вход на S7 с другим `turn_id`
     затирает прошлый — «живёт до конца хода».
   - `TurnLocalReset implements LocalDataReset` + регистрация в `lib/app_bootstrap.dart`
     рядом с `SituationLocalReset`.

6. **`modules/turn` — юзкейсы S7.**
   - `LoadQuestionRoundUseCase(TurnTarget)`: `getTurn` → результат не `need_info` → исход
     «к делу»; иначе банк из кэша, неизвестный id → `get(refresh: true)`, не нашёлся и тогда →
     вопрос молча пропускается; не осталось ни одного — исход «ошибка». Возвращает `round`,
     упорядоченные `Question` и черновик ответов.
   - `SubmitAnswersUseCase`: сборка `List<Answer>` по выбору и банку — «Не знаю» → `unknown`,
     если он есть в `options` вопроса, иначе `null`; ключ идемпотентности и запись в черновик
     **до** запроса (правила S5 один в один); `202` → `turnId`, `409 turn_in_progress` →
     `turnId` идущего хода.

7. **`ui_kit` — `QuestionCard`.**
   `GlassPanel`, заголовок `rowStrong` с номером «1 · …», под ним `SheetOptionRow` (радио)
   или `ChecklistRow` + `caption` «Можно выбрать несколько», в конце — `TextLink` «Не знаю»
   (тач-зона ≥ 48). Карточка без вариантов (неподдерживаемый тип) — только пояснение и
   «Не знаю». Секция галереи + golden на четыре вида.

8. **`modules/turn` — экран S7.**
   - `QuestionsBloc` (`BaseBloc` + `UiCommands`): фазы `loading | questions | error`,
     `round`, карточки с выбором, `isSubmitting`. События: `QuestionsRequested`,
     `QuestionSingleSelected`, `QuestionMultiToggled`, `QuestionUnknownTapped`,
     `QuestionsSubmitTapped` (`droppable`), `QuestionsRetryTapped`, `QuestionsBackTapped`.
     Команды: `QuestionsOpenTurnCommand(turnId)`, `QuestionsOpenCaseCommand`,
     `QuestionsNoConnectionCommand`, `QuestionsSomethingWentWrongCommand`.
     «Продолжить» активна, когда у каждой карточки есть ответ или «Не знаю»; каждое изменение
     пишется в черновик.
   - `QuestionsView`: `ScreenHeader back` «Уточнение {n} из 3» + подзаголовок, `StepProgress`,
     `InfoBanner info`, карточки, `StickyActionBar` с `AppButton primary lg54`; ошибка —
     `EmptyState` с «Повторить» и «Вернуться к делу», как на S6-err.
   - `QuestionsScreen` — единственная точка DI, скоуп экрана; `QuestionsDiModule`
     (или расширение `TurnDiModule` — решает разработчик по факту, скоупы разные).
   - `QuestionsRouter` в `router/`: `openTurn(context, turnId)`, `openCase(context)`.

9. **`modules/navigation` — S7 в графе.**
   `QuestionsScreenWrapper(caseId, turnId)` вместо `QuestionsStubScreenWrapper`, роут
   `/questions` под `authGuard`, `QuestionsRouterImpl` (на S6 — `replaceAll [CasesStub,
   TurnRoute(caseId, turnId)]`, на дело — `CaseHubStubRoute`); `TurnRouter.openResult`
   получает `turnId` и ведёт на `QuestionsRoute`. Заглушка S7 и её ARB-строки удаляются,
   `result_stub_screen` остаётся для S3 и S8.

10. **ARB (`packages/common_base`).**
    Шапка «Уточнение {n} из 3» (плейсхолдер), подзаголовок «Ответы уточняют план», баннер,
    «Можно выбрать несколько», «Продолжить», экран ошибки банка и подпись у карточки
    неподдерживаемого типа — последние два черновиками «⏳ дизайнер» (Q36). «Не знаю» — готовый
    `kitUnknown`.

11. **Mockoon.**
    `GET /api/v1/question-bank` — вопросы по `architecture` §7.4 нашими формулировками
    (все семь типов, `single` и `multi` — с вариантами); ответ ошибки для экрана «не удалось
    показать вопросы»; сценарий второго раунда: ход с `answers` → `mock-need-info-2` → `ready`.

12. **Docs.**
    `followups.md` §11 — закрыть пункт про `answers`; §12 — оставить только неподдерживаемые
    типы, Q35, Q36 и банк клиента. Завести `D53` в `docs/decisions.md` (S7 в `modules/turn`;
    банк вопросов — с бэкенда с кэшем на устройстве; `createTurn` принимает `TurnInput`) —
    если владелец решит иначе, решения остаются только в `01-analysis.md`.

## Затрагиваемые модули и файлы
- `modules/case_data` — `turn_result.dart`, `answer.dart`, `turn_input.dart`, `turn.dart`,
  `turn_response.dart`, `create_turn_request.dart`, `turn_mapper.dart`, `turn_repository.dart`,
  `turn_repository_impl.dart`, `case_data.dart`.
- `modules/turn` — `data/` (банк, черновик, DTO, `reference_urls`, `turn_storage_key`),
  `domain/` (`question*`, юзкейсы S7), `presentation/questions/`, `router/questions_router.dart`,
  `di/`, правки `restart_turn_use_case.dart` и `turn_bloc.dart`, `turn.dart`.
- `modules/ui_kit` — `cards/question_card.dart`, секция галереи, экспорт.
- `modules/navigation` — `app_router.dart`, `screen_wrappers/questions_screen_wrapper.dart`,
  `router_impls/questions_router_impl.dart`, `router_impls/turn_router_impl.dart`,
  `stubs/result_stub_screen.dart`; удаление `questions_stub_screen_wrapper.dart`.
- `modules/situation` — `submit_situation_use_case.dart` и его тесты (новая сигнатура).
- `packages/common_base` — `localization/app_ru.arb`.
- `lib/app_bootstrap.dart` — регистрация `TurnLocalReset`.
- `mockoon/alimentgo_mock.json`, `docs/followups.md`, `docs/decisions.md`.

## Вне scope
- Типы ответа `text`, `number`, `date`, `period`, `region` — карточка с единственным
  «Не знаю» (followups §12, отдельная задача с макетами полей).
- Предупреждение о последнем раунде и показ будущего допущения — ⏳ Q35.
- Экраны S3 и S8, `/catalog`, история ответов прошлых раундов, пуш о готовности плана.
- Перевод эндпоинтов в `confirmed` — после подтверждения бэкендом.
- Банк вопросов клиента: в моках и фикстурах — наши формулировки-заглушки.

## Риски и запасные варианты
- **Правка `createTurn` задевает `situation`.** Регрессия в запуске хода с S5 — самый
  вероятный побочный эффект задачи. Страховка: тесты `SubmitSituationUseCase` и
  `situation_flow_test` прогоняются до и после; шаг 2 — отдельный коммит, откат дешёвый.
- **Мок банка — не банк клиента.** Тексты и `value` вариантов временные: принимать по ним
  формулировки нельзя, golden-снимки и фикстуры придётся обновить, когда придёт банк 🔒.
- **Качество плана при двух типах.** Сумма долга, дата, регион, период и действия пристава
  уйдут как «не знаю» и станут допущениями — на живой модели это видно сразу. Запасного
  варианта нет: нужна следующая задача, откладывать её надолго не стоит.
- **Кэш банка и версии.** Расхождение `version` в кэше и id из ответа модели до бэкенда
  проверяется только руками на Mockoon. Запасной вариант, если начнёт мешать, — перезапрос
  банка при каждом входе на S7 (одна строка в юзкейсе).
- **`QuestionsDiModule` против расширения `TurnDiModule`.** Скоупы разные (свой у каждого
  экрана); если при сборке всплывёт, что зависимости совпадают, разработчик выбирает по факту
  и пишет это в `03-dev-notes.md`.

## Критерии готовности
- Цикл работает против Mockoon: S5 → S6 → S7 (раунд 1) → S6 → S7 (раунд 2) → S8-заглушка;
  «Назад» с S7 ведёт к делу, ответы переживают уход с экрана и перезапуск.
- «Продолжить» неактивна, пока хоть у одного вопроса нет ответа или «Не знаю»; «Не знаю»
  уходит как `unknown` при наличии в `options`, иначе `null`.
- Вопрос неподдерживаемого типа показывается карточкой с единственным «Не знаю»; неизвестный
  id пропускается после перезапроса банка; ни одного вопроса не осталось или банк не
  загрузился — экран ошибки с «Повторить» и «Вернуться к делу».
- Ход с `answers` повторяется с S6-err («Повторить» на упавшем ходу), `409 turn_in_progress`
  ведёт на S6 к идущему ходу, нет сети при отправке — тост, ответы на месте.
- Тесты: маппер `result`/`input`, оба юзкейса S7, `QuestionsBloc` на все переходы,
  widget-тесты состояний экрана, golden (светлая тема, D48) экрана и `QuestionCard`,
  flow-тест S6 → S7 → S6 в `navigation`, починенные тесты `situation`.
- `fvm dart run melos run analyze` и `fvm dart run melos run test` зелёные; заглушка
  `/questions` и её строки удалены; `docs/followups.md` обновлён.
