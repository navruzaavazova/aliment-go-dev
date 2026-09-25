# Заметки разработки — AG-0014

## Что сделано
- **Шаг 1 · `case_data`, разбор `result`.** Sealed `TurnResult`: `NeedInfoTurnResult(round,
  questionIds, reason)` | `UnsupportedTurnResult` (`ready`, `stop`, незнакомое, `need_info`
  не по схеме). Дискриминатор — `result.status`, не `Turn.status`. `Turn.result`, сырой
  `TurnResponse.result`, разбор в `turn_mapper`.
- **Шаг 2 · `case_data`, ход по `TurnInput`.** `QuestionAnswer` + sealed `AnswerValue`
  (`String` / `StringList` / `Null`), `AnswersTurnInput`. `createTurn(input: TurnInput)`;
  тело — `CreateTurnRequest.message|answers` (`AnswerDto` шлёт `value: null` явно).
  Разбор `input.answers` с сервера: число, период, битый ответ → `UnsupportedTurnInput`.
  Спутники: `SubmitSituationUseCase` (S5), `RestartTurnUseCase` без `StateError`,
  `TurnBloc._restart` — повтор хода с ответами на S6-err работает (followups §11 закрыт).
- **Шаги 3–4 · банк вопросов.** `Question` / `QuestionOption` / `QuestionType` (+ `unknown`,
  `isSupported`), `QuestionBank[id]`. `GET /api/v1/question-bank`, кэш — `LocalStorage`
  JSON-строкой (формат — DTO ответа); битый кэш стирается, сбой записи — в лог.
- **Шаг 5 · черновик ответов.** `AnswerChoice` (варианты или «Не знаю»), `AnswersDraft`
  (выбор + ключ + `sentChoices`), `AnswersDraftRepositoryImpl` — один черновик, чужой ход
  читается как `null` и затирается записью. `TurnLocalReset` — стирает черновик, кэш банка
  оставляет.
- **Шаг 6 · юзкейсы.** `LoadQuestionRoundUseCase` (перечитывает ход → `QuestionRound` |
  `QuestionRoundGone`; неизвестный id → перезапрос банка → пропуск; пусто →
  `QuestionsUnavailableFailure`; выбор из черновика фильтруется по банку).
  `SubmitAnswersUseCase` («Не знаю» → `unknown` / `null` по банку, `multi` — в порядке банка,
  ключ идемпотентности по правилам S5).
- **Шаг 7 · `QuestionCard` в ките** — `single` / `multi` / `unsupported`, «Не знаю» ссылкой,
  отмеченное — как `UnknownAnswerField`. Секция галереи (4 вида), виджет-тесты, golden
  паттернов перегенерированы.
- **Шаг 8 · экран S7** в `modules/turn`: `QuestionsBloc` (фазы `loading | questions | error`),
  `QuestionsView`, `QuestionsScreen`, `QuestionsDiModule`, `QuestionsRouter`.
  `TurnRouter.openResult` получил `turnId`.
- **Шаг 9 · навигация.** `QuestionsScreenWrapper(caseId, turnId)` + `QuestionsRouterImpl`
  вместо заглушки, `/questions` под `authGuard`; заглушка S7 и её ARB удалены.
- **Шаг 10 · ARB.** Кит: `kitQuestionTitle`, `kitQuestionMultiHint`, `kitQuestionUnsupported`
  (⏳ Q36), `kitUnknownChoose` (⏳ Q36). Экран: `questionsTitle/Subtitle/Banner/Continue` —
  из SPEC AG-0011 §6; `questionsErrorTitle/Text` — черновики ⏳ Q36.
- **Шаг 11 · Mockoon.** `GET /question-bank` (10 вопросов §7.4, все 7 типов, значения —
  enum `facts`); `mock-need-info` → по номеру запроса; `mock-need-info-2` (раунд 2);
  `POST …/turns` с ответами раунда 1 → `mock-need-info-2`, раунда 2 → `mock-ready`.
- **Шаг 12 · docs.** D53, `followups.md` §11–12, Q36, `design.md` (`QuestionCard` ✅),
  `install.md` (сценарии S6/S7), `CLAUDE.md` (статус, дерево, D1–D53, Q1–Q36).

## Отклонения от плана
| Пункт плана | Что сделано вместо | Почему |
|---|---|---|
| Сущность `Answer` (шаг 2) | `QuestionAnswer` | `Answer` конфликтует с `typedef Answer<T>` из mocktail — ломал бы каждый тест S7 |
| Липкая панель `AppButton primary lg54` (шаг 8) | `primaryGlow lg54`, как на S5 | `StickyActionBar` ассертит `primaryGlow lg54` |
| `StepProgress` отдельным блоком | `ScreenHeader(progress: round / 3)` | шапка кита рисует прогресс сама, как в анкете |
| `QuestionsDiModule` или расширение `TurnDiModule` | отдельный `QuestionsDiModule` | скоуп заводится по типу модуля — S6 и S7 делили бы его |
| Два юзкейса S7 (шаг 6) | + `SaveAnswersDraftUseCase` | блок пишет черновик через юзкейс, как S5 (`SaveSituationDraftUseCase`) |
| `QuestionsRetryTapped` | «Повторить» шлёт тот же `QuestionsRequested` | обработчик один и тот же |
| Регистрация `TurnLocalReset` в `app_bootstrap.dart` (шаг 5) | в `lib/di/core_di_module.dart` | список `LocalDataReset` собирается там, рядом с `SituationLocalReset` |
| Очередь записей черновика — не упомянута | без очереди | `LocalStorage` читается синхронно; правка — чтение, изменение и `setString` без `await` между ними, атомарна |
| — | `isMuted` у `SheetOptionRow` и `ChecklistRow` | «варианты гаснут» при «Не знаю» — цветом токена, а не прозрачностью числом |
| — | `collection: 1.19.1` в `modules/turn` | `MapEquality`: «тот же выбор — тот же ключ»; версия — как в `common_base` |
| Раунд 1 Mockoon `q5_1, q7_2, q8_1` | `q5_1, q7_2, q7_3` | у `q8_1` поле — массив объектов (`refusals`), `multi` строк ему не подходит |
| `mock-need-info` — `SEQUENTIAL` | правила `request_number` (1–3 `processing`, дальше `need_info`) | по кругу 5-й запрос (`getTurn` с S7) получал `processing` — S7 уводил к делу |

## Ключевые решения
- **«Не знаю» на карточке** — по образцу `UnknownAnswerField` (согласовано): варианты гаснут, но
  нажимаются, под ними приглушённое «Не знаю» и «Выбрать». Вариант `unknown` из банка в списке
  не рисуется — его роль играет ссылка. У неподдерживаемого типа «Выбрать» нет.
- **Черновик по `202` стирается** (согласовано; в анализе было «не стирается»): повтор с S6-err
  берёт ответы из `Turn.input`, после `202` к S7 старого хода не вернуться.
- **Битый `need_info` → `Unsupported` молча**, без warning: у маппера нет логгера.
- **Банк не перезапросился (сеть)** — экран ошибки, а не показ известных вопросов: иначе ответ
  ушёл бы неполным без ведома человека.
- **`UnsupportedTurnInput` в `createTurn`** — `ArgumentError`: единственный реальный гард —
  `TurnBloc._restart` (`null` и `Unsupported` → «Вернуться к делу»).
- **Загрузка S7 — спиннер**, а не скелет: из кэша она мгновенная, скелета S7 в макете нет.

## Затронутые файлы
- `modules/case_data` — `turn_result.dart`, `question_answer.dart`, `turn_input.dart`, `turn.dart`,
  `turn_response.dart`, `create_turn_request.dart`, `answer_dto.dart`, `turn_mapper.dart`,
  `turn_input_mapper.dart`, `turn_repository(_impl).dart`, `case_data.dart`; тесты маппера,
  репозитория, remote.
- `modules/turn` — `data/` (банк: DTO, remote, local, репозиторий, маппер; черновик;
  `turn_storage_key`, `reference_urls`, `turn_local_reset`), `domain/` (`question*`,
  `answer_choice`, `answers_draft`, `question_round_outcome`, `questions_unavailable_failure`,
  три юзкейса S7), `presentation/questions/`, `router/questions_router.dart`,
  `di/questions_di_module.dart`; правки `restart_turn_use_case`, `turn_bloc`, `turn_command`,
  `turn_view`, `turn_router`, `turn.dart`, `pubspec.yaml`; тесты и `test/support/`.
- `modules/ui_kit` — `cards/question_card.dart`, `isMuted` в `sheet_option_row.dart` /
  `checklist_row.dart`, галерея паттернов, тесты, golden `patterns_*`.
- `modules/navigation` — `questions_screen_wrapper.dart`, `questions_router_impl.dart`,
  `turn_router_impl.dart`, `app_router(.gr).dart`, `result_stub_screen.dart`; удалён
  `questions_stub_screen_wrapper.dart`; `questions_flow_test.dart`, `app_router_test.dart`.
- `modules/situation` — `submit_situation_use_case.dart` и тест.
- `packages/common_base` — `app_ru.arb` + сгенерированная локализация.
- `lib/di/core_di_module.dart`, `test/di/core_di_module_test.dart`.
- `mockoon/alimentgo_mock.json`, `docs/decisions.md`, `docs/followups.md`,
  `docs/open-questions.md`, `docs/design.md`, `docs/install.md`, `CLAUDE.md`.

## Проверка
- analyze: `fvm dart run melos run analyze` — чисто (включая `check_ui_kit`).
- test: `fvm dart run melos run test` — зелёные `case_data` 52, `turn` 130 (было 64),
  `situation` 95, `navigation` 65, `intake`, `common_base`, `network`, `tokens`,
  `debug_service`, `alimony_core`, `core_contracts`; приложение (`fvm flutter test test`) 49.
  **Красные — только golden `auth` (5 файлов) и `ui_kit` (7 файлов: badges, blocks, buttons,
  lists, navigation, theme ×2)**: падали и до задачи, пакеты не тронуты или тронуты без
  изменения вида; дрейф рендеринга (для `auth` — известный, в памяти проекта). На чистом
  `staging` `ui_kit` отдельно не перепроверял.
- Golden, обновлённые осознанно: `ui_kit/test/patterns/goldens/patterns_{light,dark,large_text}.png`
  (в секцию добавлены четыре `QuestionCard`, окно снимка увеличено); новые —
  `turn/test/presentation/questions/goldens/questions_{empty,answered,error}.png` (светлая, D48).
- **На устройстве:** iOS Simulator iPhone 17 Pro, debug `FLAVOR=dev`, сервер
  `custom http://127.0.0.1:5054` (Mockoon), «Встроенные моки» выключены. Прогнано: вход →
  анкета → S5 (`need_info`) → S6 → S7 раунд 1 (`single`, `multi`, «Не знаю» у `multi`) →
  S6 → S7 раунд 2 (`single` + три неподдерживаемых типа, «Не знаю») → S6 → заглушка S8.
  В Alice: тела `answers` верные (`"unofficial"`, `["other"]`, `null`), `Idempotency-Key`
  есть, банк запрошен один раз — второй раунд из кэша. Mockoon-сценарии проверены curl'ом.
- **Не прогнано на устройстве:** Android; черновик после перезапуска приложения и возврат
  на S7 (в графе нет пути назад на S7 — только тестами); экран ошибки банка; нет сети при
  отправке; `409 turn_in_progress` с S7; `unknown` у `single` (покрыто flow-тестом навигации).
- Харнесс: не запускался — задача не трогает промпт, валидатор и контракт хода
  (`contract_version` не меняется); ключа модели нет (Q1).

## Ревьюверу смотреть особо
- **Смена сигнатуры `createTurn`** — риск №1 плана: запуск хода с S5. Тесты `situation`
  и `situation_flow_test` зелёные, отдельный коммит `b20ee30`.
- **Атомарность черновика без очереди** (`AnswersDraftRepositoryImpl`) — держится на том,
  что `LocalStorageImpl.setString` синхронно обновляет кэш `SharedPreferences` до `await`.
- **`TurnRouter.openResult(turnId)`** — `turnId` берётся из `Turn.id` / `state.target`;
  после «Повторить сейчас» это новый ход.
- **Mockoon `request_number`** — счётчик на весь запуск Mockoon: стадии S6 у `mock-need-info*`
  видны только в первом прогоне (записано в `install.md`).
- **`QuestionsHarness`**: ответ загрузки создаётся в `thenAnswer`, а не заранее — `Future` из
  `setUp` живёт вне fake-async зоны, и `pumpAndSettle` его не дожидается.

## Известные ограничения / TODO
- Типы `text`, `number`, `date`, `period`, `region` — только «Не знаю» (followups §12).
- Тексты-черновики ⏳ Q36: пояснение у неподдерживаемого типа, экран ошибки, «Выбрать».
- **UX, дизайнеру:** у карточки без поля отмеченное «Не знаю» — серый текст на месте синей
  ссылки, а пояснение над ним всё ещё просит «Отметьте «Не знаю»»; отличие — только цветом.
  Видно на симуляторе; кандидат в Q36 / Q24.
- Раунд 3 из 3 без предупреждения — ⏳ Q35.
- Банк вопросов в Mockoon и фикстурах — наши заглушки, не банк клиента 🔒.
- **Вне задачи:** Mockoon `POST …/turns`, ответ `turn_in_progress` (слово `busy`) отдаёт
  статус **200**, а не 409 (с AG-0011) — сценарий `busy` против Mockoon, скорее всего,
  не работает. Правка — одна строка.
- Эндпоинты `/question-bank` и `POST …/turns` — `proposed`, до подтверждения бэкендом.
