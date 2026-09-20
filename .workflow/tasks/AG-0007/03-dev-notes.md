# Заметки разработки — AG-0007

## Что сделано

**Шаг 1. Каркас модуля и гейт на пинах** (`b116124`)
- `modules/navigation` с `pubspec.yaml`, `analysis_options.yaml`, временным графом из одного роута;
  модуль добавлен в `workspace:` корневого `pubspec.yaml`.
- **Гейт пройден:** связка `auto_route 11.1.0` + `auto_route_generator 10.6.0` + `build_runner 2.16.1`
  резолвится и генерирует на Flutter 3.47.2 из `.fvmrc`, конфликта с `dart_code_linter 4.3.0` нет.

**Шаг 2. Граф, переходы, врапперы, роутер-имплы** (`bc07957`)
- `routes/navigation_motion.dart` — `rootFade` 240/200 мс `easeInOut`, `slideUp` 260/200 мс
  `easeOutCubic`; `tabFade` не переносился. `routes/transitions/root_transitions.dart` —
  `holdOut`, `fadeIn`, `slideUp`; `sheet` не переносился (шитов в графе нет).
- 9 врапперов `@RoutePage()`, 7 реализаций роутер-интерфейсов `auth`, 2 заглушки на `EmptyState`,
  `AuthGuard` на `/intake`, 6 ключей `stub*` в ARB `common_base`.
- Граф: `/` (initial, старт) · `/disclaimer` · `/auth/login` · `/auth/register` · `/auth/verify` ·
  `/auth/created` · `/auth/reset` · `/cases` · `/intake` (с гвардом). `app_router.gr.dart` в git.

**Шаг 3. DI, барел, истёкшая сессия** (`97404e8`)
- `NavigationDiModule`: `AuthGuard`, `AppRouter` (общий `navigatorKey`, `dispose`),
  `RouterConfig<UrlState>` лениво-синглтоном, `SessionLifecycleService` → `SessionExpiredHandler`.
- `navigation.dart` — барел: наружу только DI-модуль и `UrlState`.
- `LoggingSessionLifecycleService` удалён из `modules/tokens`, регистрация переехала в навигацию.

**Шаг 4. Приложение** (`aba85e4`)
- `AlimentgoApp` на `MaterialApp.router` с `RouterConfig<UrlState>` вместо `home` и `navigatorKey`;
  `NavigationDiModule` в `CoreDiModule.dependencies`; `navigation` в зависимостях корневого пакета.

**Шаг 5. D43 — гостевой режим** (`ff46836`)
- `StartTarget` → `disclaimer | home`; `ResolveStartTargetUseCase` не спрашивает `hasLiveSession`
  (`TokensService` остался ради `_forgetDevice`); `goToLogin` убран из `StartRouter`, `StartView`
  и `StartRouterImpl`; поправлены doc-комментарии `LoginRouter.canGoBack` и `DisclaimerRouter`.
- D43 в `docs/decisions.md` (заголовок «D1–D43»), карта экранов в `docs/design-documentation.md`.

**Шаг 6. Тесты и документы** (`fabe3d0`, `c09edfb`)
- 27 тестов навигации: состав графа и пути, гвард на обеих ветках, шесть сценариев стека,
  длительности переходов с «уменьшить движение», состав DI.
- `docs/followups.md` §2 закрыт; `docs/code_rules/navigation.md` (папка `services/`, гвард
  параметром `AppRouter`, простой редирект, пины проверены); D28 — базовая ветка `staging`;
  чистка предпроекта перенумерована в AG-0009 (`CLAUDE.md`, `product-spec.md`, D41).

## Отклонения от плана

| Пункт плана | Что сделано вместо | Почему |
|---|---|---|
| Гвард — `resolver.redirect(LoginRoute())` | `router.push(const LoginRoute())` + `resolver.next(false)` | Метода `redirect` в auto_route 11 нет: в 11.0.0 переименован в `redirectUntil` (CHANGELOG). Взята штатная идиома библиотеки — так устроена фабрика `AutoRouteGuard.redirect`. Поведение плановое: стек `[Cases, Login]`, «назад» работает |
| `AppRouter({super.navigatorKey})` как в olamiz | `AppRouter({required this.authGuard, super.navigatorKey})` | Гвард живёт в DI, а в графе нужен экземпляр. Роутер к контейнеру не ходит — гвард приходит параметром |
| `test/widget_test.dart` в плане не упомянут | Переписан на фейковый `RouterDelegate` | `AlimentgoApp` потерял `home` и `navigatorKey`, старые кейсы не компилировались. Настоящий `AppRouter` в тест приложения не завести: `auto_route` вне `modules/navigation` запрещён линтером |
| Заглушка S4.1 без действия | Добавлено «К списку дел» → `maybePop()` | `EmptyState` требует `actionLabel` и `onAction`: пустое состояние без выхода — дефект (SPEC §7, правило 14). Текст черновой, ⏳ Q24 (5) |
| «Базовая ветка правится в `docs/git.md`» | Правка в `docs/decisions.md` D28 и `docs/followups.md` | В `git.md` базовой ветки нет — она записана только в этих двух местах |
| Коммит на шаг | Шаги 2 и 3 разделены иначе: граф целиком одним коммитом, DI+барел вторым | Врапперы, роутер-имплы, заглушки и гвард ссылаются друг на друга — промежуточный коммит не компилировался бы |
| Переименование AG-0007 → AG-0009 в шагах не значилось | Сделано вместе с документами шага 6 | Есть в решениях анализа; иначе `CLAUDE.md` и D41 ссылались бы на занятый номер |

## Ключевые решения

- **`SessionExpiredHandler` получает роутер геттером `AppRouter Function()`, а не объектом.**
  Прямая зависимость замкнула бы круг: `TokensService` → `SessionLifecycleService` →
  `SessionExpiredHandler` → `AppRouter` → `AuthGuard` → `TokensService`, и get_it упал бы
  на создании `TokensService`. Ленивый резолв по месту вызова разрывает круг — так же устроен
  `AuthInterceptor` с `Dio` в `modules/tokens`.
- **Заглушки не имеют роутер-интерфейсов** — переходы задаются в их врапперах колбэками.
  Заглушка временная и живёт в модуле навигации; интерфейс в несуществующем модуле `cases`
  заводить не за что.
- **`VerifyEmailRouterImpl.goToAccountCreated` делает `replaceAll([LoginRoute, AccountCreatedRoute])`**:
  под S1.4 остаётся вход — на случай выхода из аккаунта до первого дела. Регистрации и экрана кода
  под ней не остаётся (SPEC §2: назад пути нет).
- **`popUntilRouteWithName(LoginRoute.name)` в диалогах** `register` / `verify_email` /
  `password_reset`: вход всегда лежит под этими экранами, отдельного роута для «вернуться ко входу»
  не нужно.
- **Тесты стека дёргают роутер-имплы через контекст смонтированного экрана**, а не гоняют экраны
  через сеть: что экран зовёт роутер — проверено в `modules/auth`, задача навигации — куда этот
  вызов приводит. Исключение — S0 и заглушка S2: там жмутся настоящие кнопки.
- **Тайминги переходов — умолчание olamiz**, в коде помечены `TODO` с ⏳ Q24 (4): пакет
  дизайна AG-0006 про движение молчит.

## Затронутые файлы

**Новое — `modules/navigation/`:** `pubspec.yaml`, `analysis_options.yaml`, `lib/navigation.dart`,
`lib/routes/app_router.dart` (+ `.gr.dart`), `lib/routes/navigation_motion.dart`,
`lib/routes/transitions/root_transitions.dart`, `lib/screen_wrappers/` (9),
`lib/router_impls/` (7), `lib/stubs/` (2), `lib/guards/auth_guard.dart`,
`lib/services/session_expired_handler.dart`, `lib/di/navigation_di_module.dart`,
`test/` (5 файлов + `support/pump_navigation.dart`).

**Правки:**
- `pubspec.yaml` — `workspace:` и зависимость `navigation`
- `lib/alimentgo_app.dart`, `lib/app_bootstrap.dart`, `lib/di/core_di_module.dart`
- `packages/common_base/lib/localization/app_ru.arb` (+ генерация)
- `modules/tokens` — `di/tokens_di_module.dart`, `domain/services/session_lifecycle_service.dart`,
  удалён `data/service/logging_session_lifecycle_service.dart`
- `modules/auth` — `domain/entities/start_target.dart`,
  `domain/usecases/resolve_start_target_use_case.dart`, `router/start_router.dart`,
  `router/login_router.dart`, `router/disclaimer_router.dart`,
  `presentation/start/start_view.dart`, `test/support/fake_routers.dart`,
  `test/domain/usecases/resolve_start_target_use_case_test.dart`,
  `test/presentation/start/start_view_test.dart`
- `test/widget_test.dart`, `test/di/core_di_module_test.dart`
- `CLAUDE.md`, `docs/decisions.md` (D28, D41, D43), `docs/design-documentation.md`,
  `docs/followups.md` (§2, мелочь про ветку), `docs/code_rules/navigation.md`,
  `docs/product-spec.md`

## Проверка

- **analyze:** `fvm dart run melos run analyze` — чисто. `analyze:dart` No issues, `analyze:dcl`
  0 issues, `bloc lint` 0, l10n совпадает с ARB, кит — 216 файлов, хардкода и голого Material нет.
- **test:** `fvm dart run melos run test` — All tests passed. По пакетам: core_contracts 30 ·
  network 65 · common_base 54 · tokens 35 · debug_service 76 · ui_kit 244 · auth 288 ·
  **navigation 27** · приложение 47.
- **Кодогенерация:** после `melos run gen` дерево чистое — `app_router.gr.dart` в git совпадает
  с результатом генерации.
- **Запрет `auto_route` вне модуля** проверен вручную: временный импорт в `lib/main.dart` даёт
  `ERROR avoid-banned-imports`, барел его не обходит.
- **На устройстве: не прогонялось.** Ни dev, ни Mockoon не запускались — для тестировщика это
  блокер, а не примечание. Не проверено живьём: первый запуск → S0 → S2; гость → «Заполнить
  анкету» → вход → список дел; регистрация до S4.1; восстановление пароля с диалогом; рестарт
  из дебаг-меню и «Сбросить сессию»; дебаг-оверлей поверх графа. Вход требует Mockoon на 5054 —
  встроенных фикстур у `auth` нет (D41).
- **Харнесс:** не запускался и не требовался — задача не трогает промпт, `TurnValidator`
  и контракт хода.

## Ревьюверу смотреть особо

- **`SessionExpiredHandler` и круг зависимостей** (`modules/navigation/lib/services/`,
  `di/navigation_di_module.dart`). Ленивый геттер роутера — единственное, что не даёт get_it
  упасть на создании `TokensService`. Тестом прямо не закрыт: круг ловится только поднятием
  всего корневого скоупа, это делает `test/di/core_di_module_test.dart`.
- **`AuthGuard` на `push` + `next(false)` вместо `redirect`** — поведение проверено юнит-тестом
  и сценарием стека, но API выбрано мной, а не планом.
- **Стек после S1.4** (`verify_email_router_impl`): `replaceAll([LoginRoute, AccountCreatedRoute])`.
  Оставлять ли вход под «Аккаунт готов» — решение на грани, в дизайне этого нет.
- **`test/widget_test.dart`**: фейковый `RouterDelegate` — обход запрета на `auto_route`.
  Если такой обход неприемлем, альтернатива — вынести тесты темы и словаря в `ui_kit`.
- **Правка сделанной AG-0006** (шаг 5): `StartTarget`, юзкейс, `StartRouter`, `StartView` и их
  тесты. Стоит сверить, что ни один сценарий входа при этом не потерялся.
- **`acceptDisclaimer` в `test/support/pump_navigation.dart`** жмёт S0 по текстам из ARB —
  сменится текст дисклеймера, тесты навигации упадут на непонятном `tap`.

## Известные ограничения / TODO

- **⏳ Q24 (4) и (5), дизайнеру:** тайминги и вид переходов (`navigation_motion.dart`);
  тексты заглушек S2 и S4.1 (6 ключей `stub*` в ARB, помечены `TODO: удалить вместе с заглушкой`).
  Номера заведены в итерации 1 по ревью.
- **⏳ Q27, владельцу:** что гость может без аккаунта, что с его делом при входе и какие экраны
  защищены на самом деле. Код не блокирует: фич ещё нет.
- **Гвард стоит на заглушке `/intake`** — временно, «как удобно». Настоящий набор защищённых
  роутов — отдельная задача после S3 и S4.x.
- **Возврат «на то же место» после входа не сделан** (`redirectUntil` + колбэк в аргументах роута):
  потребовал бы правки готовых `LoginScreen` и `LoginRouter`. Обоснование — D43.
- **Дип-линки не проектировались** — заложены только корни путей; схема и обработка отдельной задачей.
- **Заглушки S2 и S4.1 временные** — удаляются вместе с приходом `cases` и `intake`,
  роуты и их место в графе остаются.
- **`debug_service` не трогался:** дебаг-экраны — pageless-роуты поверх текущего page-роута
  и закрываются сменой роута. Поведение штатное, но на устройстве не проверено.

---

## Исправления по ревью (итерация 1)

Все девять замечаний `04-review.md` исправлены, отложенных нет. Два коммита:
`9f53d45` — код и тесты, `f8bd431` — документы.

### Важные

- **Двойной тап по «Заполнить анкету» клал два входа в стек.**
  `modules/navigation/lib/guards/auth_guard.dart` — перед `push` гвард смотрит `router.stackData`
  и не кладёт второй `LoginRoute`, если он уже в стеке; `resolver.next(false)` зовётся в любом
  случае. Чинил в гварде, а не во враппере заглушки: правка закрывает любой защищённый роут,
  а не одну кнопку, и это то же правило, что у шитов в `code_rules/navigation.md`.
  Два теста: юнит на гварде (`вход уже в стеке — второй не кладём`) и сценарий на настоящем
  графе (`два быстрых тапа кладут один вход, а не два`). **Сценарный тест проверен на откате:**
  без правки падает с `[CasesStubRoute, LoginRoute, LoginRoute]`.
- **`CLAUDE.md:108` — базовая ветка `main`.** Переписана на `staging` со ссылкой на D28:
  расхождение двух документов внутри одного MR.
- **Три ⏳ заведены в `docs/open-questions.md`.** `Q27` — гостевой режим: что человек может без
  аккаунта, что с его делом при входе, какие экраны защищены на самом деле (владелец).
  Дизайнерские два пункта дописаны в существующий `Q24`: (4) тайминги и вид переходов,
  (5) тексты заглушек S2 и S4.1. Пометки в коде переведены на номера:
  `navigation_motion.dart` → `⏳ Q24 (4)`, 6 описаний ключей `stub*` в ARB → `⏳ Q24 (5)`,
  D43 → `⏳ Q27`. Решение по форме — дизайнерские вопросы пунктами в Q24, а не отдельными
  номерами, чтобы список дизайнеру не рассыпался; если нужно иначе — переразбить дёшево.
- **`docs/design/auth/SPEC.md` §2 противоречил D43.** Над схемой поставлен блок-пометка:
  какие две строки устарели, как их читать, ссылки на карту экранов и D43. Схема и остальной
  текст пакета не тронуты — правится форма подачи, а не содержимое дизайнера.

### Незначительные

- **`EmptyState` в обеих заглушках прилипал к верху.** `Center` + `SingleChildScrollView`
  в `cases_stub_screen.dart` и `intake_stub_screen.dart`. Замерено временным тестом
  на 800×600: было `Rect(0, 0, 800, 257)`, стало `Rect(0, 171.5, 800, 428.5)`.
- **Две проверки ничего не проверяли.** В `navigation/test/di/navigation_di_module_test.dart`
  ужесточено до `isA<SessionExpiredHandler>()`. В `test/di/core_di_module_test.dart` тип лежит
  за барелом навигации, поэтому исправлен комментарий, а не сделана вид-проверка: сказано, что
  тест проверяет наличие регистрации, а конкретную реализацию — тест модуля.
- **`docs/code_rules/di.md`** — новый подраздел «Модуль, которому нужен чужой»: односторонняя
  связь `tokens` → `navigation`, четыре правила (оба модуля в `dependencies`, doc-комментарий
  с обеих сторон, тест одного модуля подставляет недостающее сам, таких связей держим единицы).
- **`pumpNavigation`** — `addTearDown(router.dispose)`.
- **`acceptDisclaimer`** берёт строки из словаря через контекст смонтированного S0
  (`AppLocalizations.of`), а не литералами: тексты дисклеймера ещё поменяются (⏳ Q25).

### Проверка после исправлений

- `fvm dart run melos run analyze` — чисто: `analyze:dart` No issues, `analyze:dcl` 0 issues,
  bloc lint 0, l10n совпадает с ARB, кит 216 файлов.
- `fvm dart run melos run test` — All tests passed. **navigation 29** (было 27, +2 на двойной
  тап), tokens 35, auth 288, common_base 54, приложение 47 — остальные пакеты без изменений.
- **На устройстве по-прежнему не прогонялось** — для тестировщика блокер прежний, план ручной
  проверки в `04-review.md` актуален целиком. Правка вёрстки заглушек (замечание 5) и двойной
  тап (замечание 1) на устройстве не смотрелись — только замерами и тестами.

### Не исправлялось осознанно

- **Дебаунс `push` в общем виде** (в `AppButton` или в хелпере навигации) — ревью само относит
  это к «вне scope»: точечной проверки в гварде достаточно, общий механизм — отдельная задача.
