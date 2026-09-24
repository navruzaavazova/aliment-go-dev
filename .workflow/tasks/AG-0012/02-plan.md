# План реализации — AG-0012

## Подход
Гость проходит S0 → анкету S4.1–S4.5 → S5 только на устройстве. Все запросы по делу откладываются до входа.
Контракт и HTTP API не меняются: используется `createCase` / `patchFacts` (`proposed`, AG-0009).

Три опоры:

1. **Один сервис создания дела на всё приложение.** В `case_data/domain` — интерфейс `PendingCaseService`
   («дело из анкеты на устройстве»). Реализует его существующий `IntakeSyncServiceImpl`: POST/PATCH,
   идемпотентность и ревизии там уже есть. Сервис переезжает из скоупа анкеты в корень (`CoreDiModule`):
   анкета, вход и S5 делят одну отправку за раз, двух параллельных `POST` не будет.
   Сервис сам проверяет сессию — без неё запроса нет (гость не упирается в `401` и чистку черновиков).
2. **Перенос после входа — хук.** `SessionOpenedListener` в `common_base/services` (парный `LocalDataReset`);
   `SessionOpener` зовёт слушателей после сохранения токенов, не дожидаясь их. `auth` об анкете не знает,
   список собирает корень.
3. **Возврат со стены — явный аргумент роута** `AuthExit { home, back }` на Login / Register / VerifyEmail.
   Живёт в `auth`, трактует его реализация роутера в `navigation`: `back` → `popUntilRouteWithName(SituationRoute)` —
   S5 живой, текст в памяти, S1.4 пропускается. Экраны auth аргумента не видят: враппер отдаёт его в `*RouterImpl`.

Отвергнуто:
- перенос черновика и отправки анкеты целиком в `case_data` — чище на перспективу, но переписывает AG-0009/0010;
- возврат по состоянию стека (`stackData.any(SituationRoute)`) — неявно, хуже тестируется;
- анонимный аккаунт на бэкенде — ПДн на сервере без хозяина (решено в анализе).

Решения по вопросам планирования (подтверждены владельцем):
- «У меня уже есть аккаунт» на S0 активна только с двумя отметками и сначала принимает согласие, затем S1.1.
- После S0 на S4.1 ведём только при **первом** согласии (согласия не было); при новой версии текста — как сейчас,
  через старт на S2.

## Шаги

### 1. Домен дела: `PendingCaseService` (`modules/case_data`)
- `domain/services/pending_case_service.dart`:
  - `Future<PendingCaseResult> ensureCreated()` — дело из анкеты есть или создано → `PendingCaseCreated(CaseRef)`;
    нет черновика анкеты → `PendingCaseAbsent`; не вышло → `PendingCaseFailed(reason: noConnection | server | storage | noSession)`.
    Исключений не бросает.
  - `Future<CaseRef?> current()` — дело, если уже создано (без сети).
  - `Stream<CaseRef> get created` — дело появилось (для шапки S5 после фонового переноса).
- `CaseRef` переезжает из `intake/domain/entities/case_ref.dart` в `case_data/domain/entities/` (нужен и ситуации);
  intake импортирует из `case_data`. Экспорт в `case_data.dart`.
- Тесты: только типы — логики нет.

### 2. Анкета: сервис отправки знает сессию и реализует `PendingCaseService` (`modules/intake`)
- `IntakeSyncServiceImpl`:
  - зависимость `TokensService`; в `_sendOnce` до любого запроса `hasLiveSession()` → нет —
    `SyncDeferred(reason: SyncDeferReason.noSession)` с `caseId`/`caseTitle` из состояния;
  - `implements IntakeSyncService, PendingCaseService`: `ensureCreated()` = `sync()` + маппинг исхода
    (`SyncSynced` / `SyncDeferred` с делом → `Created`; `SyncDeferred` без дела → `Failed(reason)`;
    `SyncCaseGone` → `Absent`; черновика нет → `Absent`);
  - `created` — из `outcomes`: первый исход с делом, `distinct` по id.
- `SyncDeferReason.noSession` — новое значение.
- Слушатель входа `IntakeSessionOpenedListener implements SessionOpenedListener` (`data/service/`):
  зовёт `sync()` без ожидания. Черновика нет → сервис сам вернёт `Deferred(storage)`, запросов нет.
- `IntakeDiModule`: сервис больше не регистрирует (берёт корневой `IntakeSyncService`), `dispose` уходит в корень.
- `SubmissionsBloc` (D50 для всех): сохраняет шаг и сразу `IntakeFinishedCommand()` без ожидания отправки;
  `IntakeNotSentCommand` и тосты с S4.5 уходят. Сохранённая отправка по-прежнему летит фоном.
- `IntakeStepRouter.openSituation(context)` — без `caseId`/`caseTitle`.
- `IntakeFlowBloc`: повтор отправки на входе/выходе остаётся (для гостя — молчаливый `noSession`).
- Тесты: сервис — гость не шлёт ни одного запроса (`verifyNever(createCase/patchFacts)`), вход → `POST` со снимком,
  `ensureCreated` для всех исходов, повтор с тем же ключом (есть), `created` эмитит один раз;
  слушатель входа; `SubmissionsBloc` — сразу к ситуации, без тостов. Существующие тесты S4.5 переписать.

### 3. Хук входа (`packages/common_base`, `modules/auth`)
- `common_base/lib/src/services/session_opened_listener.dart`: `abstract interface class SessionOpenedListener { void onSessionOpened(); }`,
  экспорт в `services.dart`.
- `SessionOpener`: `List<SessionOpenedListener>`; после удачного `saveAuthToken` зовёт каждого в `try/catch` с логом,
  не ожидая (сбой слушателя вход не отменяет). Покрывает вход, подтверждение почты и вход через S1.3.
- `AuthDiModule`: `getIt<List<SessionOpenedListener>>()` из корня.
- Тесты `SessionOpener`: слушатели зовутся после сохранения токенов, не зовутся при сбое сохранения,
  исключение слушателя не ломает вход.

### 4. Корень приложения (`lib/di/core_di_module.dart`)
- `registerLazySingleton<IntakeSyncService>(IntakeSyncServiceImpl(...), dispose: ...)` + алиас
  `PendingCaseService` → тот же экземпляр.
- `registerLazySingleton<List<SessionOpenedListener>>(() => [IntakeSessionOpenedListener(...)])`.
- Комментарий: почему сервис в корне (одна отправка за раз на анкету, вход и S5).
- Тест DI (`test/`): `PendingCaseService` и `IntakeSyncService` — один объект.

### 5. Ситуация без дела (`modules/situation`)
- `SituationArgs`: `caseId` и `caseTitle` nullable; `SituationArgs.pending()` (из анкеты) и
  `SituationArgs.existing(caseId, caseTitle, previousText)` (S3/S8 в будущем).
- Черновик S5: для дела из анкеты до создания — служебный ключ `SituationDraftRepository.pendingKey`;
  новый метод `rebind(from: pendingKey, to: caseId)` (переносит, если у `to` черновика нет; иначе стирает `from`).
- `SubmitSituationUseCase`:
  - нет сессии → стена (как сейчас), ввод пишется под текущий ключ;
  - есть сессия и дела нет → `PendingCaseService.ensureCreated()`; `Failed(noConnection)` → `NoConnectionFailure`,
    прочее → общий сбой (тосты D50 уже есть в блоке); `Absent` → общий сбой + лог (анкеты нет — баг пути);
  - дело есть → `rebind`, дальше ход как сейчас.
  - Исход `SubmitAccepted` несёт `caseId` (роутеру S6 он нужен).
- `SituationBloc`:
  - на старте в режиме `pending` — `current()`: есть дело → `rebind`, шапка — `title`; нет — «Новое дело»;
  - подписка на `created` → `rebind` + шапка; состояние хранит `caseId?` и `caseTitle?`;
  - `SituationView` берёт шапку из стейта, а не из аргументов.
- ARB: `situationNewCase` — «Новое дело» (единственная новая строка).
- `SituationDiModule`: `PendingCaseService` из корня.
- Тесты: use case — гость/создание/ошибки создания/`rebind`; блок — шапка «Новое дело» → `title` по `created`,
  черновик гостя переходит к делу; golden S5 «Новое дело».

### 6. Навигация и auth-роутеры (`modules/auth`, `modules/navigation`)
- `auth/domain/entities/auth_exit.dart`: `enum AuthExit { home, back }`, экспорт.
- Роуты: `LoginRoute`, `RegisterRoute`, `VerifyEmailRoute` получают `AuthExit exit = AuthExit.home`
  (у Verify — в `VerifyEmailArgs` не кладём: аргумент роута, враппер отдаёт в `VerifyEmailRouterImpl`).
- `*RouterImpl(exit)`:
  - Login `goToHome`: `home` → `replaceAll([Cases])`; `back` → `popUntilRouteWithName(SituationRoute.name)`.
    `goToRegister` / `goToVerifyEmail` / `goToPasswordReset` передают `exit` дальше.
  - Register `close` («Уже есть аккаунт? Войти») и «Вернуться ко входу»: вход в стеке есть → как сейчас;
    нет (регистрация открыта со стены) → `replace(LoginRoute(exit: exit))`.
  - Verify `goToAccountCreated`: `back` → `popUntilRouteWithName(SituationRoute.name)` (S1.4 пропущен);
    `home` — как сейчас.
  - PasswordReset — без изменений (возвращает на вход, у которого свой `exit`).
- `SituationRouterImpl.showAccountWall`: `RegisterRoute(exit: back)` / `LoginRoute(exit: back)`;
  `openTurn(caseId, turnId)` — без изменений; комментарий про D43 → новое решение.
- `IntakeStepRouterImpl.openSituation` → `SituationRoute(args: SituationArgs.pending())`.
- `AppRouter`: снять `authGuard` с `/intake` и `/situation`, остаётся на `/turn`; переписать doc-комментарий графа и `AuthGuard`
  (будущие S3, S8–S11 — под гвардом). `build_runner` для `app_router.gr.dart`.
- Тесты навигации: гвард не стоит на `/intake`, `/situation`; стоит на `/turn`; роутеры — `back` снимает до S5,
  `home` — к S2, регистрация со стены → вход с тем же `exit`.

### 7. Первый запуск и «У меня уже есть аккаунт» (`modules/auth`, `modules/navigation`)
- `AcceptDisclaimerUseCase` возвращает `isFirstConsent` (согласия раньше не было — читает `ConsentRepository` до записи).
- `DisclaimerBloc`: два действия — «Принять и продолжить» и «У меня уже есть аккаунт»; оба требуют отметок
  (`canAccept`) и принимают согласие; команды `DisclaimerDoneCommand(isFirstConsent)` и `DisclaimerLoginCommand`.
- `DisclaimerRouter`: `goToIntake` (`replaceAll([Cases, Intake])`), `goToStart` (как сейчас), `goToLogin` (`replaceAll([Cases, Login])`).
  Экран: первое согласие → `goToIntake`, иначе `goToStart`.
- `DisclaimerSheet`: вторая кнопка `situationWallHaveAccount` — вид рабочий до ответа дизайнера (новый Q).
  Если строка общая, переименовать ключ в нейтральный `haveAccount` и переиспользовать на стене, S0, S2.
- Заглушка S2: вторая кнопка «У меня уже есть аккаунт» → `LoginRoute()` (`exit: home`), только гостю.
  Флаг сессии — через `CasesStubScreen` с колбэком `Future<bool> Function() hasSession`; враппер берёт его у
  `AuthGuard` (граф его уже держит) — контейнер не трогаем. Заглушка временная, лишней инфраструктуры не делаем.
- Тесты: блок S0 (обе кнопки, первое/повторное согласие), use case согласия, golden S0 с новой кнопкой,
  widget заглушки (гость видит кнопку, вошедший — нет).

### 8. Документы
- `docs/decisions.md`: **D51** — гостевой режим до модели: пересматривает D43 (набор защищённых роутов, первый запуск,
  возврат со стены через `AuthExit`), D50 (S4.5 не ждёт, S5 создаёт дело) и уточняет D45 (сервис отправки в корне,
  без сессии не шлёт; ретрай ещё и после входа). В D43 и D50 — пометка «пересмотрено D51».
- `docs/open-questions.md`: Q27 → ✅ (ссылка на D51); новый ⏳ Q — дизайнеру: место и вид «У меня уже есть аккаунт» на S0 и S2.
- `docs/design-documentation.md`: строки старта, S0, S2, S5 («Новое дело», стена → возврат), S1.4 пропускается со стены.
- `docs/code_rules/navigation.md`: `AuthExit` и возврат со стены; `docs/code_rules/di.md` — корневой сервис отправки и `SessionOpenedListener`.
- `CLAUDE.md`: строка про AG-0012 в перечне сделанного; при необходимости — Q27 из таблицы не убирать (её там нет).
- Пункт DoD пакета AG-0011 «гость после регистрации возвращается на S5» — отметить закрытым здесь.

### 9. Проверка
- `fvm dart run melos run analyze`, `fvm dart run melos run test` — зелёные.
- Прогон на устройстве против Mockoon (сценарии ниже).

Порядок коммитов: 1–4 (домен и инфраструктура) → 5 → 6–7 → 8. Контракт не трогаем — отдельного `contract:`-коммита нет.

## Затрагиваемые модули и файлы
- `packages/common_base`: `services/session_opened_listener.dart` (новый), `services.dart`; ARB `app_ru.arb` (+`situationNewCase`, возможно переименование `haveAccount`).
- `modules/case_data`: `domain/services/pending_case_service.dart` (новый), `domain/entities/case_ref.dart` (перенос), `case_data.dart`.
- `modules/intake`: `data/service/intake_sync_service_impl.dart`, `data/service/intake_session_opened_listener.dart` (новый),
  `domain/entities/sync_outcome.dart`, `di/intake_di_module.dart`, `presentation/submissions/*`, `router/intake_step_router.dart`, `intake.dart`, тесты.
- `modules/situation`: `presentation/situation_args.dart`, `presentation/bloc/*`, `presentation/situation_view.dart`,
  `domain/usecases/submit_situation_use_case.dart`, `domain/entities/submit_outcome.dart`,
  `domain/repository_interfaces/situation_draft_repository.dart`, `data/repository/situation_draft_repository_impl.dart`, `di/situation_di_module.dart`, тесты.
- `modules/auth`: `domain/entities/auth_exit.dart` (новый), `domain/services/session_opener.dart`, `domain/usecases/accept_disclaimer_use_case.dart`,
  `presentation/disclaimer/*`, `router/disclaimer_router.dart`, `di/auth_di_module.dart`, `auth.dart`, тесты.
- `modules/navigation`: `routes/app_router.dart` (+`.gr.dart`), `guards/auth_guard.dart` (комментарий),
  `router_impls/{login,register,verify_email,disclaimer,situation,intake_step}_router_impl.dart`,
  `screen_wrappers/{login,register,verify_email,cases_stub}_screen_wrapper.dart`, `stubs/cases_stub_screen.dart`, тесты.
- `lib/di/core_di_module.dart`, тест DI в `test/`.
- `docs/decisions.md`, `docs/open-questions.md`, `docs/design-documentation.md`, `docs/code_rules/navigation.md`, `docs/code_rules/di.md`, `CLAUDE.md`.

## Вне scope
- Новые эндпоинты и изменения контракта; `GET /cases/{id}` остаётся `draft`.
- Фича `cases` (S2, S3): перенесённое дело на заглушке S2 не видно.
- Сохранение цели возврата между перезапусками (убили приложение посреди входа → S2).
- Чистка «дел без хозяина» на сервере и несколько гостевых дел.
- Срок жизни гостевого черновика и защита ПДн на общем телефоне (риск принят владельцем).
- Финальная вёрстка «У меня уже есть аккаунт» — после ответа дизайнера.
- `APP_MODE` / `Mock*`-реализации (⏳ Q18): работаем против Mockoon, как в AG-0009–0011.

## Риски и запасные варианты
- **Сервис отправки в корне живёт весь процесс** — стрим `outcomes` и подписка S4.x/S5 не должны течь. Подписки отменяются
  в `close()` блоков (`subscriptions`); `dispose` сервиса — корневым скоупом, рестарт из дебаг-меню проверить руками.
- **Случайный запрос гостя** → `401` → стёртые черновики. Гейт сессии в самом сервисе + тест `verifyNever`;
  у S5 гейт уже есть. Ручная проверка: гость проходит анкету с включённым HTTP-инспектором — ноль запросов `cases`.
- **Гонка входа и «Разобрать»**: фоновый `POST` после входа и `ensureCreated()` с S5 — одна отправка за раз
  в одном экземпляре; второй `POST` не уйдёт, а если и уйдёт — ключ идемпотентности тот же.
- **`popUntilRouteWithName(SituationRoute)` без S5 в стеке** (например, после `SessionExpiredHandler.replaceAll`) снимет всё.
  Запасной вариант в роутере: S5 в стеке нет → `replaceAll([Cases])`. Покрыть тестом.
- **Регресс S4.5/S5 (AG-0010, AG-0011)** — тесты S4.5 переписываются, а не удаляются; ручной прогон вошедшего пути.
- **Перенос черновика S5 (`rebind`)** при сбое хранилища — черновик — удобство (D45/AG-0011): сбой логируется, ввод на экране не теряется.
- **Переименование ARB-ключа** затронет стену S5 — если мешает, оставить `situationWallHaveAccount` и переиспользовать как есть.

## Критерии готовности
- Первый запуск: S0 → «Принять» → S4.1, под ней S2. Повторный запуск → S2. Новая версия текста S0 → S2.
- S0 и заглушка S2 (гость) → «У меня уже есть аккаунт» → S1.1 → после входа S2; вошедший кнопку на S2 не видит.
- Гость проходит S4.1–S4.5 и S5 без единого запроса `cases`/`turns` (тест + HTTP-инспектор).
- S4.5 → S5 без ожидания у всех; S5 без дела — «Дело · Новое дело»; после создания — `Case.title`.
- Стена → S1.2 → S1.3 → S5 с текстом и чипсами, S1.4 нет; стена → S1.1 → S5; переходы S1.2 ↔ S1.1 и через S1.5 сохраняют возврат.
  «Назад» на стене и с S1.1/S1.2 — S5, черновик цел. Разбор после возврата сам не запускается.
- Любой вход с гостевым черновиком → фоновый `POST /cases` со снимком; вход не ждёт сеть. Без черновика — запросов нет.
- «Разобрать» у вошедшего без дела → создание дела → ход → S6; нет сети / 5xx → тосты D50, текст на месте.
- Гвард только на `/turn`.
- Unit и widget-тесты новых состояний (S0 с двумя кнопками, S5 «Новое дело», S4.5 без ожидания), golden S0 и S5 обновлены.
- `melos run analyze` и `melos run test` зелёные.
- D51 записан, D43/D50 помечены, Q27 закрыт, новый Q дизайнеру заведён, `design-documentation.md` и `code_rules` обновлены.
