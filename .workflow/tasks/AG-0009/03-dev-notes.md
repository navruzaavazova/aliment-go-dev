# Заметки разработки — AG-0009

Ветка `feature/AG-0009` от `staging`, восемь коммитов по шагам плана; контракт — отдельным
коммитом, как требует D28.

## Что сделано

**Шаг 1 — контракт** (`[AG-0009] contract: v1 …`)
- `Facts.alimony.share` — свободная строка вместо enum `1/4 · 1/3 · 1/2`; новое
  `alimony.fixed_since` (дата начала взыскания твёрдой суммы, её спрашивает S4.3);
  в описании `Facts` зафиксирована семантика RFC 7396: `null` — «не знаю», отсутствие ключа —
  «не заполнял». `writ.type` не тронут — ⏳ Q28.
- `POST /api/v1/cases` и `PATCH /api/v1/cases/{case_id}/facts` → `x-status: proposed`.
- Mockoon: два роута; факты возвращаются из запроса, `case_id` = `gone` → 404, `invalid` → 422,
  401 и 500 — флажком «по умолчанию». Сценарии и curl-примеры — в `docs/install.md`.
- Реестры: D44 (семантика фактов и правка схемы на месте до `contract/`), D45 (анкета local-first),
  D46 (доменные модули), Q28, Q29.

**Шаг 2 — `modules/alimony_core`** (новый чистый Dart-пакет)
- Модели веток `facts`, которые заполняет анкета: `Facts`, `Creditor`, `Debtor`, `Child`, `Writ`,
  `Alimony`, `Enforcement`, `Osp`, `Debt`, `Submission`; `toJson`/`fromJson` — генератор.
- Enum'ы контракта с `@JsonValue` и запасным `unknown` (D15) + `wireValue` — значение контракта
  из сгенерированной карты (нужно мапперу патча).
- `ChildAge` — возраст и совершеннолетие от даты рождения на дату показа.
- 22 теста: round-trip, фолбэк enum'ов, формат дат, границы 18 лет и 29 февраля.

**Шаг 3 — `modules/case_data`** (новый доменный модуль)
- `CaseRepository` (`createCase`, `patchFacts`), `CasesRemoteDataSource` поверх
  `RestClientService`, `CaseResponse` + маппер в домен, `CaseDiModule`, `FactsPatch`.
- `PATCH` уходит с `content-type: application/merge-patch+json`.
- 8 тестов: адрес, тело, content-type, разбор ответа, проброс 404 и 422.

**Шаг 4 — `modules/intake`, domain**
- `FieldValue` (`empty | unknown | filled`), черновик по шагам (`PartiesDraft`, `ChildDraft`,
  `WritDraft`, `EnforcementDraft`, `IntakeDraft` с `caseId`, указателем шага и флагом
  «не синхронизировано»), `IntakeStep` (прогресс 0,2 … 1), `IntakeMode`, `SyncOutcome`.
- Интерфейсы `IntakeDraftRepository` и `IntakeSyncService`, четыре юзкейса, `legal_share`.

**Шаг 5 — `modules/intake`, data**
- `FactsPatchMapper`: полный снимок и патч одного шага; три состояния поля, дети — массивом
  целиком и только дозаполненные, пустые ветки в патч не попадают.
- `IntakeDraftRepositoryImpl`: черновик одной JSON-строкой в `SecureStorage`, метка установки —
  в `LocalStorage`; битый JSON и чужая метка дают пустой черновик.
- `IntakeSyncServiceImpl`: нет `caseId` → `POST`, дальше `PATCH`; 404 → `caseGone` с чисткой
  черновика, нет сети и 422 → `deferred`; исходы фоновых отправок — в `outcomes`.
- 50 тестов на модуль (маппер — 15).

**Шаг 6 — DI и сброс**
- `IntakeDiModule` (домен дела приезжает через `dependencies`; сервис отправки — lazySingleton
  с `dispose`).
- Чистка черновика вместе с сессией через новый интерфейс `LocalDataReset` (`common_base`):
  список реализаций собирает `CoreDiModule`, зовут его `SessionExpiredHandler` и `DebugSessionReset`.

**Шаг 7 — проверка против Mockoon** (ручная, в репозиторий не коммитилась) — см. «Проверка».

**Шаг 8 — доки:** `CLAUDE.md`, `docs/followups.md` §6, `docs/architecture.md` §7.2.

## Отклонения от плана

| Пункт плана | Что сделано вместо | Почему |
|---|---|---|
| Шаг 3: репозиторий возвращает `Result<AppFailure, Case>` | Репозиторий бросает `AppFailure`, `Result` собирает `UseCase.call` | Конвенция кода: так устроен `AuthRepository` и `BaseUseCase`. Иначе юзкейс разворачивал бы `Result` и заворачивал обратно |
| Шаг 3: DTO `CaseSummaryDto` | Не заведён | Нужен только `GET /cases`, а он в `x-status: draft` — по `draft` код не пишется (D36, запрет CLAUDE.md). Придёт с модулем «Дело» |
| Шаг 4: «признак владельца (id пользователя)» в черновике | Метка установки: тело черновика в `SecureStorage`, метка (uuid) в `LocalStorage` | Id пользователя в приложении нет: `AuthToken` — две строки, JWT мы не разбираем, `/me` не существует. Метка закрывает тот же риск: prefs переустановку не переживают, keychain на iOS переживает |
| Шаг 5: 422 → `synced` | 422 → `SyncDeferred` + громкий лог | `SyncSynced` несёт `caseId`, а при 422 на создании дела его нет. Смысл («анкету не блокируем») сохранён: `deferred` до UI не доходит, флаг остаётся, следующий шаг повторит |
| Шаг 2: зависимость `meta` в `alimony_core` | Не подключена | Ничего из неё не используется: `@immutable` поверх `Equatable` с `const` ничего не добавляет |
| Шаг 6: сброс только в дебаг-меню | + чистка на конце сессии через `LocalDataReset` | Найдена дырка: после протухшего refresh на устройстве может войти другой человек и увидеть в анкете ФИО и адреса предыдущего (запрет 2). Анализ и так требует стирать черновик «при выходе из аккаунта». Вариант согласован в чате |
| Сверх плана: `docs/install.md` | Строки моков `cases` + curl-примеры | Иначе магические `case_id` (`gone`, `invalid`) знал бы только автор |
| Сверх плана: `docs/architecture.md` §7.2 | Приведён к контракту: `share` строкой, `fixed_since`, ссылка на Q29, семантика отсутствия ключа | Документ разошёлся бы с контрактом в той же задаче, где контракт менялся |
| Сверх плана: `DateOnlyJson` в `alimony_core` | Свой конвертер дат | Контракт ждёт `format: date` (`2018-05-01`), а `toIso8601String()` пишет дату со временем |

## Ключевые решения

- **Черновик — не факты.** `Facts` остаётся read-моделью (она не различает `null` и отсутствие
  ключа), анкета держит свой `IntakeDraft` с `FieldValue`. Патч собирается вручную: генератор
  эту разницу выразить не умеет, а на ней стоит вся семантика `facts` (D44).
- **Черновик разбит по шагам**, а не одной плоской простынёй: режим «правка блока из S3» требует
  патч ровно одного шага, и экранам в AG-0010 так же удобнее.
- **`FieldValue` сериализуется явно** (`{'state':'unknown'}` / `{'state':'filled','value':…}` /
  отсутствие ключа): компактная форма склеила бы «не знаю» и «не заполнял» при перезапуске.
- **`wireValue` у enum'ов** берёт строку из карты, которую сгенерировал `json_serializable`
  (`@JsonEnum(alwaysCreate: true)`). Второго места со строками контракта нет — расходиться нечему.
  У `WritType` и `AlimonyKind` `unknown` наружу не уходит, у `EnforcementStatus` и `YesNoUnknown`
  уходит: там это доменное значение.
- **`IntakeSyncService` отдаёт `Stream<SyncOutcome>`** (сверх плана): сохранение шага сеть не ждёт,
  но 404 обязан доехать до экрана — иначе у фоновой отправки нет способа сообщить «дело удалено».
- **Сбой чтения хранилища ≠ битый черновик.** Keychain не открылся → `null` и ничего не стираем;
  JSON не разобрался → стираем, это не чинится.
- **Суммы в черновике — `int`** (целые рубли по SPEC §3), в контракте `number`; приводит маппер.
- `devtools_options.yaml` генерируется при запуске тестов — унесён в `.gitignore`.

## Затронутые файлы

**Новое:**
- `modules/alimony_core/` — модели фактов, enum'ы, `DateOnlyJson`, `ChildAge`, тесты.
- `modules/case_data/` — `CaseRepository` + impl, remote, `CaseResponse`, маппер, `FactsPatch`,
  `CaseDiModule`, тесты.
- `modules/intake/` — `domain` (черновик, шаги, юзкейсы, `legal_share`), `data` (хранилище,
  маппер патча, сервис отправки, `IntakeLocalReset`), `di`, тесты.
- `packages/common_base/lib/src/services/local_data_reset.dart`.
- `modules/navigation/test/services/session_expired_handler_test.dart`.

**Правится:**
- `docs/api/openapi.yaml`, `mockoon/alimentgo_mock.json`, `docs/decisions.md` (D44–D46),
  `docs/open-questions.md` (Q28, Q29), `docs/install.md`, `docs/followups.md`,
  `docs/architecture.md`, `CLAUDE.md`.
- `lib/di/core_di_module.dart`, `lib/core/debug_session_reset.dart`, `lib/app_bootstrap.dart`,
  `pubspec.yaml`, `.gitignore`.
- `modules/navigation/lib/services/session_expired_handler.dart` и его DI-модуль;
  `packages/common_base/lib/services.dart`.
- Тесты чужих задач, которые пришлось поправить под новые сигнатуры:
  `modules/navigation/test/{di/navigation_di_module_test.dart, routes/auth_flow_test.dart}`,
  `test/core/debug_session_reset_test.dart`, `test/di/core_di_module_test.dart`.

## Проверка

- **`fvm dart run melos run analyze`** — чисто: 448 файлов, 0 issues (analyzer + DCL + bloc_lint +
  l10n + правило кита).
- **`fvm dart run melos run test`** — зелёные: `alimony_core` 22, `case_data` 8, `intake` 50,
  `core_contracts` 30, `network` 65, `common_base` 54, `tokens` 35, `debug_service` 76,
  `navigation` 31, приложение 47.
  **Красные: `auth` −33 и `ui_kit` −24 — golden-снимки.** Диффы 0,00–0,01 % (17–30 пикселей),
  падают и на чистом дереве (проверено `git stash` до начала работы) — это дрейф рендера
  относительно машины, где снимки снимали, а не следствие AG-0009. Снимки не перегенерировались.
- **Mockoon (шаг 7).** Окружение поднято через `@mockoon/cli`, прогнан реальный путь
  `RestClientService` → `CasesRemoteDataSource` → `CaseRepository` → `IntakeSyncService`
  временным тестом (в репозиторий не коммитился, удалён):

  ```
  POST   /api/v1/cases                                → 201
  PATCH  /api/v1/cases/0aa00009-…-000000000001/facts  → 200
  PATCH  /api/v1/cases/gone/facts                     → 404 → SyncCaseGone, черновик стёрт
  PATCH  /api/v1/cases/invalid/facts                  → 422 → SyncDeferred, ошибка в лог
  ```

  Первый ход ушёл `POST`, `case_id` осел в черновике, флаг снялся, второй ход пошёл `PATCH`.
  Факты вернулись целыми: `share: "1/4"`, один ребёнок, `address_actual: null` — маппер,
  сериализация и разбор сошлись на живом HTTP.
- **На устройстве не прогонялось — прогонять нечего:** экранов в задаче нет, заглушка `/intake`
  не менялась. Для тестировщика это не блокер этой задачи, но и подтверждения «работает в руках»
  тоже нет: анкета проверяется целиком в AG-0010.
- **Харнесс не запускался:** задача не трогает промпт, валидатор и контракт хода, свободного
  текста в модель в анкете нет.

## Ревьюверу смотреть особо

1. **`FactsPatchMapper`** — ядро задачи. Проверить, что «не знаю» действительно уходит `null`,
   а незаполненное поле не уходит вовсе, и что дети заменяются массивом целиком
   (`modules/intake/lib/data/mapper/facts_patch_mapper.dart`, тесты рядом).
2. **Метка установки вместо id пользователя** — решение вынужденное
   (`intake_draft_repository_impl.dart`). Если у ревьювера есть способ получить id пользователя
   сейчас — он лучше.
3. **`LocalDataReset` и правка `SessionExpiredHandler`** — тронут код готовой AG-0007.
   Вопрос к ревью: нужен ли `AuthLocalReset` в том же списке (сейчас он отдельным параметром
   у `DebugSessionReset`, как и был).
4. **422 → `deferred`** вместо `synced` из плана: обсудить, устраивает ли такой контракт исходов.
5. **`Facts` без половины веток** (`liability`, `property`, `debtor_profile`, `payments`,
   `bailiff_work`, `situation`): при разборе ответа они теряются. Сейчас безопасно — патч
   строится из черновика, а не из `Facts`, — но в задаче хода это надо помнить. Зафиксировано
   тестом и доком модели.
6. **`IntakeSyncService.outcomes`** — стрим сверх плана. Если ревью решит, что исход фоновой
   отправки должен доезжать до экрана иначе, лучше поменять сейчас, до AG-0010.

## Известные ограничения / TODO

- **Экранов нет** — весь `presentation`, ARB, роуты и снятие заглушки `/intake` — AG-0010.
- **Шаг 5 (подачи) в черновике не представлен:** форма подачи и список — отдельная задача,
  `stepPatch` для него возвращает пустой патч.
- **Q28 и Q29 открыты.** На код этой задачи не влияют (enum заведён как в контракте,
  `mixed_variant` не заполняется), но AG-0010 упрётся в подписи S4.3 — спросить клиента до её старта.
- **`GET /cases/{case_id}` остался `draft`:** вход в анкету по существующему делу и подтягивание
  фактов с сервера — задача модуля «Дело».
- **Десктопный Mockoon держит окружение в памяти:** после этой задачи его надо переоткрыть,
  иначе `POST /api/v1/cases` отвечает 404 при живом на вид сервере.
- **Golden-снимки `ui_kit` и `auth` красные на текущей машине** (не от этой задачи) — пока они
  такие, `melos run test` целиком не зелёный.
