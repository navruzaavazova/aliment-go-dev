# Заметки разработки — AG-0015

Ветка `feature/AG-0015`, 10 коммитов от `staging`, по шагу плана на коммит; контракт — отдельным
коммитом `afc67f9 [AG-0015] contract: …`.

## Что сделано

- **Шаг 1 · контракт и доки** (`afc67f9`). `PlanStep.phase` (`now | later | if`, обязательное)
  и `Deadline.submission_template_id` (`TemplateId | null`, необязательное) в `openapi.yaml`,
  оба `x-pii: false`. D54; architecture §6 (правило даты), §7.6 (поля), §7.7 п. 2 (три проверки
  валидатора — только текст, кода валидатора нет); Q41 (правило даты); `followups.md` §13.
  В коммит ушли и правки аналитика: `GET /catalog`, `GET /cases/{case_id}` → `proposed`, Q37–Q40.
- **Шаг 2 · `alimony_core`** (`9d9f11b`). Модели `Plan`, `PlanStep`, `StepCondition`, `Deadline`,
  `PlanDocument`, `PlanWarning`; enum'ы `PlanAlgorithm`, `PlanPhase` (`if` → `conditional`),
  `StepKind`, `DeadlineKind`, `DeadlineFrom`, `StopReason` — у всех `unknown`.
  `Facts.situation` (только `text`). `WorkingDayCalendar` (день 0 — дата отсчёта; путь за
  покрытые годы → `null`), календарь 2026 константой, `DeadlineResolver`.
- **Шаг 3 · `modules/reference`** (`56a75df`, `963c514`). Банк вопросов переехал из `turn`
  без смены поведения, строка ключа кэша прежняя (`turn_question_bank`). Каталог:
  `CatalogRepository.get(ensureIds:)` — кэш по `version`, перезапрос при незнакомом id.
  Общий кэш — `JsonCache<T>`. `ReferenceDiModule` — в `CoreDiModule`.
- **Шаг 4 · `case_data`** (`956732c`). `getCase` (`404` → `CaseNotFoundFailure`);
  `ReadyTurnResult(plan)`, `StopTurnResult(reason)` — `message` стопа не маппится; битый
  план → `UnsupportedTurnResult`; `Turn.completedAt`.
- **Шаг 5 · кит** (`ddad89e`, `df76483`). `StepCard`, `ConditionRow`; `DocRow.ready`,
  `DocRow.missing`, `onTap` с тач-зоной 48. Сверх плана: `SummaryCard`, `WarningCard`,
  `ExplanationCard`, `MetricItem.isMuted`. Галерея, виджет-тесты, golden `plan_step_cards`,
  `plan_cards`, `design.md`.
- **Шаг 6 · `modules/plan`** (`cad545c`). `LoadPlanUseCase` → `PlanReady | PlanStopped |
  PlanNotAvailable`; `PlanGrouping` (группы, статусы строк, даты, бейдж, метрики);
  `PlanBloc` (`loading | plan | stop | error`); `PlanView` — S8, S8-wait, S8-stop, скелет,
  ошибка. ARB: 51 строка S8, `AppDateFormat.dayMonth` / `dayMonthShort`.
- **Шаг 7 · навигация, Mockoon, доки** (`4812b41`, `86bb730`). `PlanRoute /plan (caseId,
  turnId)` под `authGuard` вместо `PlanStubRoute`; `TurnRouterImpl`: `ready`/`stop` → S8;
  `PlanRouterImpl`. Строки `stubPlan*` удалены. Mockoon: `GET cases/{case_id}`,
  `GET catalog`, ходы `mock-ready` (полный план), `mock-ready-wait`, `mock-stop-scope`,
  `mock-stop-appeal`. `install.md`, `design-documentation.md`, `CLAUDE.md`.

## Отклонения от плана

| Пункт плана | Что сделано вместо | Почему |
|---|---|---|
| Анализ: новая `contract_version` | Схема правится на месте, без версии; D54 + отдельный коммит | так решено в плане по D44: `contract/` ещё нет |
| Шаг 2: `situation` в плане не было | `Facts.situation` с одним `text` | без этого «Изменить ответ» не получит прошлый текст: при разборе ветка терялась |
| Шаг 3: `Question`-сущности остаются в `turn` | `Question`, `QuestionOption`, `QuestionType` уехали в `reference` | на них держатся `QuestionBank` и DTO банка |
| Шаг 3: тесты банка — просто переносятся | Фикстура банка в `turn` собирается сразу из сущностей, JSON-фикстура — в `reference` | импорт между модулями — только через barrel; тестам `turn` не место в `data` чужого модуля |
| — | `navigation` получил `reference` dev-зависимостью | тестам графа нужен `ReferenceDiModule`, иначе падает S7 |
| Шаг 4: `404` дела → `ServerFailure` с кодом «как у ходов» | `CaseNotFoundFailure` | ходы на деле отдают `TurnNotFoundFailure`; экран разбирает ошибки по типу, а не по коду |
| Шаг 4: разбор `reason_code` — в маппере | `StopReason.fromWire` в ядре, на сгенерированной карте | не дублировать значения провода руками |
| Шаг 5: `DocRow` «до трёх строк» | Название не обрезается совсем | лимит в три строки при удвоенной длине обрезал бы текст, а SPEC требует «без обрезки» |
| Шаг 5: кит — `StepCard`, `ConditionRow`, `DocRow` | + `SummaryCard`, `WarningCard`, `ExplanationCard`, `MetricItem.isMuted` | экран не задаёт отступы числами; «—» по SPEC — `onSurfaceMuted`, а `MetricStrip` так не умел |
| Анализ: незнакомый алгоритм — «шапка без названия» | Заголовок — название дела, подзаголовок «План от {дата}» (новый черновой ключ) | `ScreenHeader back` требует подзаголовок |
| Анализ: `404 case_not_found` — «выход к делам» | «Вернуться к делу» → S3, как `404` на S6 | прецедент S6 и Q34; S3 пока заглушка |

## Ключевые решения

- **Состояние S8 определяется данными, а не флагом экрана.** `StopTurnResult` → S8-stop,
  `plan.documents` пуст → S8-wait, иначе S8.
- **Экран всё перечитывает сам.** Ход и дело — параллельно, потом каталог с `ensureIds` по
  `plan.documents` и `steps[].documents`. Роут несёт только `case_id` + `turn_id`.
- **«Повторить» добирает только недостающее.** `LoadPlanUseCase` держит пришедшие ход и дело в
  полях: он живёт в скоупе экрана (фабрика на блок). Дело нигде не кэшируется, в нём ПДн.
- **Приоритет ошибок.** `404` хода или дела важнее сетевой ошибки соседнего запроса: `404` —
  ошибка без «Повторить», сеть или `5xx` — с «Повторить», `401` и отмена — тишина.
- **Группы.** `phase: now` и `unknown` → «сейчас»; `later` → «потом», номер шага нейтральный;
  `if` с условием → «если» строкой-условием; `if` без условия (валидатор такое не
  пропустит) → «сейчас», чтобы шаг не пропал.
- **Строка документа.** `has_template: false` → `noTemplate`: без статуса и без тапа.
  Непустое `missing_fields[id]` → `missing`, иначе `ready`. Id, которого нет в каталоге, скрыт
  и в счётчике «документов» не участвует.
- **Сроки** (как договорились в чате).
  - Бейдж «ОТВЕТ ДО» — только у `wait` с посчитанной датой.
  - У остальных шагов со сроком — строка под телом шага: «до 12 октября» или «16 раб. дней
    с вручения» / «… с отказа».
  - «Ближайший срок» — минимальная посчитанная дата, иначе «—».
- **Правило даты** (⏳ Q41).
  - День вручения — день 0.
  - `working_days` — N-й рабочий день после него; `calendar_days` — N суток без переноса.
  - `refusal` — от `response_at`, только при `response: refusal`.
  - Из нескольких подач берётся самая свежая по `submitted_at`.
- **Заглушки.** `download`, «Скачать все», «Ситуация изменилась», «Это не так» → `PlanStubTapped`
  → `logger.info(… AG-0016/AG-0017)`, без тостов (новых текстов не сочиняем). S9 и «Как найти
  юриста» — пустые методы `PlanRouterImpl` с `TODO`.
- **Календарь** — константа `MMDD` в `alimony_core`: 2026 год, 247 рабочих дней. Выходные
  перенесены с 3 января на 9 января и с 4 января на 31 декабря; 8 Марта → 9 марта; 9 Мая →
  11 мая. Источник — Q12.
- **Mockoon.** Все ходы, которые перечитывают S7 и S8, отвечают по номеру запроса: 1–3 —
  `processing`, дальше всегда итог. Раньше `mock-ready`/`mock-stop` шли по кругу, и S8 при
  перечитывании получал бы `processing`.

## Затронутые файлы

- **Контракт и доки:** `docs/api/openapi.yaml`, `docs/decisions.md` (D54), `docs/architecture.md`
  §6/§7.6/§7.7, `docs/open-questions.md` (Q37–Q41), `docs/followups.md` §13, `docs/design.md`,
  `docs/design-documentation.md` (S8), `docs/install.md` (сценарии), `CLAUDE.md`.
- **`modules/alimony_core`:** `models/plan/*`, `models/enums/{plan_algorithm, plan_phase,
  step_kind, deadline_kind, deadline_from, stop_reason}.dart`, `models/situation.dart`,
  `models/facts.dart`, `calendar/*`, `domain/{working_day_calendar, deadline_resolver}.dart`,
  тесты.
- **`modules/reference`** — новый модуль: банк вопросов (перенос), каталог, `JsonCache`,
  `ReferenceDiModule`, тесты.
- **`modules/turn`:** удалены файлы банка, `TurnStorageKey` без `questionBank`,
  `QuestionsDiModule`, импорты, фикстуры тестов.
- **`modules/case_data`:** `getCase`, `CaseNotFoundFailure`, `TurnResult` (`Ready`/`Stop`),
  `Turn.completedAt`, `turn_mapper`, тесты.
- **`modules/ui_kit`:** `cards/{step_card, summary_card, warning_card, explanation_card}.dart`,
  `lists/{doc_row, condition_row}.dart`, `cards/metric_strip.dart`, галерея, тесты, golden.
- **`modules/plan`** — новый модуль.
- **`modules/navigation`:** `plan_screen_wrapper.dart`, `plan_router_impl.dart`,
  `turn_router_impl.dart`, `app_router.dart` (+ `.gr`), удалён `plan_stub_screen_wrapper.dart`,
  `test/routes/plan_flow_test.dart`, `pump_navigation.dart`.
- **`packages/common_base`:** ARB (`kit*`, `plan*`; `stubPlan*` удалены),
  `app_date_format.dart`, тест.
- **Корень:** `pubspec.yaml` (workspace: `reference`, `plan`), `lib/di/core_di_module.dart`,
  `mockoon/alimentgo_mock.json`.

## Проверка

- **analyze:** `fvm dart run melos run analyze` — чисто, включая `check_ui_kit`.
- **test:** `fvm dart run melos run test`.
  - Зелёные: `alimony_core` 46, `reference` 19, `case_data` 60, `plan` 54, `turn` 120,
    `navigation` 67, `common_base` 73, `intake` 267, `situation` 95, `core_contracts` 30,
    `network` 69, `tokens` 35, `debug_service` 76, приложение 49.
  - `auth` −27 и `ui_kit` −16 — известный дрейф golden-снимков рендеринга, падали и до задачи
    (на `staging` те же 16 в `ui_kit`).
- **Golden.**
  - Новые: `plan_{ready, wait, stop, narrow_doubled, stop_narrow, error}` (светлая тема, 402 × 874
    и 360 × 640), `ui_kit` — `plan_step_cards`, `plan_cards`. Все просмотрены глазами и сверены
    с референсом.
  - Пересняты осознанно: `patterns_{light, dark, large_text}` — в секцию галереи добавились образцы S8.
- **Тела Mockoon:** все ответы ходов и дела прогнаны через `TurnResponse`/`CaseResponse` →
  сущности: `ready` → `ReadyTurnResult`, `stop` → `StopTurnResult`, дело — с `delivered_at`
  и текстом ситуации.
- **На устройстве: не прогонялось.** Запустить приложение против Mockoon из сессии не было
  возможности. **Для тестировщика это блокер.** Прогнать в `FLAVOR=dev` против Mockoon:
  - любой текст на S5 → S8;
  - `wait` → S8-wait с «ОТВЕТ ДО 12 ОКТЯБРЯ»;
  - `stop` / `stop_scope` / `stop_appeal` → три S8-stop, «Изменить ответ» → S5 с текстом;
  - `404` дела — флажок «по умолчанию» на ответе `case_not_found`;
  - без сети — остановить Mockoon, S8-err с «Повторить».
- **Харнесс: не запускался.** Контракт хода вырос на `phase` и `submission_template_id`, а без
  ключа модели (⏳ Q1) прогон невозможен. Для тестировщика это блокер по модели: живая модель
  эти поля ещё не видела.

## Ревьюверу смотреть особо

- **Липкая панель S8 на 402 px встаёт столбиком** и занимает около 130 px. `StickyActionBar`
  даёт соседним кнопкам равную ширину, а «Ситуация изменилась» в половину не влезает. В макете
  companion узкий и стоит рядом с главной кнопкой. Кит не менял: нужен ответ дизайнера или
  отдельная правка `StickyActionBar`.
- **`LoadPlanUseCase` хранит состояние** (`_turn`, `_case`) — ради повтора «только
  недостающего». Корректно, пока DI регистрирует его фабрикой в скоупе экрана.
- **Битый план из `ready` глотается молча** и превращается в `UnsupportedTurnResult` → «к
  делу», без записи в лог. У маппера нет логгера — так же сейчас обходится битый `need_info`.
- **Бейдж «ОТВЕТ ДО» и строка «до …»** появляются, только если модель заполнила
  `submission_template_id`. Правила клиента этого поля не знают: на живой модели бейджа может
  не быть вовсе.
- **Текст шага и срок склеены в `StepCard.caption` через `\n`** — отдельного слота для срока
  в ките нет.
- **`if` без условия уходит в «сейчас»** — защита на случай, если валидатор пропустит такой шаг.
- **ARB:** 51 ключ S8, среди них черновики. Тексты стопа (⏳ Q38), названий алгоритмов (⏳ Q39), сроков
  «с отказа», «сутки», «до {дата}», `planSubtitleNoAlgorithm`, `kitDocDownload`: в описаниях
  ключей помечено, какие из них черновые. Они есть в golden-снимках — принимать тексты по
  снимкам нельзя.

## Известные ограничения / TODO

- **Календарь покрывает только 2026 год.** С 2027 года даты станут относительными, бейдж
  пропадёт (Q12, `followups.md` §13).
- **Правило даты ждёт ответа клиента** (Q41). Если ответ другой, правятся `DeadlineResolver`
  и его тесты, экран не трогается.
- **Группа «ПОТОМ» проверена только на моке** (Q37).
- **Заглушки:** S9, `download`, «Скачать все» (AG-0016); «Ситуация изменилась», «Это не так»
  (AG-0017); «Как найти юриста» (Q40). S3 тоже заглушка, поэтому «назад» и `404` ведут на неё.
- **Вне задачи:** вход на S8 с S3, `GET /plan`, пометка `stale`, статус `pending` (Q23).
- **`TurnValidator`:** проверки `phase` и `submission_template_id` описаны в §7.7, кода нет.
- **Бэкенд:** `x-status` у `GET /catalog` и `GET /cases/{case_id}` — `proposed`, ждёт
  подтверждения бэкенда.

## Исправления по ревью/тестам (итерация 1)

Коммиты `063b2c8`, `c1bb6ab`, `fa0c9b7`. Решения по двум важным пунктам согласованы с пользователем в чате.

### Исправлено

- **В1 · кэш каталога не обновлялся никогда** (`063b2c8`). Сверять `version` не с чем: `/meta` —
  `draft`, код по нему писать нельзя. Поэтому TTL.
  - `JsonCache` хранит конверт `{fetched_at, value}`; `CacheEntry.ttl` = 24 ч.
  - Кэш протух — перезапрос. Сервер не ответил — старый кэш, если в нём есть все `ensureIds`.
    Нужного id нет — ошибка наверх: без него строку не собрать.
  - Банк вопросов работает так же. Исключение: при `refresh: true` ошибка наверх, как раньше, —
    поведение S7 не меняется.
  - Кэш AG-0014 без конверта читается и считается протухшим.
  - «Сейчас» — `AppClock` / `SystemAppClock` в `core_contracts`; в тестах `FixedClock`.
  - D54 дополнен; `followups.md` §13 — сверка с `/meta` и сведение часов.
- **В2 · прошедший срок показывался как будущий** (`c1bb6ab`). `PlanGrouping.build(today:)`,
  «сегодня» — из `AppClock.today()` в `LoadPlanUseCase`.
  - Дата раньше сегодняшней — как непосчитанная: без бейджа, срок относительный.
  - «Ближайший срок» — только из будущих, иначе «—». Срок сегодня ещё не прошёл.
  - Заведён ⏳ Q42 (аналитик, дизайнер), дополнены architecture §6 и D54.
  - Тесты: группировка (прошёл, сегодня, ближайший из оставшихся) и виджет S8-wait с прошедшим
    сроком. Golden не менялись: «сегодня» в тестах — 25.09.2026, до срока 12.10.
- **Н1 · пустая подпись шага.** Нет ни тела, ни срока — `caption: null`, а не `''`. Виджет-тест.
- **Н2 · `hasDocuments` из сырого списка.** Считается по документам из каталога. План из одних
  неизвестных id — S8-wait, а не «0 документов» с «Скачать все». Тест группировки.
- **Н4 · битый итог хода без лога.**
  - `TurnMapper.toEntity({Logger? logger})`, `TurnRepositoryImpl` передаёт свой логгер
    (и в `getTurn`, и в `cancelTurn`).
  - Битый план — `warning('План хода … не по схеме', error, stackTrace)`.
  - Любой итог, который ушёл в `UnsupportedTurnResult`, — `warning('Итог хода … не разобран')`.
  - В плане и стопе данных дела нет (D6), `facts` в лог не попадают. Тесты маппера.
- **Н5 · нет `blocTest` на `401` и отмену.** Добавлены: состояние остаётся загрузкой, ошибки нет.

### Не исправлено осознанно

- **Н3 · документ плана без шага.** Это вопрос к контракту, а не к коду экрана. Заведён ⏳ Q43
  (аналитик, бэкенд): должен ли валидатор проверять `documents` ⊆ ∪ `steps[].documents`
  (architecture §7.7). До ответа экран считает документы как есть. Чекбокс в `04-review.md`
  не отмечен.

### Отклонения

- **Часы в `core_contracts` называются `AppClock`, а не `Clock`.** У `auth` и `intake` свои
  `Clock`, у `auth` — ещё и с `ticks()`. Общее имя давало неоднозначный импорт в обоих модулях,
  а переводить их на общий интерфейс в этой задаче — чужой код. Свести — `followups.md` §13.

### Затронутые файлы

- **`packages/core_contracts`:** `lib/src/time/app_clock.dart`, экспорт.
- **`modules/reference`:** `data/storage/json_cache.dart`, `data/data_source/*_local_data_source.dart`,
  `data/repository/{catalog,question_bank}_repository_impl.dart`, `di/reference_di_module.dart`,
  тесты репозиториев, `test/support/memory_storage.dart` (`FixedClock`, `cacheEnvelope`).
- **`modules/plan`:** `domain/plan_grouping.dart`, `domain/usecases/load_plan_use_case.dart`,
  `domain/entities/plan_screen_data.dart`, `di/plan_di_module.dart`,
  `presentation/plan_view.dart`, тесты и фикстуры (`PlanFixture.today`).
- **`modules/case_data`:** `data/mapper/turn_mapper.dart`,
  `data/repository/turn_repository_impl.dart`, `test/data/mapper/turn_mapper_test.dart`.
- **Доки:** `docs/decisions.md` (D54), `docs/followups.md` §13, `docs/open-questions.md`
  (Q42, Q43), `docs/architecture.md` §6, `CLAUDE.md` (Q42, Q1–Q43).

### Проверка

- **analyze:** `fvm dart run melos run analyze` — чисто.
- **test:** `fvm dart run melos run test`.
  - Зелёные: `plan` 62, `reference` 25, `case_data` 62, `alimony_core` 46, `turn` 120,
    `navigation` 67, `common_base` 73, `intake` 267, `situation` 95, `core_contracts` 30,
    `network` 69, `tokens` 35, `debug_service` 76, приложение 49.
  - `auth` −27 и `ui_kit` −16 — прежний дрейф golden, не от задачи.
- **На устройстве:** по-прежнему не прогонялось, это блокер для тестировщика. Добавился сценарий
  из ревью: в Mockoon сменить `version` и `has_template` каталога и проверить, что через сутки
  (или после очистки данных) строка документа обновилась. Протухание кэша вручную проверяется
  сменой даты устройства на +1 день.
