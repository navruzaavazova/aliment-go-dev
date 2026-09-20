# План реализации — AG-0009

Задача разрезана на две: **AG-0009 — контракт, ядро, данные и хранение** (этот план) и
**AG-0010 — экраны S4.1–S4.5**. Здесь не появляется ни одного экрана: заглушка `/intake`
с `AuthGuard` остаётся на месте и снимается в AG-0010.

## Подход

Анкета — не владелец своих полей: она заполняет состояние дела, которое потом читают
`cases`, `situation`, `turn` и `plan`. Отсюда три дома вместо одного:

- **`modules/alimony_core`** (новый, чистый Dart) — модели `facts`. Без Flutter намеренно:
  ядро переезжает на бэкенд, и сюда же позже придут `Pseudonymizer`, `TurnValidator`,
  `WorkingDayCalendar`.
- **`modules/case_data`** (новый, Flutter) — домен дела: `CaseRepository`, DTO и remote
  по двум эндпоинтам. Прецедент — `modules/tokens`: доменный модуль, не фича, от него
  зависят фичи, и запрет «фича → фича» не нарушается. Альтернатива «пока положить в
  `intake`, переехать потом» отвергнута: переезд стоит правки импортов в полутора десятках
  файлов и ревью, а модуль — десять минут.
- **`modules/intake`** — сама анкета. В этой задаче без `presentation`.

**Черновик анкеты и факты — разные модели.** `Facts` остаётся read-моделью ответа сервера,
а анкета держит свой `IntakeDraft`, где у поля три состояния: не заполнено, «не знаю»,
заполнено. Патч собирает маппер вручную, `Map<String, Object?>`, только по полям своего шага —
`json_serializable` не различает «`null` = не знаю» и «ключа нет = не дошёл», а на этой
разнице стоит вся семантика `facts` (RFC 7396). Альтернатива — sentinel-обёртка
`Undefined | Null | Value` во всех моделях контракта — отвергнута: шум во всём ядре ради
одного маппера.

**Local-first без очереди.** Шаг блокирует только локальная запись, отправка идёт фоном.
Очередь патчей и `connectivity_plus` не нужны: merge-patch идемпотентен, поэтому на каждом
шаге уходит патч **всего накопленного черновика**, и последний удачный запрос перекрывает
все пропущенные. Не ушло — флаг «не синхронизировано» в черновике, ретрай на следующем шаге,
на выходе из анкеты и на старте приложения.

**Дело создаётся отложенно.** Анкета стартует на локальном черновике без `case_id`;
`POST /cases` уходит при первой удачной попытке сразу с накопленными фактами, дальше `PATCH`.
Это отклонение от анализа — см. ниже.

### Отклонения от анализа (согласованы на стадии плана)

1. **`POST /cases` не на входе в S4.1, а при первой удачной отправке.** Анализ требует и
   «анкета работает офлайн целиком», и создание дела на входе в первый шаг — без сети это
   несовместимо: нет `case_id` — нет `PATCH`. Отложенное создание закрывает оба требования.
2. **`GET /cases/{case_id}` в `proposed` не переводится.** Сценарий «нет локального черновика →
   тянем факты с сервера» требует входа в анкету по существующему делу, а вход из S2 — задача
   модуля «Дело». По D36 эндпоинт переходит в `proposed` в задаче своей фичи; здесь он не нужен.
3. **`writ.type` не переименовывается.** Анализ просил согласовать значения с дизайном
   (`court_decision` против «Исполнительный лист»). Материалов клиента в репозитории нет
   (`rules/`, `catalog/`, `question_bank/` отсутствуют, `docs/client/` пуст), а
   `documents-spec.md` §4 уже печатает из этого поля «решение суда» и вешает на `court_order`
   условие шаблона. Решение суда и исполнительный лист — разные документы, значений может
   быть три или четыре; это юридическая логика (запрет 9). Enum остаётся как есть, подписи
   маппит экран в AG-0010, вопрос уходит клиенту как **Q28**.
4. **`alimony.mixed_variant` анкета не заполняет** — остаётся `null`. Поле встречается во всём
   репозитории дважды (определение в `architecture.md` §7.2 и схема), ни один плейсхолдер и ни
   одно правило валидатора на него не смотрят. `null` в фактах означает «модель может спросить» —
   вопрос дойдёт до S7 штатным путём. Расхождение с дизайном — **Q29**.

Ветка `feature/AG-0009` от `staging`, коммиты `[AG-0009] …`, squash при мерже (`docs/git.md`).

## Шаги

Каждый шаг — отдельный коммит; после каждого `fvm dart run melos run analyze` и
`fvm dart run melos run test` зелёные.

### 1. Контракт — `[AG-0009] contract: v1 — share строкой, fixed_since, cases proposed`

Отдельный коммит, как требует D28.

- `docs/api/openapi.yaml`, схема `Facts`:
  - `alimony.share`: enum `1/4 · 1/3 · 1/2` → `type: [string, 'null']`. Суд назначает любую
    долю (дети от разных браков, несколько взыскателей).
  - `alimony.fixed_since`: новое поле, `type: [string, 'null'], format: date, x-pii: false` —
    дата начала взыскания твёрдой суммы; экран S4.3 её спрашивает, поля в схеме нет.
  - В `description` схемы `Facts` — фраза про семантику: `null` — «не знаю» (модель может
    спросить), отсутствие ключа — «не заполнял». Сейчас там сказано только про `null`.
  - `writ.type` не трогаем; рядом комментарий со ссылкой на Q28.
- `x-status: proposed` с пометкой «AG-0009; ждёт подтверждения бэкенда» на `POST /api/v1/cases`
  и `PATCH /api/v1/cases/{case_id}/facts`. Остальные эндпоинты `cases` остаются `draft`.
- `mockoon/alimentgo_mock.json` — два роута по образцу шести существующих (порт 5054,
  `endpoint` без ведущего слэша):
  - `post api/v1/cases` → 201 `Case` (статус `draft`, `plan_status: none`, пустые `facts`
    со `schema_version: 1`); 401.
  - `patch api/v1/cases/:case_id/facts` → 200 `Case` с обновлёнными фактами; 404 (дело
    удалено с другого устройства); 422 (`detail.code`); 401.
- `docs/decisions.md` — три записи, ближайшие свободные номера (последний сейчас D43):
  - **D44** — семантика `facts`: `null` — «не знаю», отсутствие ключа — «не заполнял»;
    схема v1 правится на месте до появления `contract/`, каждое изменение — записью здесь.
  - **D45** — анкета local-first: черновик в `SecureStorage`, дело создаётся отложенно,
    патч уходит полным снимком черновика, очереди и `connectivity_plus` нет.
  - **D46** — доменные модули `alimony_core` и `case_data` по образцу `tokens`; фичи
    зависят от них, друг от друга — нет.
- `docs/open-questions.md` — **Q28** (виды исполнительного документа: лист, решение, приказ,
  нотариальное соглашение — сколько значений и как называются; владелец — клиент; задевает
  `Facts.writ.type`, `documents-spec.md` §2 и §4, экран S4.3) и **Q29** (`mixed_variant` `a`/`b`
  против «чипы + поле суммы» в дизайне; владелец — клиент). Последний занятый номер — Q27.

### 2. `modules/alimony_core` — модели фактов

- Новый чистый Dart-пакет по образцу `packages/core_contracts`: `pubspec.yaml`
  (`sdk: ^3.13.2`, `resolution: workspace`, без Flutter), `analysis_options.yaml` как у соседей,
  барель `lib/alimony_core.dart`.
  Зависимости теми же пинами, что в репозитории: `equatable: 2.1.0`, `json_annotation: 4.12.0`,
  `meta: 1.19.0`; dev — `test: 1.31.1`, `build_runner: 2.16.1`, `json_serializable: 6.14.1`.
- Регистрация в `workspace:` и `dependencies` корневого `pubspec.yaml`.
- `lib/models/` — только ветки, которые заполняет анкета: `Facts` (`schema_version`),
  `Creditor`, `Debtor`, `Child`, `Writ`, `Alimony`, `Enforcement`, `Osp`, `Debt`, `Submission`.
  Immutable, `Equatable`, `fromJson`/`toJson` — генератор (`melos run gen`), не человек.
- `lib/models/enums/` — `WritType`, `AlimonyKind`, `EnforcementStatus`, `YesNoUnknown`,
  `SubmissionChannel`, `SubmissionResponse` с `@JsonValue`. Неизвестное значение из JSON →
  `unknown`, не падение (`@JsonEnum(unknownEnumValue: …)`). Отдельно проверить
  `EnforcementStatus`: у него `unknown` есть в самой схеме как доменное значение — fallback
  и доменное значение совпадают намеренно, это фиксируется комментарием.
- `lib/domain/child_age.dart` — возраст ребёнка на дату и `isMinor`. Чистая функция:
  её же будет звать `Pseudonymizer`, когда приедет сюда.
- Тесты (`fvm dart test`): round-trip каждой модели, неизвестный enum → `unknown`,
  `null` не путается с отсутствием ключа при разборе, возраст на границе 18 лет и 29 февраля.

### 3. `modules/case_data` — домен дела

- Новый Flutter-пакет по образцу `modules/tokens` (тот же `pubspec.yaml` с точностью до
  зависимостей), в `workspace:` и `dependencies` корня. Зависит от `alimony_core`,
  `network`, `core_contracts`, `common_base`.
- `lib/data/case_urls.dart` — по образцу `modules/auth/lib/data/auth_urls.dart`, с doc-комментарием
  про `x-status: proposed`.
- `lib/data/dto/` — `CaseDto`, `CaseSummaryDto` (`json_serializable`), `case_id` как `String`.
- `lib/data/data_source/cases_remote_data_source.dart` — интерфейс + impl поверх
  `RestClientService` (образец — `AuthRemoteDataSourceImpl`, парсер `ObjectParser`):
  - `createCase(Map<String, Object?> facts)` → `POST`;
  - `patchFacts(String caseId, Map<String, Object?> patch)` → `PATCH` с
    `Options(contentType: 'application/merge-patch+json')` — метод `patch` в `RestClientService`
    уже есть.
- `lib/domain/repository_interfaces/case_repository.dart` + `lib/data/repository/case_repository_impl.dart`:
  возвращают `Result<AppFailure, Case>`; ошибки приходят из `NetworkErrorHandler` готовыми
  (`ServerFailure` с кодом при любом статусе кроме 401 — D42), своей иерархии не заводим.
- `lib/di/case_di_module.dart` по образцу `AuthDiModule`.
- Тесты: data source на `mocktail` поверх `RestClientService` — тело запроса, content-type,
  проброс 404 и 422.

### 4. `modules/intake` — domain

- Новый Flutter-модуль по образцу `modules/auth` (только `domain`, `data`, `di`), в workspace
  и `dependencies` корня. Зависит от `alimony_core`, `case_data`, `common_base`, `core_contracts`.
- `lib/domain/entities/`:
  - `field_value.dart` — sealed `FieldValue<T>`: `FieldEmpty` | `FieldUnknown` | `FieldFilled`.
    Только на необязательных полях с «Не знаю» (фактический адрес должника, начальник ОСП,
    дата рождения должника); обязательные поля остаются `String?`.
  - `intake_draft.dart` — черновик: поля пяти шагов, `caseId`, указатель шага, флаг
    «не синхронизировано», признак владельца (id пользователя — против чужого черновика,
    пережившего переустановку в iOS keychain), `toJson`/`fromJson`.
  - `intake_step.dart` — enum шагов с прогрессом 0,2 · 0,4 · 0,6 · 0,8 · 1.
  - `intake_mode.dart` — `survey` | `editBlock`. Режим правки одного блока из S3 закладывается
    сразу, подключается в задаче модуля «Дело»; иначе переписывать все пять экранов.
  - `sync_outcome.dart` — sealed `SyncOutcome`: `synced` | `deferred` | `caseGone`.
- `lib/domain/repository_interfaces/intake_draft_repository.dart`, `lib/domain/services/intake_sync_service.dart`.
- `lib/domain/usecases/` (`UseCase<T, P>` из `core_contracts`): `ReadIntakeDraftUseCase`,
  `SaveIntakeStepUseCase` (локальная запись + фоновая синхронизация), `SyncIntakeDraftUseCase`
  (ретрай), `ClearIntakeDraftUseCase`.
- `lib/domain/legal_share.dart` — доля по закону от числа несовершеннолетних (один — 1/4,
  двое — 1/3, трое и больше — 1/2). Подсказка экрана, в `facts` не пишется; формулировки
  клиента, не наши.
- Тесты: прогресс шагов, `FieldValue`, `legal_share` на границах.

### 5. `modules/intake` — data

- `lib/data/storage/intake_storage_key.dart` — по образцу `AuthStorageKey`.
- `lib/data/repository/intake_draft_repository_impl.dart` — весь черновик одной JSON-строкой
  в `SecureStorage` (ФИО, адреса и дети — ПДн). Образец — `RegistrationDraftRepositoryImpl`.
  Битый JSON, чужой владелец и ошибка чтения дают пустой черновик, а не исключение.
- `lib/data/mapper/facts_patch_mapper.dart` — `IntakeDraft` → `Map<String, Object?>` вручную:
  заполненное поле — значение, «не знаю» — `null`, не заполненное — ключа нет; `children`
  уходит массивом целиком (массивы merge-patch заменяет целиком). Отдельный метод — патч
  одного шага (для `editBlock`), отдельный — полный снимок (для фоновой отправки).
- `lib/data/service/intake_sync_service_impl.dart`: нет `caseId` → `createCase` с полным
  снимком и сохранение `caseId` в черновик; есть → `patchFacts` полным снимком.
  `NoConnectionFailure` → `deferred` (до UI не доходит, флаг остаётся), 404 → `caseGone`,
  422 → лог в дебаг-ленту и `synced` (анкету не блокируем: это наш баг, не ошибка человека),
  401 сюда не доходит — его разбирает `AuthInterceptor` и `SessionExpiredHandler`.
- Тесты — ядро задачи:
  - маппер: три состояния поля в одном патче, массив детей целиком, патч шага не тянет
    чужие поля, `fixed_since` и строковый `share`;
  - репозиторий: пустое хранилище, битый JSON, чужой владелец, round-trip черновика;
  - sync-сервис: `POST` без `caseId` → `PATCH` после, `deferred` без сети, `caseGone` на 404,
    422 не блокирует, повторный вызов после `deferred` отправляет полный снимок.

### 6. DI и сброс — `[AG-0009] intake: DI и сброс черновика`

- `lib/di/intake_di_module.dart` по образцу `AuthDiModule`: data и domain, `CaseDiModule`
  в `dependencies`. Блоки добавит AG-0010.
- `modules/auth/lib/data/service/auth_local_reset.dart` — добавить чистку черновика анкеты
  (пункт «Сбросить сессию» в дебаг-меню). Зависимость `auth → intake` недопустима, поэтому
  сброс собирается в корне: либо `AuthLocalReset` принимает список «сбрасываемых» из
  `CoreDiModule`, либо в `lib/core/debug_session_reset.dart` добавляется второй участник —
  выбрать при реализации, второе проще и ближе к тому, как файл устроен сейчас.

### 7. Проверка против Mockoon

- Поднять окружение (`docs/install.md`), проверить оба роута curl'ом: `POST` отдаёт `case_id`,
  `PATCH` принимает `application/merge-patch+json` и отвечает `Case`.
- Прогнать путь данных без экранов — временный дебаг-пункт или тест на реальном
  `RestClientService` против Mockoon; в репозиторий такой тест не коммитим, это ручная проверка.

### 8. Доки

- `CLAUDE.md`: `modules/alimony_core` и `modules/case_data` в дереве репозитория и в правиле
  зависимостей (`modules/*` → `case_data` → `network`/`common_base` → `core_contracts`).
  Там же — расхождение нумерации: номер AG-0009 в CLAUDE.md сейчас числится за чисткой
  упоминаний предпроекта (`docs/followups.md` §7); привести к реальности.
- `docs/followups.md` §6 (карточка про `draft`-эндпоинты) — отметить, что два эндпоинта `cases`
  закрыты этой задачей.

## Затрагиваемые модули и файлы

**Новое:**
- `modules/alimony_core/` — модели фактов, `child_age`, тесты.
- `modules/case_data/` — `CaseRepository`, DTO, remote, DI, тесты.
- `modules/intake/` — `domain`, `data`, `di`, тесты (без `presentation`).

**Правится:**
- `pubspec.yaml` — три пакета в `workspace:` и в `dependencies`.
- `docs/api/openapi.yaml` — `Facts`, `x-status` двух эндпоинтов.
- `mockoon/alimentgo_mock.json` — два роута.
- `docs/decisions.md` (D44–D46), `docs/open-questions.md` (Q28, Q29), `docs/followups.md`, `CLAUDE.md`.
- `lib/core/debug_session_reset.dart` либо `modules/auth/lib/data/service/auth_local_reset.dart` — сброс черновика.

**Переиспользуется без изменений:** `RestClientService.patch` и `NetworkErrorHandler`
(`packages/network`), `Result` / `AppFailure` / `UseCase` / `Logger` (`packages/core_contracts`),
`SecureStorage` и `StorageKey` (`packages/common_base`), `BaseDiModule`, `AuthInterceptor`
и `SessionExpiredHandler` (401 разбирается там, не в анкете).

## Вне scope

- Весь `presentation`: экраны S4.1–S4.5, блоки, ARB, роуты и роутеры, снятие заглушки
  `IntakeStubScreen` и перенос `AuthGuard` — AG-0010.
- Компоненты кита `PickerField`, поле даты и поле суммы — AG-0010 (решено: в `ui_kit`).
- S4.5 со списком подач, форма подачи, справочник ОСП, диалог «дело удалено» — отдельные задачи.
- `GET /cases/{case_id}` и вход в анкету по существующему делу — задача модуля «Дело».
- Ветки `Facts` вне анкеты: `liability`, `property`, `debtor_profile`, `payments`,
  `bailiff_work`, `situation`, `known_addresses`, `employer`.
- `Pseudonymizer`, `TurnValidator`, `PromptBuilder`, `contract/` с JSON Schema.
- Модели задача не касается: в анкете нет свободного текста, уходящего в модель, и нет
  путей к ней — ни `PromptBuilder`, ни харнесс здесь не участвуют.

## Риски и запасные варианты

- **`Facts` без половины веток.** Модель работает как read-модель, неизвестные ветки при
  разборе теряются. Сейчас безопасно (патч строится из `IntakeDraft`, а не из `Facts`), но
  когда придёт `turn`, это надо помнить. Запасной вариант, если потеря окажется мешающей, —
  держать в `Facts` сырой `Map` остатка и склеивать при сериализации.
- **`SecureStorage` между установками.** На Android черновик исчезает после восстановления
  из бэкапа, на iOS keychain переживает переустановку и может отдать чужой черновик. Первое
  закрывается правилом «не прочитали — черновика нет», второе — признаком владельца в самом
  черновике; полная проверка возможна только в AG-0010, когда появится вход в анкету.
- **`modules/case_data` — ставка** на то, что `cases`, `situation` и `plan` будут читать те же
  модели. Не оправдается — модуль схлопывается обратно в `intake` дешевле, чем разносится потом.
- **Q28 и Q29 остаются открытыми.** На эту задачу они не влияют (enum заводится как есть,
  `mixed_variant` не заполняется), но AG-0010 упрётся в подписи S4.3 — вопросы надо задать
  клиенту до её старта.
- **Эндпоинты `proposed`, не `confirmed`.** Бэкенда нет; подтверждение поменяет форму ответа —
  правка будет в DTO и Mockoon, не в домене.

## Критерии готовности

- `fvm dart run melos run analyze` чист, `fvm dart run melos run test` зелёный на всём workspace.
- В `docs/api/openapi.yaml` два эндпоинта `cases` в `x-status: proposed`, диф `Facts` внесён
  (строковый `share`, `fixed_since`, описание семантики `null`); `writ.type` не тронут.
- Mockoon отвечает на `POST api/v1/cases` и `PATCH api/v1/cases/:case_id/facts` — проверено curl'ом.
- Юнит-тест маппера патча покрывает три состояния поля в одном патче и замену массива детей целиком.
- Тесты sync-сервиса покрывают `POST → PATCH`, `deferred` без сети, `caseGone` на 404,
  422 без блокировки анкеты.
- Черновик переживает перезапуск: round-trip `IntakeDraft` через `SecureStorage` в тесте;
  битый JSON и чужой владелец дают пустой черновик.
- `docs/decisions.md` пополнен D44–D46, `docs/open-questions.md` — Q28 и Q29,
  `CLAUDE.md` знает про два новых модуля и не числит за AG-0009 чужую работу.
- UI не изменился: заглушка `/intake` открывается и работает как до задачи.
