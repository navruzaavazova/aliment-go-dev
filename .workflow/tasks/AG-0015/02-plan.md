# План реализации — AG-0015

## Подход

S8 — новый фичевый модуль `modules/plan`: один экран, три состояния (S8, S8-wait, S8-stop),
состояние выбирается по данным хода. Экран собирает три источника: ход (`getTurn`, `case_data`),
дело (`getCase`, `case_data`, поднят в `proposed` на анализе) и каталог (`getCatalog`, новый
доменный модуль `modules/reference`). Все эндпоинты — `proposed`, Remote-реализации и моки по ним.

Ключевые решения:

- **Контракт без `contract_version`.** `contract/` ещё нет — по D44 схема правится на месте
  в `openapi.yaml`, `schema_version` не меняется, изменение — запись D54 в `decisions.md` и
  отдельный коммит `contract:`. Анализ просил новую `contract_version` — это расходится с D44,
  следуем D44.
- **Модели плана — в `alimony_core`** (модели контракта, `json_serializable`), как `Facts`.
  Разбор `Turn.result` → `ReadyTurnResult` / `StopTurnResult` — в `case_data` (D53).
- **Сроки — `WorkingDayCalendar` + `DeadlineResolver` в `alimony_core`.** Календарь 2026 —
  Dart-константа в ядре: чистый Dart не читает Flutter-ассеты, а константа работает в
  приложении, харнессе и будущем бэкенде. Обновление — PR (Q12). Альтернатива — JSON в ассетах
  с загрузчиком во Flutter-слое — отвергнута: асинхронная загрузка и лишняя точка отказа ради
  файла, который меняется раз в год.
- **Правило даты** (день 0 и `refusal`) — простейшее чтение контракта, неясное — ⏳ Q41:
  - день вручения — день 0; дата = N-й рабочий день после него; `calendar_days` — N суток без переноса;
  - `from: delivery` → `delivered_at` подачи; `from: refusal` → `response_at` подачи, если
    `response: refusal`; иначе даты нет, срок относительный;
  - несколько подач с одним `template_id` — самая свежая по `submitted_at`;
  - дата вне покрытых календарём лет → `null` → срок относительный.
- **`modules/reference` сейчас**, как записано в D53: банк вопросов переезжает из `turn`,
  каталог добавляется рядом с тем же кэшем по `version`. Альтернатива — каталог в `plan/data`
  с переносом позже — отвергнута: это молчаливый пересмотр D53.
- **Группировка шагов, статусы строк, метрики** — логика показа, живёт в `plan/domain`,
  не в ядре. Даты — в ядре: тот же расчёт нужен бэкенду для `elapsed_working_days`.

## Шаги

### 1. Контракт и доки — коммит `[AG-0015] contract: phase, submission_template_id`

- `docs/api/openapi.yaml`:
  - `PlanStep.phase` (`enum [now, later, if]`, в `required`), описание — «`if` ⇔ `condition` не null», Q37;
  - `Deadline.submission_template_id` (`TemplateId | null`), описание по диффу из анализа;
  - `Turn.completed_at` — описать в схеме (в примерах уже есть), `type: [string, 'null']`, `date-time`;
  - оба новых поля — `x-pii: false`.
- `docs/decisions.md` — D54: новые поля и зачем; почему без `contract_version` (D44);
  календарь константой в ядре; правило даты (день 0, `refusal`) до ответа Q41;
  `modules/reference` по D53; S8 в `modules/plan`, три состояния по данным.
- `docs/architecture.md` §7.6 (поля плана) и §7.7 (проверки валидатора: `phase` из перечня;
  `phase: if` ⇔ `condition != null`; `submission_template_id` — из каталога). Кода
  `TurnValidator` в задаче нет — только документ.
- `docs/architecture.md` §6 — как клиент считает дату (день 0, `refusal`, ⏳ Q41).
- `docs/open-questions.md` — Q41: день 0 отсчёта и перенос, если последний день
  выпал на выходной (клиент).

### 2. Ядро `modules/alimony_core`

- `lib/models/plan/`: `Plan` (поля `PlanContent` + `id`, `caseId`, `turnId`, `version`,
  `stale`, `createdAt`, `missingFields: Map<String, List<String>>`), `PlanStep`,
  `StepCondition`, `Deadline`, `PlanDocument`, `PlanWarning`.
- `lib/models/enums/`: `PlanAlgorithm`, `PlanPhase`, `StepKind`, `DeadlineKind`,
  `DeadlineFrom`, `StopReason` — у каждого `unknown` через `unknownEnumValue`.
  Образец — существующие `enums/*.dart`.
- `lib/domain/working_day_calendar.dart`: `WorkingDayCalendar` — на вход данные календаря;
  `DateTime? addWorkingDays(DateTime from, int days)` — `null`, если путь выходит за покрытые
  годы; `addCalendarDays`.
- `lib/calendar/ru_production_calendar_2026.dart` — праздники и перенесённые рабочие дни
  2026 (источник — Q12, вручную, как записано в CLAUDE.md).
- `lib/domain/deadline_resolver.dart`: `DateTime? resolve(Deadline, Facts)` — правило из «Подхода».
- Экспорт в `alimony_core.dart`, `fvm dart run melos run gen`.
- Unit-тесты: разбор моделей (включая неизвестные enum → `unknown`), календарь (обычные дни,
  праздники, переносы, граница года → `null`), резолвер (нет подачи, нет `delivered_at`,
  `refusal` с/без `response_at`, несколько подач, `calendar_days`).

### 3. `modules/reference` — отдельный коммит

- Новый модуль (зависит от `common_base`, `core_contracts`, `network`), в workspace и melos.
- Переезд из `modules/turn` без смены поведения: `question_bank_*` (entity, repository interface
  + impl, remote/local data sources, DTO, mapper), `reference_urls.dart`, ключ кэша банка из
  `turn_storage_key.dart` (строку ключа не менять), тесты банка. `LoadQuestionRoundUseCase`
  и `Question`-сущности экрана остаются в `turn`, импорт — из `reference`.
- Каталог: `Catalog` / `CatalogItem` (entity: `id`, `title`, `hasTemplate`, остальные поля DTO
  не маппим, пока не нужны), `CatalogRepository` — `getCatalog({Set<String> ensureIds})`:
  кэш в `LocalStorage` по `version`, перезапрос, если какого-то id нет в кэше. Кэш и перезапрос —
  тот же механизм, что у банка; общее вынести, если дублируется больше пары методов.
- `ReferenceDiModule` в корневом скоупе (`lib/app_bootstrap.dart`); `QuestionsDiModule`
  берёт репозиторий банка оттуда.
- Тесты: перенесённые тесты банка зелёные; каталог — кэш, перезапрос, отсутствующий id, ошибка сети.

### 4. `modules/case_data`

- `CaseRepository.getCase({required String caseId})` → `Case`; `CasesRemoteDataSource.getCase`,
  маппинг — существующий `CaseMapper`/`CaseResponse`; `404 case_not_found` → `ServerFailure`
  с кодом, как у ходов. Дело в памяти, не кэшируется, в prod-логи не пишется (есть ПДн).
- `TurnResult`: `ReadyTurnResult(plan: Plan)`, `StopTurnResult(reason: StopReason)`;
  `message` модели не маппим (на экран не идёт). `UnsupportedTurnResult` остаётся для битого
  и незнакомого. Снять `TODO` в `turn_result.dart`.
- `TurnResponse` / `Turn`: `completedAt`.
- Тесты: `turn_mapper_test` (ready, stop, битый plan → unsupported), `cases_remote_data_source_test`,
  `case_repository_impl_test` для `getCase`.

### 5. Кит `modules/ui_kit`

- `cards/step_card.dart` — `StepCard`: номер в круге, заголовок `rowStrong`, тело `caption`,
  слот бейджа (`WaitBadge`), слот строк документов под разделителем.
- `lists/condition_row.dart` — `ConditionRow`: «**{условие}** → {что делаем}, N документов»;
  вариант на `neutralTintFill` для S8-wait.
- `DocRow` — проверить варианты `ready` (`check_circle` + `download`), `missing` (`edit_note` +
  `StatusPill` «НУЖНЫ ДАННЫЕ»), без иконки справа (`has_template: false`); дописать недостающее.
  Название — до трёх строк, без обрезки.
- Галерея — примеры; golden компонентов; `docs/design.md` — новые компоненты.

### 6. `modules/plan`

- **Domain:**
  - `PlanTarget(caseId, turnId)`;
  - `LoadPlanUseCase` — параллельно `getTurn` + `getCase`, затем каталог с `ensureIds` из плана;
    результат — sealed `PlanOutcome`:
    - `PlanReady(PlanScreenData)` — шапка (алгоритм, `Case.title`, `plan.createdAt`), резюме +
      метрики, предупреждения, допущения, группы шагов, флаг `hasDocuments`;
    - `PlanStopped(reason, caseTitle, completedAt, previousText)`;
    - `PlanNotAvailable` — ход не `ready` и не `stop` → к делу;
  - ошибки: сеть/сервер → `Failure` с повтором; `404` хода или дела → без повтора;
  - `PlanGrouping` (чистые функции): `now` / `later` / `if` по `phase`, `unknown` → `now`;
    пустые группы не возвращаются; статус строки: `missing_fields[id]` непуст → `missing`,
    иначе `ready`; `hasTemplate: false` → `noTemplate`; id не в каталоге → строка скрыта;
    дата шага — `DeadlineResolver`; бейдж — только `kind: wait` с датой; метрика
    «ближайший срок» — минимальная посчитанная дата или «—».
- **Presentation:** `PlanBloc` (загрузка, повтор, команды навигации — как `TurnBloc` / `QuestionsBloc`),
  `PlanScreen` (`_screen.dart` с DI), `PlanView` для S8 и S8-wait (различие — наполнение и
  липкая панель), `PlanStopView`, состояния загрузки (`PlanSkeleton`) и ошибки.
  Слои в порядке SPEC §3, пустой слой не рисуется вместе с заголовком.
- **Router:** `PlanRouter` — `openCase`, `editSituation({caseTitle, previousText})`,
  `openDocument(templateId)` (заглушка S9), `findLawyer` (заглушка, Q40). Заглушки кнопок
  «Скачать все», `download`, «Ситуация изменилась», «Это не так» — тост/no-op через команду блока.
- **DI:** `PlanDiModule` (скоуп экрана).

### 7. Навигация, ARB, моки, доки

- `modules/navigation`: `PlanScreenWrapper` (`caseId`, `turnId`), `PlanRoute` `/plan`
  под `authGuard` вместо `PlanStubRoute`; удалить `plan_stub_screen_wrapper.dart` и строки
  `stubPlan*` (если `ResultStubScreen` больше никем не используется — тоже).
- `TurnRouterImpl`: `ready` / `stop` → `PlanRoute(caseId, turnId)`.
- `PlanRouterImpl`: «назад» → `replaceAll([CasesStub, CaseHubStub(caseId)])`;
  «Изменить ответ» → `replaceAll([CasesStub, CaseHubStub(caseId),
  Situation(SituationArgs.existing(caseId, caseTitle, previousText))])`.
- ARB (`packages/common_base`): тексты SPEC §6; черновики стопа (⏳ Q38) и шести алгоритмов
  (⏳ Q39) с пометками; заголовки групп с плюрализацией счётчика.
- Mockoon: `GET cases/:case_id` (дело с `title`, подачей с `delivered_at` в 2026, текстом
  ситуации; `mock-case-gone` → 404); `GET catalog` (вкл. `has_template: false`);
  `mock-ready` — с документами, `missing_fields`, группами и `phase`; `mock-ready-wait` —
  без документов, шаг `wait` с `submission_template_id`; `mock-stop` × 3 `reason_code`.
- `CLAUDE.md`: `reference` в структуре, AG-0015 в перечне сделанного; `docs/design-documentation.md`
  при расхождении с реализованным.

## Затрагиваемые модули и файлы

- `docs/api/openapi.yaml`, `docs/decisions.md` (D54), `docs/architecture.md` §6, §7.6, §7.7,
  `docs/open-questions.md` (Q41), `docs/design.md`, `CLAUDE.md`
- `modules/alimony_core` — модели плана, enum'ы, `WorkingDayCalendar`, календарь 2026, `DeadlineResolver`
- `modules/reference` — новый: банк вопросов (перенос), каталог
- `modules/turn` — удаление перенесённых файлов, импорты, `QuestionsDiModule`
- `modules/case_data` — `getCase`, `TurnResult`, `Turn.completedAt`, маппер
- `modules/ui_kit` — `StepCard`, `ConditionRow`, `DocRow`, галерея
- `modules/plan` — новый
- `modules/navigation` — враппер, роут, `TurnRouterImpl`, `PlanRouterImpl`, удаление заглушки
- `packages/common_base` — ARB
- `lib/app_bootstrap.dart` — `ReferenceDiModule`
- `mockoon/alimentgo_mock.json`
- корневой `pubspec.yaml` — workspace

## Вне scope

- S9, скачивание одного документа и «Скачать все» (AG-0016)
- «Ситуация изменилась», «Это не так» (AG-0017)
- «Как найти юриста» (Q40) — заглушка
- Вход с S3, `GET /plan`, пометка `stale`
- Статус строки `pending` (Q23)
- Сворачивание тела шага
- Код `TurnValidator` и `PromptBuilder`, харнесс — только описание проверок в §7.7
- Подсветка ответа на S5 после стопа
- Календарь за пределами 2026

## Риски и запасные варианты

- **Календарь 2026.** С 2027 даты станут относительными (экран не падает, «—» и без бейджа).
  Нужна followup-задача на обновление и источник (Q12) — записать в `docs/followups.md`.
- **Правило даты (Q41).** Если клиент ответит иначе — правится `DeadlineResolver` и его тесты,
  экран не трогается.
- **Переезд банка вопросов** может задеть S7. Запасной путь — отдельный коммит, прогон тестов
  и golden `turn` до и после; при проблемах коммит откатывается, каталог временно живёт
  в `plan/data` с записью в D54.
- **`phase` без правил клиента (Q37).** Группа «ПОТОМ» проверяется только на моке.
- **Черновые тексты** стопа и алгоритмов попадут в golden-снимки — принимать по ним тексты нельзя.
- **Контракт только на Mockoon.** `phase` и `submission_template_id` не проверены живой моделью.

## Критерии готовности

- S6 → S8 по `ready` и `stop`; состояние выбирается по данным: `stop` → S8-stop, пустые
  `documents` → S8-wait, иначе S8.
- Шапка: подпись алгоритма (`unknown` — без неё), «{`Case.title`} · план от {дата}»;
  S8-stop — «Разбор остановлен», «{title} · {`completed_at`}».
- Слои в порядке SPEC §3, пустые не рисуются; счётчик группы = числу шагов.
- Дата и бейдж «ОТВЕТ ДО» — только при подаче с датой в 2026; иначе относительный срок и «—».
- Строки документов: `missing` / `ready` / без иконки при `has_template: false`; неизвестный
  id скрыт.
- Ошибки: нет сети → «Повторить»; 404 хода или дела → без повтора, выход к делам; ход не
  `ready`/`stop` → к делу.
- «Назад» → S3 без S6/S7 в стеке; «Изменить ответ» → S5 с прошлым текстом.
- Тесты: unit ядра (модели, календарь, резолвер), `reference`, `case_data`, `LoadPlanUseCase`,
  группировка; `blocTest` `PlanBloc`; widget — каждое состояние, пустые слои, `unknown`,
  ошибки; golden (светлая тема) — S8, S8-wait, S8-stop, 360×640 и удвоенная строка; golden
  компонентов кита; тесты S7 после переезда банка зелёные.
- `fvm dart run melos run analyze` и `fvm dart run melos run test` зелёные (известные падения
  golden auth не трогаем).
- На устройстве против Mockoon: `mock-ready`, `mock-ready-wait`, три `mock-stop`, 404 дела,
  без сети.
- Доки обновлены: D54, §6/§7.6/§7.7, Q41, `design.md`, `CLAUDE.md`.
