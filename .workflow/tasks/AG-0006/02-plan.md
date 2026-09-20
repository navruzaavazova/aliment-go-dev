# План реализации — AG-0006

## Подход
`modules/auth` пишется по образцу `olamiz/modules/auth` (вход по телефону и OTP), а не копией: там уже решены
таймеры от дедлайна (`Clock`), маппер `ServerError.code` → доменная ошибка, состояния «неверный / истёк /
заблокирован», тестовая обвязка и фейковые роутеры. Один DI-модуль на все экраны входа — скоуп со счётчиком
ссылок, один BLoC на экран, одноразовые действия — `UiCommands`, диалоги показывает роутер
(`code_rules/navigation.md`).

Решения, принятые на плане (владелец):
1. **Навигация — отдельная задача, идёт раньше AG-0006** (`followups.md` §2, ID ещё не присвоен).
   Шаги 1–8 от неё не зависят: сеть, кит, `modules/auth` с тестами и снимками. Шаг 9 — подключение
   в граф — после её мержа.
   От задачи навигации AG-0006 ждёт: `modules/navigation` с `AppRouter`, DI-модулем, `RouterConfig<UrlState>`
   в DI, транзишнами, папкой `stubs/`; приложение на `MaterialApp.router`; `navigatorKey` в конфиге роутера.
   Роуты входа, заглушки S2/S4.1, `AuthGuard` и реакцию на истёкшую сессию добавляет AG-0006 (D35:
   фичемодуль сам правит граф).
2. **Коды ошибок 403 и 5xx — правка `network`, вариант (a).** Сейчас `NetworkErrorHandlerImpl` не читает тело
   у 403 и 5xx: `403 email_not_verified` с `resend_after_sec` пришёл бы `UnauthorizedFailure`, а `503 mail_unavailable` —
   `NetworkInfraFailure`. Правило: объект `detail` с непустым `code` — `ServerFailure` при любом статусе, кроме 401
   (на 401 держится refresh). Отвергнуто: менять коды в контракте — HTTP-семантика важнее, правка сети узкая.
3. **Тексты, которых нет в пакете дизайна, — черновики, вариант (b).** Ключ ARB с пометкой в `@description`
   «⏳ дизайнер №N», полный список — в `03-dev-notes.md`. В релиз модуль всё равно не уходит до Q25/Q26.
   Где у вопроса есть наше «Предложение» в `docs/questions-designer.md` — берём его; где есть подходящий
   готовый текст из SPEC — берём его. Список черновиков — ниже.
4. **Пакет дизайна — в git**, `docs/design/auth/`, без правок, как `tokens.json` в AG-0005.

Прочие решения плана:
- **Старт — невидимый роут `/` в `auth`**, а не решение в bootstrap: как сплеш olamiz, тестируется блоком,
  работает после рестарта из дебаг-меню. `ResolveStartTargetUseCase` → S0 / S1.1 / S2. Согласия нет совсем —
  чистим токены и черновик: Keychain на iOS переживает переустановку, а согласие в `SharedPreferences` — нет.
- **Черновик регистрации (e-mail) — `SecureStorage`:** это ПДн, а `LocalStorage` по своему doc — для флагов.
  Согласие (версия + дата) — `LocalStorage`.
- **Запрет голого Material включается в этой задаче** (`banMaterialWidgets = true`): D40 — «с первым экраном
  по дизайну», это он.

Ветка — `feature/AG-0006` от `feature/AG-0005` (в `main` нет ни AG-0004, ни AG-0005), после мержа навигации —
rebase на неё. Коммиты `[AG-0006] …`, squash при мерже.

### Поведение до ответов дизайнера
Значения по умолчанию — держим в одном месте каждого экрана, чтобы правка по ответу была точечной.

| № | По умолчанию |
|---|---|
| 5 | S1.1: шапка как в референсе, кнопка «назад» — только если есть куда вернуться (`onLeadingTap` по `canPop`) |
| 7 | S1.3 со входа: шапка та же, «назад» → S1.1 (pop); верный код → S1.4, как в графе |
| 8 | Перезапуск посреди регистрации → обычный старт (S1.1); S1.2 открывается с почтой из черновика |
| 9 | Новая версия дисклеймера при живой сессии: S0 → повторное решение старта → S2 |
| 10 | Сессия истекла → S1.1 без тоста, почту не подставляем |
| 11 | S0 на 360 × 640: верхняя часть (карточки, вордмарк) сжимается; не хватило — шит скроллится |
| 12 | Ссылка на политику → `AppUrlLauncher` по `AuthConfig.privacyPolicyUrl` (адрес — ⏳ Q26, до него заглушка в конфиге) |
| 14 | Тёмная тема — из токенов сама; снимки в обеих темах |
| 15, 36 | «Войти» / «Отправить ссылку» активны при непустых полях; ошибка формата почты — по нажатию |
| 16 | Выход из S1.1-e — при любой правке почты или пароля |
| 17 | «Глаза» и повтора пароля нет — как в макете |
| 18 | На время запроса поля и ссылки заблокированы, «назад» работает |
| 19 | `RuleChips`: выполнено — `done` с галкой, не выполнено — `inProgress`; «желательно — заглавная» всегда нейтральная, галку получает |
| 21 | После отсчёта (без ошибки) повтор — активная текстовая ссылка `accentText` |
| 22 | Неверный код во время отсчёта: ошибка + таймер; кнопка `secondary sm46` — когда отсчёт истёк |
| 25 | Отказ в повторе (`rate_limited`) — отсчёт от `retry_after_sec` тем же текстом таймера, без нового текста |
| 26 | Код отправлен повторно — только перезапуск отсчёта, без тоста |
| 28, 32 | Баннеры из пропсов референса не делаем — их нет в SPEC |
| 29 | `OtpField` из кита как есть, без `scale` |
| 33 | S1.5: на `rate_limited` кнопка выключена до конца `retry_after_sec`; «Попробовать ещё раз» в S1.5-err просто закрывает диалог |
| 34 | Нет сети на S1.5 — тост «Нет сети…», не диалог |
| 35 | Системная «назад» в S1.5-ok = «Перейти ко входу» |
| 37 | Блок названия — `h1`, как в SPEC |
| 38 | Письмо не ушло при регистрации, повторе кода, входе в неподтверждённый аккаунт — тот же `ConfirmDialog` с текстами S1.5-err |

**Черновики текстов** (ключ ARB с «⏳ дизайнер №N»):
- код устарел (№24) — наше предложение «Код устарел. Запросите новый»;
- блокировка (№2) — текст SPEC с подстановкой: «Слишком много попыток. Новый код можно запросить через {minutes} мин»;
- «сервер не ответил» вне входа — регистрация, код, повтор, восстановление (№20, №27, №34) — черновик в формате SPEC §5
  («что случилось + что делать», одна строка, на «вы»);
- подписи заглушек S2 и S4.1.

Нет сети — везде готовый «Нет сети. Проверьте подключение». Подзаголовки S1.3 и S1.5 (№4, №6) — тексты SPEC как есть.

## Шаги
Каждый шаг — отдельный коммит, после каждого `fvm dart run melos run analyze` и `fvm dart run melos run test` зелёные.

0. **Ветка и доки дизайна** — `[AG-0006] docs: D41, контракт auth, пакет дизайна`
   - `feature/AG-0006` от `feature/AG-0005`; первым коммитом — правки доков стадии анализа
     (`CLAUDE.md`, `openapi.yaml`, `decisions.md`, `design-documentation.md`, `followups.md`, `open-questions.md`, `product-spec.md`).
   - `docs/design/auth/`: `SPEC.md`, `screens.html` (`AG-0006 Экраны.dc.html`), `support.js` — побайтно из `docs/` задачи.
     Проверить, что HTML открывается из новой папки (путь к `support.js`); если ссылка абсолютная или на `uploads/` —
     оставить как есть и написать об этом в `docs/design/README.md`.
   - Ссылки из `docs/design.md` и `docs/design/README.md`.

1. **Сеть: ошибка с кодом** — `[AG-0006] network: ServerFailure для ошибки с code при любом статусе, кроме 401`
   - `packages/network/lib/src/network_error_handler_impl.dart`, `_mapBadResponse`: 401 → `UnauthorizedFailure` всегда;
     `ServerError.tryParse` дал непустой `code` → `ServerFailure<ServerError>` с исходным статусом; дальше как было
     (403 → Unauthorized, ≥ 500 → Infra, прочее → `ServerFailure` или Infra). Doc-комментарий класса — под новое правило.
   - Тесты `network_error_handler_impl_test.dart`: «5xx с detail-объектом» → `ServerFailure(503)`; новые — «403 с code»,
     «403 без code → Unauthorized», «401 с code → Unauthorized», «5xx со строкой → Infra» (есть, оставить).
   - Проверить потребителей: `UnauthorizedFailure` сейчас ловит только `TokensServiceImpl` на refresh (401) — не задет.
   - `decisions.md`: **D42** — правило, почему (коды auth `403 email_not_verified`, `503 mail_unavailable`), что отвергнуто
     (смена кодов в контракте).

2. **Кит** — `[AG-0006] ui_kit: ConfirmDialog, RuleChips, DocRow, RequirementsCard, obscureText`
   - `inputs/app_text_field.dart`: `obscureText` (при `true` — `enableSuggestions: false`, `autocorrect: false`).
   - `theme/alg_typography.dart`: `splashWordmark` (Manrope 800 / 34 / 1.0, трекинг 0.16em) и `splashCaption`
     (Inter 500 / 12 / 1.0, 0.16em) — из `docs/design/tokens.json`.
   - `feedback/confirm_dialog.dart` (SPEC §4): тон `success` / `error` (круг 56, тинт и граница по тону, иконка 26 FILL 1),
     `h1` + `secondary`, колонка действий gap 10 (`primaryGlow lg54` + необязательная ссылка `caption`, тач ≥ 48),
     карточка `containerLow`, радиус `card`, padding 22 · 20 · 18, поля 24, тень `sheetShadow` 0 16 44.
     `ConfirmDialog.show(context, …)` — `showGeneralDialog`: скрим `scrim`, `barrierDismissible: false`, 200 мс — скрим
     прозрачность, карточка прозрачность + сдвиг 8 снизу; при `MediaQuery.disableAnimationsOf` — без сдвига и без
     длительности. Системная «назад» — `PopScope` диалога: вторичное действие, если есть, иначе основное/закрытие —
     решает вызывающий колбэком.
   - `chips/rule_chips.dart`: пилюли 24, правило = подпись + выполнено + обязательно; тоны из `AlgStatusTone`
     (`done` / `inProgress` / нейтральный). Красного нет — `assert` не нужен, тона `error` в API просто нет.
   - `lists/doc_row.dart` в минимальном виде: иконка 18 (цвет — параметром), заголовок `rowTitle`, необязательный хвост,
     высота 40, тач-зона 48. Статусы и действие S8/S9 — задача той фичи.
   - `cards/requirements_card.dart`: `GlassPanel` + `SectionCaps`-заголовок + список `DocRow`.
   - Экспорт в `ui_kit.dart`; секции галереи; виджет-тесты; снимки светлая + тёмная; для `ConfirmDialog` — тест reduced motion
     (нет сдвига) и «скрим не закрывает».
   - `docs/design.md` §4 (`ConfirmDialog`) и §5.2 (`RuleChips`, `RequirementsCard`, `DocRow` — частично) — ✅.

3. **auth: пакет и domain** — `[AG-0006] auth: domain`
   - `modules/auth/pubspec.yaml` по образцу olamiz (те же пины): `common_base`, `core_contracts`, `network`, `tokens`, `ui_kit`,
     `equatable: 2.1.0`, `json_annotation: 4.12.0`; dev — `flutter_test`, `bloc_test: 10.0.0`, `mocktail: 1.0.5`,
     `build_runner: 2.16.1`, `json_serializable: 6.14.1`. Добавить в `workspace:` корневого `pubspec.yaml`.
   - `domain/entities/`: `email.dart` (trim + lowercase, проверка «есть @ и домен», максимум 254), `password_rules.dart`
     (8–128, цифра обязательна, заглавная желательна; при входе правила не проверяются), `email_sent.dart` (`resendAfter`),
     `consent.dart` (`version`, `acceptedAt`) + `currentDisclaimerVersion` с комментарием «поднять при правке текста S0»,
     `start_target.dart` (`disclaimer`, `login`, `home`), `auth_config.dart` (`privacyPolicyUrl`).
   - `domain/failures/auth_failure.dart` — sealed: `InvalidCredentialsFailure`, `EmailNotVerifiedFailure(resendAfter)`,
     `EmailTakenFailure`, `CodeInvalidFailure(attemptsLeft)`, `CodeExpiredFailure`, `CodeLockedFailure(retryAfter)`,
     `RateLimitedFailure(retryAfter)`, `MailUnavailableFailure`.
   - `domain/repository_interfaces/`: `AuthRepository` (`register`, `verifyEmail`, `resendCode`, `login`, `requestPasswordReset`),
     `ConsentRepository` (`read`, `accept`, `clear`), `RegistrationDraftRepository` (`readEmail`, `saveEmail`, `clear`).
   - `domain/services/clock.dart` — из olamiz.
   - `domain/usecases/`: `ResolveStartTargetUseCase` (нет согласия → очистить токены и черновик → `disclaimer`; версия устарела →
     `disclaimer`; `TokensService.hasLiveSession` → `home` / `login`), `AcceptDisclaimerUseCase`, `LoginUseCase` (сохраняет пару
     через `TokensService.saveAuthToken`), `RegisterUseCase` (сохраняет черновик e-mail), `VerifyEmailUseCase` (сохраняет пару,
     чистит черновик), `ResendCodeUseCase`, `RequestPasswordResetUseCase`.
   - Unit-тесты на каждую сущность и use case.

4. **auth: data** — `[AG-0006] auth: data`
   - `data/auth_urls.dart` — пять путей `/api/v1/auth/...` со ссылкой на `openapi.yaml` (`proposed`).
   - `data/dto/`: `register_request`, `login_request`, `verify_email_request`, `email_request`, `email_sent_response`,
     `token_pair_response` — `json_serializable`, генерация `fvm dart run melos run gen`, `*.g.dart` в git.
   - `data/data_source/auth_remote_data_source.dart` поверх общего `RestClientService` (с `AuthInterceptor` — у публичных
     эндпоинтов токена нет, заголовок не уйдёт).
   - `data/mapper/`: DTO → domain; `auth_failure_mapper.dart` — extension на `ServerError`, коды из `openapi.yaml`; нет
     обязательного числа (`attempts_left`, `retry_after_sec`, `resend_after_sec`) → `null`, ошибка остаётся общей.
   - `data/repository/`: `AuthRepositoryImpl` (`ServerFailure<ServerError>` → `AuthFailure` или как есть; `validation_error` 422 —
     как есть, экран покажет общий текст), `ConsentRepositoryImpl` (`LocalStorage`, дата ISO 8601),
     `RegistrationDraftRepositoryImpl` (`SecureStorage`), `data/storage/auth_storage_key.dart`.
   - `data/service/system_clock.dart`; `data/service/auth_local_reset.dart` — чистит согласие и черновик (для дебаг-меню),
     экспортируется из барела.
   - Тесты: маппер (каждый код, нет числа → `null`, чужой код → `null`), репозиторий (перевод ошибок, прочие пробрасываются),
     data source (путь, тело — мок `RestClientService`), хранилища.

5. **auth: экраны** — коммитами по экрану: `[AG-0006] auth: S0`, `… S1.1`, `… S1.2`, `… S1.3`, `… S1.4`, `… S1.5`
   - Раскладка экрана: `presentation/<screen>/<screen>_screen.dart` (DI, `DiScopeWidget<AuthDiModule>`),
     `<screen>_view.dart`, `bloc/` (`_bloc`, `_event`, `_state`, `_command`), `widgets/`; интерфейс роутера —
     `router/<screen>_router.dart`. `di/auth_di_module.dart` — фабрики, как в olamiz.
   - `presentation/shared/`: `countdown.dart` (`remainingUntil`, `мм:сс`, минуты вверх — из olamiz), перевод `AuthFailure` и
     общих ошибок в текст ARB, ссылка в тексте (S0).
   - **start** — без UI (фон `background`); блок зовёт `ResolveStartTargetUseCase`; `StartRouter.goToDisclaimer / goToLogin / goToHome`.
   - **S0** — сетка 28 × 28 `outlineVariant` с маской, три карточки `GlassPanel` с поворотом, вордмарк; шит `containerLow`
     с хэндлом, две `ChecklistRow`, `AppButton primaryGlow lg54 isEnabled` по двум отметкам, подпись со ссылкой.
     Отметки только в стейте блока. «Принять» → `AcceptDisclaimerUseCase` → `DisclaimerRouter.goToStart` (решение старта заново).
   - **S1.1 / S1.1-e** — почта (`emailAddress`, `AutofillHints.username`), пароль (`obscureText`, `AutofillHints.password`),
     `AutofillGroup`; «Забыли пароль?» → S1.5 с почтой; ответы: `InvalidCredentials` → ошибка на пароле, ссылка
     «Восстановить пароль», «Создать аккаунт» скрыта; `EmailNotVerified` → S1.3 (почта, `resendAfter`, источник — вход);
     `MailUnavailable` → диалог S1.5-err; нет сети → тост «Нет сети…»; прочее → тост «Не удалось войти…». Поля не сбрасываются.
   - **S1.2** — почта из черновика, пароль (`AutofillHints.newPassword`), `RuleChips` под полем с самого начала,
     `ChecklistRow` согласия (в API не уходит, ⏳ Q26), `InfoBanner surface` с `lock`, `StickyActionBar` «Создать аккаунт»
     с подписью «Уже есть аккаунт? Войти» (закрывает экран). `EmailTaken` → ошибка на поле почты; успех → `push` S1.3.
   - **S1.3 / S1.3-e** — аргументы `VerifyEmailArgs(email, resendAfter, source)`; `OtpField` (`oneTimeCode`, цифры);
     шестая цифра → проверка, кнопка в загрузке, поле `readOnly`. Фазы стейта: ввод, проверка, ошибка кода
     (`attemptsLeft`), код истёк, блокировка (`retryAfter`, отсчёт до конца, поле и повтор выключены). Повтор:
     успех → новый дедлайн; `RateLimited` → дедлайн от `retryAfter`; `CodeLocked` → блокировка; `MailUnavailable` → диалог.
     «Подтвердить» выключена при < 6 цифр и после ошибки, пока код не изменён. Успех → `VerifyEmailRouter.goToAccountCreated`.
   - **S1.4** — без блока и без `ScreenHeader`; `PopScope(canPop: false)`; круг 76, `display`, `RequirementsCard`
     (`gavel`, `person`, `receipt_long`), `StickyActionBar` «Заполнить анкету» (`arrow_forward` слева) с подписью →
     `AccountCreatedRouter.goToIntake`.
   - **S1.5** — почта из аргументов; «Отправить ссылку» → загрузка → `PasswordResetRouter.showLinkSent(email)` (S1.5-ok,
     «Перейти ко входу» → закрыть экран) или `showMailFailed()` (S1.5-err, «Попробовать ещё раз» → закрыть диалог и вернуть
     фокус в поле; «Вернуться ко входу»). `RateLimited` → кнопка выключена до конца отсчёта.
   - Строки — `packages/common_base/lib/localization/app_ru.arb` дословно из SPEC §5 и `docs/design/auth/screens.html`,
     у каждого ключа `description`; черновики — с «⏳ дизайнер №N». `fvm dart run melos run l10n`.
   - Тесты (`docs/code_rules/golden_tests.md`, `unit_tests.md`): `blocTest` каждого блока с `FakeClock`; виджет-тест на каждое
     состояние; снимки 10 состояний SPEC §1 + блокировка + код истёк, светлая и тёмная, 402 × 874; S0, S1.2, S1.3 — ещё
     360 × 640 и `textScale: 1.3`. Фейковые роутеры и обвязка — `test/support/` по образцу olamiz.

6. **Запрет голого Material** — `[AG-0006] tool: запрет голого Material включён`
   - `tool/check_ui_kit.dart`: `banMaterialWidgets = true`, комментарии про предпроект заменить на «включено в AG-0006».
     Исправить найденное в `lib/` и модулях.
   - `docs/design.md` §8, D40 — пометка «включено в AG-0006».

7. **Дебаг-меню: «Сбросить сессию»** — `[AG-0006] debug: сброс сессии`
   - `modules/debug_service`: `DebugMenuEntry.action(title, icon, onTap)` рядом с пунктом-экраном; экран меню различает оба вида.
     Тест экрана меню.
   - `lib/debug/app_debug_entries.dart`: пункт «Сбросить сессию» (строка — хардкод ru, как у всего дебаг-меню).
     Колбэк приходит из `AppBootstrap`: `AuthLocalReset` (собирается в корне из `LocalStorage` и `SecureStorage` корневого
     скоупа) → `AppRestarter.restart()`, который чистит токены.

8. **Mockoon и HTTP в dev** — `[AG-0006] mockoon: окружение auth`
   - `mockoon/alimentgo_mock.json` по образцу `olamiz/mockoon/olamiz_mock.json`, порт 5054 (5053 занят olamiz).
     Роуты: `/api/v1/auth/refresh` (200 / 401 `refresh_invalid`) и пять `auth`; правила — таблица `01-analysis.md`;
     500 — запасной ответ каждого роута, включается флажком «по умолчанию». Тела — строго по `openapi.yaml`.
   - Android: HTTP без TLS только в `android/app/src/debug` и `src/profile` (`network_security_config.xml` +
     `android:networkSecurityConfig` в их манифестах). Release, в том числе QA `dev`, — без изменений.
   - iOS: проверить на устройстве, что запрос на `http://<IP>:5054` проходит; нет — `NSAllowsLocalNetworking` в `Info.plist`.
   - `docs/install.md`: запуск Mockoon, дебаг-меню → сервер `custom` → `http://<IP мака>:5054` → «Применить и перезапустить»,
     таблица магических значений.

9. **Подключение к навигации** (после мержа задачи навигации) — `[AG-0006] navigation: вход в графе`
   - `modules/navigation/pubspec.yaml`: зависимость от `auth`.
   - `screen_wrappers/`: `start`, `disclaimer`, `login`, `register`, `verify_email` (args), `account_created`,
     `password_reset` (args) — `@RoutePage()`.
   - `router_impls/`: 7 реализаций. `replace` / `replaceAll`: старт → цель; S0 → старт; S1.1 → S2; S1.3 → S1.4
     (`replaceAll`: с S1.4 некуда назад); S1.4 → S4.1. `push`: S1.1 → S1.2, S1.5; S1.2 → S1.3 («назад» — S1.2 с полями).
     Диалоги S1.5 и «письмо не ушло» — `ConfirmDialog.show` в реализации роутера.
   - `routes/app_router.dart`: `/` (initial), `/disclaimer`, `/auth/login`, `/auth/register`, `/auth/verify`,
     `/auth/created`, `/auth/reset`, `/cases`, `/intake`; `melos run gen`, `app_router.gr.dart` в git.
   - `stubs/`: заглушки S2 и S4.1 на `EmptyState` из кита; `guards/auth_guard.dart` (`TokensService.hasLiveSession`,
     иначе `replaceAll([LoginRoute()])`) — на обеих.
   - `SessionExpiredHandler implements SessionLifecycleService` в `navigation` → `replaceAll([LoginRoute()])`.
     `TokensDiModule` перестаёт регистрировать `LoggingSessionLifecycleService` (удалить класс), регистрация —
     в `NavigationDiModule`. Обновить doc `SessionLifecycleService` и `tokens.dart`.
   - Тесты навигации: старт → три исхода, гвард, истёкшая сессия → S1.1, S1.4 не уходит назад.
   - Прогон на устройстве против Mockoon — все ветки таблицы анализа.

10. **Документы** — `[AG-0006] docs: …` (или прицепом к шагам, где правка появилась)
    - `decisions.md`: D42 (шаг 1); D40 — пометка про запрет Material (шаг 6).
    - `design-documentation.md` S0/S1 — состояния ✅.
    - `code_rules/navigation.md`: «гварды появятся со входом» → есть `AuthGuard`, как устроен.
    - `followups.md` §2 — AG-0006 как первый потребитель модуля навигации.
    - `CLAUDE.md` — модуль `auth` в структуре уже есть; сверить описание.
    - `03-dev-notes.md`: список черновиков текстов и значений по умолчанию с номерами вопросов дизайнеру.

## Затрагиваемые модули и файлы
- `packages/network` — `network_error_handler_impl.dart` + тест.
- `modules/ui_kit` — `app_text_field.dart`, `alg_typography.dart`; новые `confirm_dialog.dart`, `rule_chips.dart`, `doc_row.dart`,
  `requirements_card.dart`; галерея, тесты, снимки.
- `modules/auth` — новый модуль целиком (`lib/{data,domain,presentation,router,di}`, `test/`).
- `modules/tokens` — `tokens_di_module.dart`, удаление `logging_session_lifecycle_service.dart`, doc-комментарии (шаг 9).
- `modules/navigation` — роуты, врапперы, роутеры, гвард, заглушки, `SessionExpiredHandler` (шаг 9).
- `modules/debug_service` — `DebugMenuEntry.action`, экран меню.
- `packages/common_base/lib/localization/app_ru.arb` + сгенерированная локализация.
- `lib/app_bootstrap.dart`, `lib/debug/app_debug_entries.dart`.
- `pubspec.yaml` (workspace), `tool/check_ui_kit.dart`.
- `android/app/src/{debug,profile}/` — `network_security_config`; возможно `ios/Runner/Info.plist`.
- `mockoon/alimentgo_mock.json` (новый).
- `docs/`: `design/auth/` (новое), `design.md`, `design/README.md`, `decisions.md`, `design-documentation.md`,
  `code_rules/navigation.md`, `followups.md`, `install.md`.

## Вне scope
- Сам модуль навигации — отдельная задача (`followups.md` §2).
- Экраны S2 и S4.1 — только заглушки.
- Экран нового пароля и deep link из письма — ждём ответ №4.
- Magic link (№3), «глаз» и повтор пароля (№17).
- Передача согласий в API и второй чекбокс — ⏳ Q26; финальные тексты дисклеймера — ⏳ Q25.
- Перевод контракта `auth` в `confirmed` — после бэкенда.
- Чистка упоминаний предпроекта — AG-0007.
- Статусы `DocRow` для S8/S9 — задачи тех экранов.

## Риски и запасные варианты
- **Задача навигации задерживается.** Шаги 1–8 мержатся без неё: код готов, но недостижим, DoD модуля не закрыт.
  Запасной вариант — AG-0006 ставится поверх ветки навигации и мержится после неё.
- **Цепочка ветвей AG-0005 → навигация → AG-0006.** Мержить строго по порядку, rebase при каждом сдвиге базы;
  конфликты ожидаемы в `pubspec.yaml`, `app_ru.arb`, `lib/`.
- **Ответы дизайнера меняют S1.3 и S1.5.** Значения по умолчанию и черновики собраны в таблицах выше и в dev-notes —
  правка точечная; снимки перегенерировать только затронутых состояний.
- **Q26 добавит вторую отметку на S1.2 и согласия в `register`.** Правка экрана и контракта (`openapi.yaml`, версия, D-запись).
- **Бэкенд не примет коды и лимиты.** Правятся маппер, `openapi.yaml` и Mockoon; domain и экраны — нет.
- **Правка `network` меняет поведение для будущих фич** (5xx с `code` больше не `NetworkInfraFailure`). Сейчас это только
  auth; правило закреплено тестами и D42.
- **Без запущенного Mockoon dev-сборка дальше S1.1 не идёт** — осознанно (D41).
- **Keychain на iOS переживает переустановку.** Закрыто правилом `ResolveStartTargetUseCase`: нет согласия — чистим сессию и черновик.
- **HTTP к Mockoon с устройства.** Android блокирует HTTP без TLS — разрешаем только в debug/profile; QA-сборка (release `dev`)
  к Mockoon по HTTP не ходит — принимаем, Mockoon для разработчиков.
- **Путь к `support.js` в HTML-референсе** может сломаться при переносе в `docs/design/auth/` — см. шаг 0.

## Критерии готовности
- Все 10 состояний SPEC §1 достижимы на устройстве против Mockoon по графу §2; магические значения из таблицы анализа
  дают свои ветки; запуск с сессией → S2 без сети; «Сбросить сессию» → S0.
- Тексты совпадают со SPEC §5 и референсом буква в букву; черновики помечены «⏳ дизайнер №N» и перечислены в `03-dev-notes.md`.
- Чек-лист SPEC §8: одно главное действие (кроме S1.1), выключенные кнопки — `isEnabled: false`, чипы не красные, жёлтого нет,
  тач ≥ 48 у «Забыли пароль?», «Отправить код повторно», «Вернуться ко входу»; автозаполнение и клавиатуры у почты, пароля, кода;
  360 × 640 и `textScale: 1.3` не ломают S0, S1.2, S1.3; reduced motion убирает сдвиг диалога.
- Пароль не хранится и не логируется; токены — только secure storage; черновик — только e-mail, в secure storage.
- Тесты: unit — domain, маппер, репозитории, хранилища, `network`; `blocTest` — каждый блок; виджет-тест и снимок — каждое
  состояние; кит — новые компоненты; навигация — старт, гвард, истёкшая сессия.
- `fvm dart run melos run analyze` чист (запрет голого Material включён), `fvm dart run melos run test` зелёный.
- Доки: D42, D40, `design.md`, `design-documentation.md`, `code_rules/navigation.md`, `followups.md`, `install.md` обновлены.
