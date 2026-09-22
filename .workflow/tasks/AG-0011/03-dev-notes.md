# Заметки разработки — AG-0011

## Что сделано
- **Шаг 1 · Контракт** (`8cb63da`, отдельный коммит `contract: v1`): `TurnRequest.message` — `minLength: 40`,
  `maxLength: 2200`, `x-pii: true`; описание `createTurn` — 40–2200. architecture §4 (цикл хода: `stage`,
  `cancel`, `409`, смерть хода на бэкенде, 45 с только на клиенте), §7.1 (`Turn.status` + `cancelled`, `stage`,
  `Case.active_turn_id`), §7.9 (`POST …/cancel`). D49 «API хода».
- **Шаг 1 · Mockoon** (`4ad7c26`): `POST api/v1/cases/:case_id/turns` — `202` (`turn_id` `0aa00011-…0001`),
  `409 turn_in_progress` с `turn_id` `…0002` если в `message` есть `busy`, `422` если `invalid`, `401`/`500` —
  флажком. Проверено `@mockoon/cli` + curl. Сценарии — `docs/install.md`.
- **Шаг 2 · Анкета (D50)** (`2ff9230`): `IntakeSyncState.caseTitle`, `markSent(…, caseTitle)`,
  `SyncSynced(caseId, caseTitle:)`. `SubmissionsBloc` после сохранения ждёт `SyncIntakeDraftUseCase`:
  `SyncSynced` → `IntakeFinishedCommand` → `IntakeStepRouter.openSituation`; `SyncDeferred` → `IntakeNotSentCommand`
  (тост «Нет сети»); `SyncCaseGone` → ничего (диалог у `IntakeFlowBloc`).
- **Шаг 3 · Кит** (`a77462c`, `3d87f8d`): `AppTextArea` (min-height 200, растёт, счётчик «n / max» краснеет
  за `warnBefore`, `helperText`, длина — кодовые точки); декорация поля вынесена в `FieldDecoration` (общая
  с `AppTextField`). `ConfirmDialog`: тон `account` (`lock` `accentText` на тинте `primary`),
  `ConfirmSecondaryStyle.button`, `ConfirmBackBehavior.dismiss`; по умолчанию — поведение AG-0006. Галерея,
  `docs/design.md`.
- **Шаг 4 · Ход в `case_data`** (`812dbfb`): `TurnRepository.createTurn` → `turn_id`; `TurnsRemoteDataSource`,
  DTO `CreateTurnRequest` / `TurnAcceptedResponse` (json_serializable); `409 turn_in_progress` с `turn_id` →
  `TurnInProgressFailure`, прочее — как есть. `Idempotency-Key` — общая константа `data/idempotency.dart`.
- **Шаг 5 · `modules/situation`** (`938c16b`): domain (`SituationHint` ×5, `SituationLimits`,
  `composeSituationMessage`, `SituationDraft`, `SubmitSituationUseCase` → `SubmitNeedsAccount` / `SubmitAccepted`
  / `SubmitTurnInProgress`), data (`SituationDraftRepositoryImpl` — один ключ SecureStorage, map по делам, метка
  установки, очередь записей; `SituationLocalReset`), `SituationBloc` (дебаунс 500 мс, сброс на `close`),
  `SituationView`, `SituationDialogs.showAccountWall`, `SituationRouter`, ARB — тексты §7 SPEC дословно.
- **Шаг 6 · Навигация** (`e66ad97`): `SituationScreenWrapper` на `/situation`, `TurnStubScreen` на `/turn` (под
  гвардом, `TODO(AG-0013)`), `SituationRouterImpl` (`openTurn` → `replaceAll([CasesStub, TurnStub])`; стена →
  `RegisterRoute` / `LoginRoute` поверх S5), `IntakeStepRouterImpl.openSituation` → `SituationRoute(args)`.
  Заглушка S5 и `stubSituation*` удалены. `SituationLocalReset` — в `List<LocalDataReset>` (`lib/di/core_di_module.dart`).
- **Шаг 7 · Документы** (`a5964b1`): Q30, Q31; S5 в `design-documentation.md`; `CLAUDE.md`.

## Отклонения от плана
| Пункт плана | Что сделано вместо | Почему |
|---|---|---|
| Четыре чипсы | Пять: + «Производство окончено», порядок макета | В главном кадре S5 референса их пять; решение владельца в разработке. D49 поправлен |
| Нет имени дела — S5 без подзаголовка | `caseTitle` обязателен по всей цепочке; конверт анкеты без имени досылает снимок ради `title` | `ScreenHeader back` падает на assert без подзаголовка (правило кита) |
| Подсказка «хотя бы парой предложений» — во view | `AppTextArea.helperText` (кит) | Место под полем, над счётчиком — часть поля; иначе подпись чипсов отрывалась бы от поля |
| `NavigationDiModule` — регистрация роутера | Не нужно | Роутеры создаются во врапперах (`const …RouterImpl()`), как у всех экранов |
| Снимки AG-0006 не меняются; новые варианты в ките | `inputs_dark.png`, `feedback_dark.png` удалены, группы — только light | D48: тёмные снимки живут, пока группу не тронет своя задача |
| Snapshot 360 × 640 и шрифт ×2 | Widget-тесты на переполнение без снимков | D48: эти раскладки снимками не покрываются, их смотрит тестировщик |
| Черновик S5: не прочиталось — «нет черновика» | + метка установки (как у анкеты) | Keychain на iOS переживает удаление приложения — ПДн прошлой установки стираются |

## Ключевые решения
- **Длина — в кодовых точках** (`runes`), и в ките, и в domain: так считает `maxLength` JSON Schema. Эмодзи
  «весит» по кодовым точкам, а не по графемам.
- **Предел поля жёсткий только для ввода.** Свой форматтер вместо `LengthLimitingTextInputFormatter`: тот при
  тексте сверх предела (подставили «Прошлую ситуацию») режет весь хвост на первом же стирании. Сейчас: укоротить
  можно всегда, удлинить сверх — нельзя.
- **Ключ идемпотентности** хранится в черновике вместе с `sentMessage` и пишется до запроса: тот же `message` —
  тот же ключ, другой — новый. 409 черновик не трогает.
- **Черновик — удобство, а не данные:** сбои чтения/записи логируются и не останавливают экран; в лог идут
  только причины, ни текст, ни `message`.
- **401 на отправке** — без тоста: экран уже уводит `SessionExpiredHandler`.
- **После 202** статус блока остаётся `submitting` — второго запроса нет, черновик на `close` не воскрешается.
- **Стена:** `null` («назад») — остаёмся на S5, переходов нет. После входа — список дел (D43), возврат на S5 — AG-0012.

## Затронутые файлы
- `docs/api/openapi.yaml`, `docs/architecture.md`, `docs/decisions.md` (D49, D50), `docs/open-questions.md`
  (Q30, Q31), `docs/design.md`, `docs/design-documentation.md`, `docs/install.md`, `CLAUDE.md`
- `mockoon/alimentgo_mock.json`
- `modules/intake`: `intake_sync_state`, `sync_outcome`, `intake_draft_repository(_impl)`, `intake_sync_service(_impl)`,
  `submissions_bloc`, `intake_step_command(_handler)`, `intake_step_router`, `di/intake_di_module`, тесты и `test/support`
- `modules/case_data`: `data/idempotency.dart`, `turn_urls.dart`, `turns_remote_data_source.dart`, DTO,
  `turn_repository(_impl)`, `turn_in_progress_failure.dart`, `case_di_module`, `case_data.dart`, тесты
- `modules/ui_kit`: `inputs/app_text_area.dart`, `inputs/field_decoration.dart`, `inputs/app_text_field.dart`,
  `feedback/confirm_dialog.dart`, галерея, тесты и снимки `inputs_light`, `feedback_light`, `feedback_large_text`
- `modules/situation` — новый модуль целиком
- `modules/navigation`: `app_router(.gr)`, `situation_router_impl`, `intake_step_router_impl`, врапперы S5/S6,
  `stubs/turn_stub_screen`, `pubspec.yaml`, тесты `app_router_test`, `intake_flow_test`, `situation_flow_test`
- `lib/di/core_di_module.dart`, `lib/core/debug_session_reset.dart`, `test/di/core_di_module_test.dart`,
  корневой `pubspec.yaml` (workspace), `packages/common_base` — ARB и генерация

## Проверка
- `fvm dart run melos run analyze` — чисто (dart, dcl, bloc, l10n, ui); новых `alg-ignore` нет.
- Тесты по пакетам: core_contracts 30, network 65, common_base 72, alimony_core 22, case_data 15, tokens 35,
  debug_service 76, intake 255, situation 72, navigation 44, приложение 48 — зелёные.
  `ui_kit` и `auth` — падают **только golden-снимки** (19 и 33), тот же набор падает на чистом `staging`
  (сверено в отдельном worktree): расхождение 0,00–0,01 %, 14–60 px — рендер на этой машине, не задача.
  Поведенческие тесты `ui_kit` и `auth` зелёные.
- Mockoon: роут хода проверен curl'ом через `@mockoon/cli` (202 / 409 / 422).
- **На устройстве не прогонялось** (ни `FLAVOR=dev` против Mockoon, ни эмулятор) — для тестировщика блокер.
  Сценарии критериев готовности покрыты тестами на настоящем графе (`situation_flow_test`, `intake_flow_test`).
- Харнесс не запускался: модель, промпт, `TurnValidator` и `Pseudonymizer` не менялись (ход в `prod` считает бэкенд).

## Ревьюверу смотреть особо
- `SubmitSituationUseCase` — выбор ключа идемпотентности и запись до запроса.
- `_MaxLengthFormatter` в `AppTextArea` — поведение при тексте сверх предела.
- `IntakeSyncServiceImpl._sendOnce` — досылка снимка ради имени дела при старом конверте.
- `ConfirmDialog` — умолчания не должны менять поведение входа (снимки `auth` падают так же, как на `staging`).
- Статическая очередь `SituationDraftRepositoryImpl`: в widget-тестах навигации нужен `resetQueue()` в теле теста.

## Известные ограничения / TODO
- Стена аккаунта живьём недостижима до AG-0012 (`/situation` под гвардом); после входа — список дел, не S5.
- Вход в S5 с `previousText` (S3/S8) появится с модулем «Дело»; сейчас «Прошлая ситуация» — только тестами.
- Место и подпись «Прошлой ситуации» — рабочие (⏳ Q30): кнопка стоит между счётчиком и чипсами.
- Задвоение строк чипсов при подстановке прошлой ситуации принято (⏳ Q31).
- Текст сверх 2000 (подставлен) — только красный счётчик и выключенная кнопка, без пояснения.
- Строка приватности — обещание без гарантии (⏳ Q22).
- S6 — заглушка (`TODO(AG-0013)`); `getTurn`/`cancelTurn` — AG-0013.
- Падающие golden-снимки `ui_kit`/`auth` на этой машине — стоит отдельной задачи (сверить `.fvmrc`/macOS, переснять).

## Исправления по ревью/тестам (итерация 1)

**Важные**
- **Флаки `situation_bloc_test`** (`cb7bc14`). По умолчанию `draftDelay` в тестах — сутки: таймер дебаунса
  не срабатывает сам и не лезет в чужие проверки. Паузу проверяет отдельный тест в `fakeAsync` (пограничные
  499/500 мс и «при закрытии второй раз не пишет»); «в полёте» — на `Completer`, без реальных задержек.
  Dev-зависимость `fake_async: 1.3.3`. Под полным `melos run test` — situation 77/77.
- **D50, вариант «б»** (`f2b9b80`). `SyncDeferred` несёт `reason` (`noConnection` / `server` / `storage`)
  и уже известное дело (`caseId`, `caseTitle` из состояния отправки). `SubmissionsBloc`: дело есть — к S5,
  даже если снимок не ушёл (дошлют следующие отправки); дела нет — `IntakeNotSentCommand(isNoConnection)`:
  «Нет сети» или «Что-то пошло не так». D50 переписан: «выход ждёт создания дела, а не снимка».
  Карта экранов поправлена. Тесты: сервис (500 без дела, сеть с делом, причины), блок (все причины
  с делом, без имени), view (тост сервера, выход с делом), навигация (дело есть + 500 → S5).
- **Ключ после `409`** (`923b1d9`). `SituationDraftRepository.forgetSending` — ввод остаётся, ключ
  и `sentMessage` забываются; `SubmitSituationUseCase` зовёт его на `TurnInProgressFailure`.
  Тест: после `409` тот же текст уходит новым ключом.

**Незначительные**
- Разделение тостов «сеть / сервер» на S4.5 — вместе с D50 (`f2b9b80`).
- Сбой чтения keychain больше не стирает черновики других дел: `_Loaded.unreadable` — запись не идёт
  (`923b1d9`).
- Неизвестная чипса в черновике пропускается (`_hintsFromJson`), черновик цел (`923b1d9`).
- В лог ошибок черновиков S5 — только `runtimeType`, без обрывка `FormatException` (`923b1d9`).
- `markSent(…, sentCase: CaseRef)` — 4 параметра, предупреждение dcl ушло (`f8515be`).

**Не исправлял осознанно** (записано в `docs/followups.md` §10, `b3788cd`)
- `404 case_not_found` на S5 — нужен диалог «Дело удалено» и выход на список дел; это AG-0012 / модуль «Дело».
- Статическая очередь записей — ревьюер не настаивает; менять надо вместе с анкетой (тот же паттерн),
  это отдельная правка двух модулей.
- Обрывок ПДн в логе разбора черновика **анкеты** — тот же паттерн, но код AG-0009; записал в followups.

**Проверка**
- `fvm dart run melos run analyze` — чисто, dcl без предупреждений.
- `fvm dart run melos run test`: core_contracts 30, network 65, common_base 72, alimony_core 22, case_data 15,
  tokens 35, debug_service 76, situation 77, navigation 45, intake 264 — зелёные; приложение 48 — зелёные;
  `ui_kit` −19 и `auth` −33 — только старые golden-снимки (как на `staging`, `followups.md` §9).
- На устройстве по-прежнему не прогонялось — сценарии из раздела «Тестировщику» ревью.
