# План реализации — AG-0011

## Подход
S5 — новый модуль `modules/situation`, запуск хода — `TurnRepository` в доменном модуле `case_data`,
стена аккаунта — расширенный `ConfirmDialog` кита. Экран работает против Mockoon по `proposed`-эндпоинту
`createTurn`; `getTurn`/`cancelTurn` и модель `Turn` — AG-0013.

Решения, принятые на планировании:
- **`case_id` и имя дела для S5 — от анкеты (вариант «а»).** Анкета local-first (D45), и к концу S4.5
  дела на сервере может ещё не быть, а `getCase` — `draft`. Поэтому «Дальше» на S4.5 дожидается
  отправки черновика и открывает S5 с `caseId` и `caseTitle` из ответа сервера; без сети — тост,
  человек остаётся на S4.5. Это уточнение D45 → **D50**: выход из анкеты — единственное место, где
  анкета ждёт сеть (S5 без сети всё равно бесполезен).
  Отвергнуто: S5 без `case_id` с досинхронизацией на «Разобрать» — фича зависела бы от фичи (D46);
  вернуть на анализ ради `getCase` — блокирует задачу, а S3/S8, которым он нужен, ещё нет.
- **API хода — в `case_data`, не в фиче.** Ход — подресурс `/cases/{id}`, а нужен он трём экранам
  (S5, S6, S7) в разных модулях; D46 уже называет `case_data` модулем эндпоинтов дела.
- **Черновик S5 стирается при конце сессии** вместе с анкетой (`LocalDataReset`), как требует D45:
  на устройство может войти другой человек. Сценарий анализа «сессия протухла — черновик S5 не
  теряется» заменяется этим.
- **Длина `message`:** поле — жёстко 2000 символов на ввод (дизайн), в схеме `message` —
  `minLength: 40`, `maxLength: 2200` (текст до 2000 + запас на строки четырёх чипсов).
  Подстановка «Прошлой ситуации» может дать > 2000 — тогда счётчик красный и кнопка выключена,
  пока человек не сократит. Отвергнуто: «плавающий» лимит поля (2000 минус строки чипсов) —
  счётчик прыгает от чипсов, отметить чипсу у полного поля нельзя.
- **«Прошлая ситуация»** видна, только когда `previousText != null` и поле пустое — вопроса
  «заменить или дописать» не возникает. Вход с `previousText` (S3/S8) появится позже; сейчас — тестами.
- **После `202`** стек — `[список дел, S6]`: анкета и S5 снимаются, «назад» с S6 не ведёт в пустую S5.
- **Формулировки чипсов для модели** — `SituationHint.phrase` в domain (это данные для модели,
  а не текст экрана); подписи чипсов — ARB. Тест сверяет их, чтобы не разъехались.
- **Модель не затрагивается.** В `prod` ход считает бэкенд: `Pseudonymizer`, `TurnValidator`,
  `PromptBuilder` и харнесс в задаче не меняются. Текст ситуации уходит на бэкенд как есть — ⏳ Q22.

## Шаги
1. **Контракт** — отдельным коммитом `[AG-0011] contract: v1 — длина message, cancelled и stage хода`
   (схема правится на месте, `contract/` ещё нет — как в AG-0009, D44).
   - `docs/api/openapi.yaml`: `TurnRequest.message` — `minLength: 40`, `maxLength: 2200`, в описании —
     откуда 2200; проверить `x-pii` на `message`.
   - `docs/architecture.md`: §4 — статусы хода с `cancelled`, `stage`, порог 45 с только на клиенте,
     смерть хода решает бэкенд; §7 — строка `Turn` (`status`, `stage`), `CaseSummary.active_turn_id`,
     `POST …/turns/{turn_id}/cancel` в эндпоинтах §7.9.
   - `docs/decisions.md` — **D49 «API хода»**: настоящая отмена и `409 turn_not_cancellable`, `stage`,
     длина `message` 40–2200, чипсы склеиваются в `message`, ход с `message` заменяет
     `situation.text`, «дольше обычного» — 45 с на клиенте, `active_turn_id`.
   - `mockoon/alimentgo_mock.json` — `POST api/v1/cases/:case_id/turns`: `202 {turn_id}`;
     `409 turn_in_progress` с `detail.turn_id`, если в `message` есть «busy»; `422`, если «invalid»;
     `401`; запасной `500`. Сценарии — в `docs/install.md` (раздел Mockoon). Роут проверить curl'ом.

2. **Анкета отдаёт `case_id` и имя дела** — `modules/intake` + D50 в `docs/decisions.md`.
   - `IntakeSyncState` + `caseTitle` (nullable, в конверте SecureStorage; старые конверты без поля
     читаются). `IntakeDraftRepository.markSent(…, caseTitle)` пишет `result.title`
     из `IntakeSyncServiceImpl`.
   - `SyncSynced(caseId, caseTitle)` — `caseTitle` из состояния отправки, в том числе когда отправлять
     нечего.
   - `SubmissionsBloc`: после `IntakeStepSaver.save` → `await SyncIntakeDraftUseCase` (уже есть;
     дожидается свежего снимка через `_hasMore`), кнопка в `running`. Исходы:
     `SyncSynced` → новая команда `IntakeFinishedCommand(caseId, caseTitle)`;
     `SyncDeferred` → `IntakeNotSentCommand` → `Toast` с `commonNoConnection`;
     `SyncCaseGone` → ничего, диалог показывает `IntakeFlowBloc` из `outcomes`.
   - `IntakeStepRouter.openSituation(context, {required caseId, caseTitle})`; `goNext` на последнем
     шаге больше не зовётся (обработчик команд — `handleIntakeStepCommand`).
   - Тесты: сервис отправки пишет и отдаёт `caseTitle`; `SubmissionsBloc` — три исхода (`bloc_test`);
     widget — тост без сети.

3. **Кит** — `modules/ui_kit`.
   - **`AppTextArea`** (`inputs/`): многострочное, `containerLow`, радиус `field`, min-height 200,
     растёт по тексту; фокус как у `AppTextField` (граница 2 `primary` + свечение 11 %) — общую
     декорацию вынести, не копировать; `maxLength` через `LengthLimitingTextInputFormatter`;
     строка счётчика: слева подпись (параметр), справа `{n} / {max}` `caption` `onSurfaceMuted`,
     `error` при `max − n ≤ warnBefore` (100) и при `n > max`.
   - **`ConfirmDialog`**: тон `account` — `lock` 26 `accentText` в круге `tintOf(primary)` +
     `borderOf(primary)`; второе действие кнопкой `AppButton secondary lg54` (параметр стиля второго
     действия, по умолчанию — ссылка, как сейчас); режим, в котором системная «назад» закрывает
     диалог с `null`, а не выбирает второе действие. Поправить doc-комментарий «диалог законен
     только как итог действия» — добавить стену.
   - Галерея (`inputs_section`, `feedback_section`), golden-снимки новых вариантов,
     `docs/design.md` — компоненты.

4. **Ход в `case_data`**.
   - Domain: `TurnRepository` — `Future<String> createTurn({required caseId, required message,
     required idempotencyKey})` (возвращает `turn_id`); `TurnInProgressFailure(turnId)`.
   - Data: `TurnUrls.turns(caseId)`; `TurnsRemoteDataSource(Impl)` на `RestClientService`;
     DTO `CreateTurnRequest`, `TurnAcceptedResponse` — `json_serializable`; `TurnRepositoryImpl`:
     `ServerFailure` 409 с `code: turn_in_progress` → `TurnInProgressFailure(details['turn_id'])`,
     прочее — `AppFailure` как есть. Заголовок `Idempotency-Key` вынести из
     `CasesRemoteDataSourceImpl` в общую константу data-слоя `case_data`.
   - `CaseDiModule` — регистрация; `case_data.dart` — экспорт.
   - Тесты: data source (мок `RestClientService`: путь, тело, заголовок), репозиторий
     (202, 409 с `turn_id`, 409 без кода, сеть).

5. **Модуль `modules/situation`** — завести пакет, добавить в pub workspace корневого `pubspec.yaml`
   и melos; зависимости: `case_data`, `tokens`, `common_base`, `core_contracts`, `ui_kit`.
   - **Domain.**
     - `SituationHint` — `bailiffInactive | debtorHiding | notInitiated | hidesIncome`, у каждого
       `phrase` («Пристав бездействует», «Должник скрывается», «Не возбуждено», «Скрывает доход»).
     - `SituationLimits` — `minLength 40` (по `trim()`), `maxLength 2000`, `warnBefore 100`.
     - `composeMessage(text, hints)` — текст, пустая строка, «1. …» по порядку enum; без чипсов — текст.
     - `SituationDraft` — `text`, `hints`, `idempotencyKey?`, `sentMessage?`.
     - `SituationDraftRepository` — `read(caseId)`, `save(caseId, draft)`, `remove(caseId)`.
     - Use cases: `ReadSituationDraftUseCase`, `SaveSituationDraftUseCase`,
       `SubmitSituationUseCase` → sealed `SubmitOutcome`:
       `NeedsAccount` (нет сессии — `TokensService.hasLiveSession`; запроса нет, черновик на месте) ·
       `Accepted(turnId)` (черновик дела стёрт) · `TurnInProgress(turnId)` (черновик не трогаем);
       сеть и прочее — `Result.failure`. Ключ: `message == sentMessage` → тот же `idempotencyKey`,
       иначе новый (`UuidGenerator`); пара ключ + `sentMessage` пишется в черновик **до** запроса.
   - **Data.** `SituationDraftRepositoryImpl` — один ключ `SecureStorage` (`SituationStorageKey`),
     внутри JSON-map `caseId → draft`; не прочиталось или битое — «черновика нет», не краш
     (как `IntakeDraftRepositoryImpl`). `SituationLocalReset implements LocalDataReset` —
     зарегистрировать в `List<LocalDataReset>` в `lib/di/core_di_module.dart`.
     Текст ситуации и `message` в логгер не пишутся.
   - **DI.** `SituationDiModule` со скоупом экрана, `dependencies` — `CaseDiModule`.
   - **Presentation.**
     - `SituationArgs(caseId, caseTitle?, previousText?)`; `SituationScreen` — DI, `SituationView`.
     - `SituationBloc` (`BaseBloc` + `UiCommands`): события `started`, `textChanged`, `hintToggled`,
       `submitted`; состояние — длина, отмеченные чипсы, `isSubmitting`. Производные:
       `canSubmit` = `trim().length ≥ 40` и `length ≤ 2000`; серая подсказка при trim-длине 1–39;
       «Прошлая ситуация» — `previousText != null` и поле пустое. Черновик — с `Debouncer`
       (≈500 мс) на ввод и чипсы, сброс на `close` и перед отправкой.
     - Команды: `OpenTurnCommand(caseId, turnId)` (и на `Accepted`, и на `TurnInProgress`),
       `ShowAccountWallCommand`, `ShowNoConnectionCommand` (`commonNoConnection`),
       `ShowGenericErrorCommand` (`commonSomethingWentWrong`, в том числе `422`).
     - View: `ScreenHeader back` «Опишите ситуацию» · «Дело · {caseTitle}» (без имени — без
       подзаголовка); подсказка `secondary`; `AppTextArea` с подписью «Добавьте, если подходит»;
       `FilterPill` с переносом, тач-зона 48; «Прошлая ситуация» — вставляет `previousText` в
       контроллер как есть; `StickyActionBar` — `AppButton primaryGlow lg54` «Разобрать ситуацию»
       с `bolt`, `caption` приватности; строка приватности не уходит под клавиатуру.
       `TextEditingController` — во view, восстанавливается из черновика на `started`.
     - `SituationRouter`: `back(context)`, `openTurn(context, caseId, turnId)`,
       `showAccountWall(context)` — диалог и переход на S1.2 / S1.1 внутри реализации.
   - **ARB** (`packages/common_base`): тексты §7 SPEC дословно, заголовок, подпись чипсов, подписи
     чипсов, кнопки стены «Создать аккаунт» / «У меня уже есть аккаунт» (переиспользовать, если уже
     есть в ARB входа), «Прошлая ситуация» — в `description` пометка «рабочая подпись, Q30».

6. **Навигация** — `modules/navigation`.
   - `SituationScreenWrapper` (`@RoutePage`, аргументы `SituationArgs`) на месте
     `SituationStubScreenWrapper`; `/situation` и `AuthGuard` на нём остаются. Удалить
     `SituationStubScreen` и ключи `stubSituation*` из ARB.
   - `TurnStubScreen` + враппер — заглушка S6: `/turn` под гвардом, аргументы `caseId`, `turnId`;
     `EmptyState` с черновыми текстами (`stubTurn*`), действие — на список дел.
     `TODO(AG-0013)` на удаление.
   - `SituationRouterImpl`: `back` — `maybePop`; `openTurn` —
     `root.replaceAll([CasesStubRoute(), TurnStubRoute(…)])`; стена — `ConfirmDialog(tone: account)`
     → `RegisterRoute` / `LoginRoute`, `null` — остаёмся на S5 (после входа — список дел, D43).
   - `IntakeStepRouterImpl.openSituation` → `root.push(SituationRoute(args: …))`.
   - `NavigationDiModule` — роутер; перегенерировать роуты `build_runner`.

7. **Документы.**
   - `docs/decisions.md` — D50 (шаг 2), D49 уже в шаге 1.
   - `docs/open-questions.md` — **Q30** подпись и вид «Прошлая ситуация» (дизайнер); **Q31**
     задвоение строк чипсов при подстановке прошлой ситуации (дизайнер/продукт).
   - `docs/design-documentation.md` — состояния S5 и стены.
   - `CLAUDE.md` — AG-0011 в перечне сделанного, `situation/` — S5.
   - `docs/install.md` — сценарии Mockoon для хода (шаг 1).

## Затрагиваемые модули и файлы
- `docs/api/openapi.yaml`, `docs/architecture.md`, `docs/decisions.md`, `docs/open-questions.md`,
  `docs/design.md`, `docs/design-documentation.md`, `docs/install.md`, `CLAUDE.md`
- `mockoon/alimentgo_mock.json`
- `modules/intake`: `domain/entities/intake_sync_state.dart`, `domain/entities/sync_outcome.dart`,
  `domain/repository_interfaces/intake_draft_repository.dart`,
  `data/repository/intake_draft_repository_impl.dart`, `data/service/intake_sync_service_impl.dart`,
  `presentation/submissions/*`, `presentation/shared/intake_step_command*.dart`,
  `router/intake_step_router.dart`
- `modules/case_data`: новые `turn_urls`, `turns_remote_data_source`, DTO, `turn_repository(_impl)`,
  `turn_failure`; `di/case_di_module.dart`, `case_data.dart`; вынос `Idempotency-Key`
- `modules/ui_kit`: `inputs/app_text_area.dart` (новый), `inputs/app_text_field.dart` (общая
  декорация), `feedback/confirm_dialog.dart`, галерея, снимки
- `modules/situation` — новый модуль целиком
- `modules/navigation`: `routes/app_router.dart`, `router_impls/situation_router_impl.dart`,
  `router_impls/intake_step_router_impl.dart`, врапперы и заглушки S5/S6, `di/navigation_di_module.dart`
- `lib/di/core_di_module.dart` (`SituationLocalReset`), корневой `pubspec.yaml` (workspace)
- `packages/common_base/lib/localization/app_ru.arb`

## Вне scope
- `getTurn`, `cancelTurn`, модель `Turn`, поллинг, настоящий S6 — AG-0013.
- S7 и `answers` — AG-0014.
- Гостевое дело, снятие гварда с `/intake` и `/situation`, возврат на S5 после входа, пересмотр
  D43, Q27 — AG-0012. Пункт DoD «гость после регистрации возвращается на S5» — там же.
- Вход в S5 из S3/S8 («Ситуация изменилась», «Это не так») и `getCase` — с модулем «Дело» и планом.
- Пуши и «Ждать» в фоне — задача пушей.
- Обезличивание свободного текста (⏳ Q22), `Pseudonymizer`, `TurnValidator`, `PromptBuilder`, харнесс.
- Снятие отметок чипсов при подстановке прошлой ситуации — ждёт ответа по Q31.

## Риски и запасные варианты
- **Строка «Имена и адреса не передаются модели» — обещание без гарантии** (⏳ Q22). Решение
  владельца — оставить; риск записан в анализе.
- **Стена живьём недостижима** до AG-0012 (`/situation` под гвардом) — покрываем bloc- и
  widget-тестами, на устройстве не проверяется.
- **S4.5 без сети теперь не пускает дальше.** Осознанно (D50); если тестирование покажет, что это
  мешает, запасной путь — открыть S5 и ждать `case_id` там, но только после появления общего
  доменного источника «текущее дело» (не фича → фича).
- **Старые конверты анкеты без `caseTitle`** (только dev-устройства) — S5 без подзаголовка.
- **Расширение `ConfirmDialog`** меняет его смысл («не только итог действия»): параметры
  по умолчанию сохраняют поведение входа — снимки AG-0006 не должны поменяться.
- **Дебаунс черновика** — последние ~500 мс ввода теряются, если приложение убито; сброс на
  `close` и перед отправкой закрывает обычные выходы.
- **Задвоение строк чипсов** при подстановке прошлой ситуации — принято до ответа по Q31.
- **Подпись «Прошлая ситуация»** рабочая до ответа дизайнера (Q30).

## Критерии готовности
- Против Mockoon: анкета → S4.5 «Дальше» → S5 с «Дело · {имя}» → ввод ≥ 40 символов и чипсы →
  «Разобрать» → `202` → заглушка S6, стек `[список дел, S6]`, черновик стёрт. `409` с «busy» →
  заглушка S6 с `turn_id` из ответа, черновик на месте. Нет сети (Mockoon остановлен) — тост,
  текст на месте; повтор уходит с тем же `Idempotency-Key`. S4.5 без сети — тост, остаёмся.
- Конец сессии (`401` на refresh) стирает черновики анкеты и S5.
- Unit: `composeMessage` (без чипсов, с чипсами, 2000 + все чипсы ≤ 2200), `SituationDraftRepositoryImpl`
  (битые данные, несколько дел, `remove`, reset), `SubmitSituationUseCase` (нет сессии — без запроса;
  `202`; `409`; сеть; тот же `message` — тот же ключ; другой — новый), `TurnRepositoryImpl`,
  data source хода, отправка анкеты с `caseTitle`, сверка `SituationHint.phrase` с ARB.
- Bloc: `SituationBloc` — пороги 0 / 1 / 39 / 40 / 2000 / 2001, подсказка, «Прошлая ситуация»,
  чипсы, дебаунс, все исходы отправки → команды; `SubmissionsBloc` — три исхода.
- Widget + golden (светлая тема, D48): S5 пусто, короткий текст с подсказкой, заполнено с чипсами,
  счётчик у предела и сверх предела, отправка, с «Прошлой ситуацией», стена; 360 × 640 и шрифт ×2;
  `AppTextArea` и `ConfirmDialog(account)` в ките; снимки AG-0006 не изменились.
- Стена: «Создать аккаунт» → S1.2, «У меня уже есть аккаунт» → S1.1, скрим не закрывает,
  «назад» закрывает и оставляет S5.
- Тексты §7 SPEC дословно в ARB; `check_ui_kit` без новых `alg-ignore`; тач-зоны ≥ 48.
- `fvm dart run melos run analyze` и `fvm dart run melos run test` зелёные.
- Документы обновлены (шаг 7), контракт — отдельным коммитом (шаг 1).
