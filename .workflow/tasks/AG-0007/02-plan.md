# План реализации — AG-0007

## Подход

Модуль `modules/navigation` поднимается по образцу `olamiz/modules/navigation` и
правилам [code_rules/navigation.md](../../../docs/code_rules/navigation.md): граф роутов
с врапперами `@RoutePage()`, реализации роутер-интерфейсов на `context.router`, гвард
в DI, `RouterConfig<UrlState>` лениво-синглтоном, приложение на `MaterialApp.router`.
Переносится раскладка и правила, а не содержимое: сплеш, вход по номеру, вкладки и шиты
olamiz в граф не едут — граф строится по карте экранов alimentgo.

Порядок шагов подчинён одному риску: связка пинов `auto_route 11.1.0` +
`auto_route_generator 10.6.0` + `build_runner 2.16.1` подобрана под Flutter olamiz,
и на Flutter из `.fvmrc` проверяется только сборкой. Поэтому шаг 1 — пустой модуль
с одним роутом и прогон генерации: разъедется с `dart_code_linter 4.3.0` — останавливаемся
до того, как написан граф.

**Гвард — `resolver.redirect(LoginRoute())`, без возврата «на место»** (обсуждено, вариант A).
Альтернатива — `redirectUntil(LoginRoute(onResult: resolver.next))` как в olamiz — требует
нового аргумента роута и опционального колбэка в готовых `LoginScreen` и `LoginRouter`.
Ради заглушки `/intake` править сделанную задачу не стоит; возврат «на место» делается
отдельной задачей, когда появятся настоящие защищённые экраны. С `redirect` стек гостя —
`[Cases, Login]`: «назад» работает, после входа человек попадает на список дел.

**Переходы** — тайминги и кривые olamiz как умолчание (`holdOut`, `fadeIn`, `slideUp`):
дизайн про движение молчит, в коде — пометка ⏳ дизайнеру. `sheet` не переносится —
шитов в графе нет, это был бы мёртвый код.

**Тексты заглушек S2 и S4.1** — ключи `stub…` в ARB `common_base`, а не хардкод:
правило «строк в виджетах нет» сильнее нежелания класть временные строки в словарь.
Ключи помечены TODO на удаление и ⏳ дизайнеру.

## Шаги

### 1. Каркас модуля и проверка пинов — гейт всей задачи

- `modules/navigation/pubspec.yaml`: `name: navigation`, `resolution: workspace`,
  `auto_route: 11.1.0`; deps — `common_base`, `tokens`, `auth`, `ui_kit`;
  dev — `flutter_test`, `auto_route_generator: 10.6.0`, `build_runner: 2.16.1`,
  `mocktail: 1.0.5`, `core_contracts`, `network` (моки корневого скоупа в тестах графа);
  `uses-material-design: true`.
- `modules/navigation/analysis_options.yaml` → `include: ../../analysis_options.yaml`
  (как у `modules/auth`). Правило `avoid-banned-imports` на `auto_route` в корневом конфиге
  уже написано под этот модуль — трогать его не нужно.
- Корневой `pubspec.yaml`: `modules/navigation` в `workspace:`.
- Временный минимальный граф: `screen_wrappers/start_screen_wrapper.dart` + `AppRouter`
  с одним роутом.
- Прогон: `fvm flutter pub get` → `fvm dart run melos run gen` → `fvm dart run melos run analyze`.

**Гейт.** Резолв workspace не сошёлся или analyzer конфликтует с `dart_code_linter` —
останавливаемся и возвращаем вопрос пинов, версии наугад не подбираем.

### 2. Граф роутов

- `routes/navigation_motion.dart` — `rootFade` 240 / 200 мс `easeInOut`,
  `slideUp` 260 / 200 мс `easeOutCubic`, `*Of(context)` через
  `MediaQuery.disableAnimationsOf` (читается на создании роута). `tabFade` не переносим.
- `routes/transitions/root_transitions.dart` — `holdOut`, `fadeIn`, `slideUp`;
  кривая через `animation.drive(CurveTween(...))`, не `CurvedAnimation`.
- `screen_wrappers/` — 9 врапперов с `@RoutePage()`; роутер экран получает из враппера,
  не из DI: `start`, `disclaimer`, `login`, `register`, `verify_email` (`args: VerifyEmailArgs`),
  `account_created`, `password_reset` (`email: String`), `cases_stub`, `intake_stub`.
- `routes/app_router.dart` — `@AutoRouterConfig(replaceInRouteName: 'ScreenWrapper,Route')`:

  | путь | роут | переход |
  |---|---|---|
  | `/` (initial) | `StartRoute` | `holdOut` |
  | `/disclaimer` | `DisclaimerRoute` | `fadeIn` |
  | `/auth/login` | `LoginRoute` | `fadeIn` |
  | `/auth/register` | `RegisterRoute` | `slideUp` |
  | `/auth/verify` | `VerifyEmailRoute` | `slideUp` |
  | `/auth/created` | `AccountCreatedRoute` | `slideUp` |
  | `/auth/reset` | `PasswordResetRoute` | `slideUp` |
  | `/cases` | `CasesStubRoute` | `fadeIn` |
  | `/intake` | `IntakeStubRoute`, `guards: <AutoRouteGuard>[AuthGuard]` | `fadeIn` |

  Дип-линки не проектируются — закладываются только корни путей.
- `app_router.gr.dart` коммитится в git.

### 3. Роутер-имплы, заглушки, DI модуля

- `router_impls/` — 7 реализаций на `context.router`, диалоги берутся из `AuthDialogs`
  модуля `auth` (готовы, дублировать нечего):
  - `start_router_impl`: `goToDisclaimer` → `replace(DisclaimerRoute)`,
    `goToHome` → `replaceAll([CasesStubRoute])`;
  - `disclaimer_router_impl`: `goToStart` → `replace(StartRoute)` — старт решает заново;
  - `login_router_impl`: `canGoBack` → `context.router.canPop()`, `goBack` → `maybePop`,
    `goToHome` → `replaceAll([CasesStubRoute])`, `goToRegister` / `goToVerifyEmail` /
    `goToPasswordReset` → `push`, `showMailFailed` → `AuthDialogs.showMailFailed`
    (оба выхода оставляют на входе);
  - `register_router_impl`, `verify_email_router_impl`, `password_reset_router_impl`:
    `close` → `maybePop`, `backToLogin` → `popUntil` до `LoginRoute`,
    `goToVerifyEmail` → `push`, `goToAccountCreated` → `replaceAll([LoginRoute, AccountCreatedRoute])`
    (назад с S1.4 пути нет), `showLinkSent` → диалог и на вход;
  - `account_created_router_impl`: `goToIntake` → `replaceAll([CasesStubRoute, IntakeStubRoute])` —
    после подтверждения сессия жива, гвард пропускает, «назад» ведёт на список дел.
- `stubs/cases_stub_screen.dart`, `stubs/intake_stub_screen.dart` на `EmptyState` из кита;
  на S2 действие «Заполнить анкету» → `/intake`. Строки — новые ключи `stub…` в ARB
  `packages/common_base` + `fvm dart run melos run l10n`.
- `guards/auth_guard.dart` — `TokensService.hasLiveSession` (та же политика, что у старта)
  → `resolver.next()`, иначе `resolver.redirect(const LoginRoute())`.
- `di/navigation_di_module.dart` — `AuthGuard`, `AppRouter` (`navigatorKey` из `CoreDiModule`,
  `dispose: (router) => router.dispose()`), `RouterConfig<UrlState>` лениво-синглтоном,
  `SessionLifecycleService` → `SessionExpiredHandler`.
- `navigation.dart` — барел: `export 'package:auto_route/auto_route.dart' show UrlState;`
  и DI-модуль, больше ничего.

### 4. Приложение и истёкшая сессия

- `services/session_expired_handler.dart` — `SessionExpiredHandler implements SessionLifecycleService`,
  `AppRouter.replaceAll([LoginRoute()])`. Папки `services/` в раскладке
  `docs/code_rules/navigation.md` нет — добавить её в документ тем же коммитом.
- `lib/alimentgo_app.dart`: `MaterialApp.router(routerConfig: …)` вместо `home`; поле
  `navigatorKey` уходит — ключ теперь внутри `AppRouter`; `builder` дебаг-оверлея остаётся.
- `lib/app_bootstrap.dart`: `_buildApp` берёт `RouterConfig<UrlState>` из DI,
  `navigatorKey` резолвится только для `DebugOverlay`.
- `lib/di/core_di_module.dart`: `const NavigationDiModule()` в `dependencies`; поправить
  комментарий у `GlobalKey<NavigatorState>` («переедет в конфиг роутера» — переехал).
- `modules/tokens`: удалить `data/service/logging_session_lifecycle_service.dart` и его
  регистрацию в `TokensDiModule`, поправить doc-комментарий `SessionLifecycleService`;
  проверить `tokens_service_impl_test`.
- Проверить `test/di/core_di_module_test.dart` — состав корневого скоупа изменился.

### 5. D43 — гостевой режим (правка готового `modules/auth`)

- `domain/entities/start_target.dart` → `disclaimer | home`.
- `ResolveStartTargetUseCase` перестаёт спрашивать `hasLiveSession`: нет согласия →
  `_forgetDevice` + `disclaimer`, текст устарел → `disclaimer`, иначе → `home`.
  `TokensService` в зависимостях остаётся — им чистится устройство.
- `router/start_router.dart`: `goToLogin` удаляется — вход достижим через гвард;
  `presentation/start/start_view.dart` — две ветки.
- Тесты `auth`: `resolve_start_target_use_case_test`, `start_bloc_test`, `start_view_test`,
  `test/support/fake_routers.dart`.
- Документы: D43 в `docs/decisions.md` (+ заголовок «D1–D43», пометка к D41),
  старт в `docs/design-documentation.md`.

### 6. Тесты навигации и документы

- `test/support/pump_navigation.dart` — моки корневого скоупа (`TokensService`,
  `RestClientService`, `LocalStorage`, `SecureStorage`, `AppUrlLauncher`, `Logger`,
  `AuthConfig`), `pumpNavigation`, `stackOf`; образец — одноимённый файл olamiz.
- `test/routes/app_router_test.dart` — пути и их порядок, `initial` = старт,
  гвард висит на `/intake` и больше нигде.
- `test/guards/auth_guard_test.dart` — сессия жива → `next`; сессии нет → редирект на вход.
- `test/routes/auth_flow_test.dart` — стек по сценариям анализа: старт → S0 → старт → S2;
  гость S2 → `/intake` → вход; вход → `replaceAll([Cases])`; S1.1 → S1.2 → S1.3 → S1.4 → S4.1;
  истёкшая сессия → `replaceAll([Login])`.
- `test/routes/transitions/root_transitions_test.dart` — длительности и «уменьшить движение».
- `test/di/navigation_di_module_test.dart` — состав регистраций, `RouterConfig` — один экземпляр.
- Документы: закрыть `docs/followups.md` §2; `CLAUDE.md` — `modules/auth` в графе;
  базовая ветка в `docs/git.md`.

## Затрагиваемые модули и файлы

**Новое — `modules/navigation/`:** `pubspec.yaml`, `analysis_options.yaml`,
`lib/navigation.dart`, `lib/routes/app_router.dart` (+ `.gr.dart`),
`lib/routes/navigation_motion.dart`, `lib/routes/transitions/root_transitions.dart`,
`lib/screen_wrappers/` (9), `lib/router_impls/` (7), `lib/stubs/` (2),
`lib/guards/auth_guard.dart`, `lib/services/session_expired_handler.dart`,
`lib/di/navigation_di_module.dart`, `test/` (6 файлов + support).

**Правки:**
- `pubspec.yaml` — `workspace:`
- `lib/alimentgo_app.dart`, `lib/app_bootstrap.dart`, `lib/di/core_di_module.dart`
- `packages/common_base` — ARB-ключи заглушек
- `modules/tokens` — `di/tokens_di_module.dart`, удаление `logging_session_lifecycle_service.dart`,
  doc `session_lifecycle_service.dart`
- `modules/auth` — `start_target.dart`, `resolve_start_target_use_case.dart`,
  `router/start_router.dart`, `presentation/start/start_view.dart` и их тесты,
  `test/support/fake_routers.dart`
- `test/di/core_di_module_test.dart`
- `docs/decisions.md` (D43), `docs/design-documentation.md`, `docs/followups.md` §2,
  `docs/code_rules/navigation.md`, `docs/git.md`, `CLAUDE.md`

**Переиспользуем, а не пишем заново:** `AuthDialogs` (диалоги S1.5 и «письмо не отправилось»
уже в `auth`), `EmptyState` и тема `Alg*` из кита, `TokensService.hasLiveSession` как
единственная политика проверки сессии, `GlobalKey<NavigatorState>` из `CoreDiModule`,
раскладка и тесты `olamiz/modules/navigation`.

## Вне scope

- Дип-линки: закладываются только корни путей, схема и обработка — отдельная задача.
- Вкладки, оболочка с нижней навигацией, модальные шиты — в карте экранов их нет.
- Возврат «на место» после входа (`redirectUntil` + `onResult` в аргументах роута) —
  когда появятся настоящие защищённые экраны.
- Реальный набор защищённых роутов: сейчас гвард стоит на заглушке `/intake`.
- Настоящие S2, S3, S4.x — заглушки временные.
- `debug_service` не трогаем: дебаг живёт на общем `navigatorKey` вне графа. Следствие —
  дебаг-экраны pageless и закрываются сменой page-роута, поведение штатное.
- `APP_MODE` и флейворы (⏳ Q18), `Remote`-реализации новых эндпоинтов.
- Кнопка «выйти из гостя» на заглушке — хватает дебаг-меню «Сбросить сессию».

## Риски и запасные варианты

- **Пины `auto_route`.** Связка подобрана под Flutter olamiz; на Flutter из `.fvmrc`
  проверяется только сборкой, конфликт упрётся в `dart_code_linter 4.3.0`. Запасного
  варианта нет — поэтому шаг 1 стоит первым и работает как гейт: не сошлось — стоп и вопрос.
- **D43 задевает сделанную задачу.** Правятся `StartTarget`, юзкейс, роутер-интерфейс,
  вид и тесты `modules/auth` из AG-0006. Держим шаг 5 отдельным коммитом, чтобы правка
  готового кода была видна на ревью.
- **Цепочка веток** AG-0005 → AG-0006 → AG-0007 в `staging`: при сдвиге базы — rebase.
  Ветка `feature/AG-0007` от `staging`, `docs/git.md` («базовая — `main`») правится здесь же.
- **Ручная проверка входа требует Mockoon на 5054** — встроенных фикстур у `auth` нет.
  Без него проверяются только переходы, не сценарии с сервером.
- **`AppRouter` переживает рестарт из дебаг-меню** только если `dispose` реально зовётся:
  проверяется тестом DI-модуля и вручную — рестарт, затем переход по графу.

## Критерии готовности

- `fvm dart run melos run analyze` чист, `fvm dart run melos run test` зелёный.
- `app_router.gr.dart` в git и совпадает с результатом `melos run gen`.
- Импорт `auto_route` вне `modules/navigation` падает на `avoid-banned-imports`
  (правило уже есть — проверяем, что барел его не обходит).
- Тесты навигации покрывают: состав графа, гвард (обе ветки), шесть сценариев стека,
  длительности переходов с «уменьшить движение», состав DI.
- На устройстве (dev + Mockoon): первый запуск → S0 → S2; гость S2 → «Заполнить анкету» →
  вход → список дел; регистрация до S4.1; восстановление пароля с диалогом; рестарт
  из дебаг-меню и «Сбросить сессию» строят стек заново.
- `docs/followups.md` §2 закрыт, D43 записан в `docs/decisions.md`, расхождений между
  кодом и документами не осталось.
