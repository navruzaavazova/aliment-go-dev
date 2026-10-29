# План реализации — AG-0032

## Подход

**Новый фичевый модуль `modules/profile`.** В нём S11 и S11-guest одним роутом, диалог выхода, шаг 1 удаления (диалог), шаг 2 удаления (экран) и их данные: `GET /me`, `POST /me/delete`, `POST /auth/logout`. Модуль зависит от `tokens` (сессия, refresh-токен, почта из сессии) и `case_data` (`LocalIntakeDraftService.status()` — для варианта `logout-draft`). От других фич не зависит (D46).

**Политика — в `modules/auth`, а не в `profile`.** Версия согласия `currentDisclaimerVersion` уже живёт в `auth`, а «редакция от {D}» привязана к ней. Два из трёх входов (S0, S1.2) тоже в `auth`. S11 открывает политику через свой роутер, роут кладёт навигация. Внешняя ссылка не нужна, поэтому `AuthLinks`, `AuthConfig` и `lib/config/auth_config.dart` удаляются целиком: кроме `privacyPolicyUrl`, в них ничего нет.

**Одна служба очистки для выхода и удаления — `AccountSignOut` в `profile`.** Порядок действий:
1. Прочитать refresh-токен.
2. `TokensService.clear()`.
3. Корневой `List<LocalDataReset>` плюс `CaseListCacheReset`.
4. `SessionAccountService.forget()`.
5. При выходе — отправить `logout` через `unawaited`, ошибки глушить.

Токены к этому моменту уже стёрты, поэтому `AuthInterceptor` не подставит заголовок и не запустит refresh. Без сети запрос молча упадёт. Это и есть «не отправляется и не откладывается», проверка сети не нужна. Отдельной службы в `tokens` не делаем: там нет `TokensService.clear()` над списком фич, а список фич собирает корень — так же, как для `SessionAccountServiceImpl`.

**Возврат на S11 после входа гостя — новое значение `AuthExit.profile`.** Обобщённый `back` тоже возможен, но отдельное значение явнее и не трогает проверенный путь на S5 (D51).

**Версия — через `package_info_plus`** с обёрткой `AppInfo` в `common_base`. Альтернатива — `--dart-define` из CI: его легко не передать, и в dev-сборке версия была бы пустой.

**Решения, принятые на обсуждении:**
- Шаг 1 удаления без `/me`. Шаг 1 не открывается. По нажатию «Удалить аккаунт и данные» данные `/me` запрашиваются ещё раз. Если не вышло — `Toast neutral wifi_off` «Нет сети. Проверьте подключение». Для 5xx тот же тост, текст ⏳ — вопрос дизайнеру.
- Черновик регистрации при выходе и удалении стирается: в нём почта прошлого человека.

## Шаги

1. **Доки и решение — до кода.**
   - `docs/decisions.md`: D71. Пересмотр D51: S11 открыт гостю, гвард стоит на `/profile/delete`, не на S11. Пересмотр D68: кнопка профиля на S2. Плюс состав локальной очистки, политика встроена (внешний URL убран), `AuthExit.profile`, `package_info_plus`. Заголовок «D1–D71».
   - `docs/open-questions.md`: Q66 расширить на аккаунт (срок уничтожения, текст шага 1 и раздела «Как удалить»). В Q26 — текст политики, дата редакции, «каркас в релиз не идёт». Новые вопросы дизайнеру: (1) «→ S0.1» = гостевой S2; (2) текст и вид `429`; (3) тост при 5xx `/me` на шаге 1. Номера — по реестру.
   - `docs/followups.md`: экран юриста (SPEC §6a, Q40).
   - `docs/api/openapi.yaml` — правка аналитика уже в рабочей копии. Проверить и закоммитить в этой задаче.
   - Коммит `[AG-0032] доки: D71, вопросы, API профиля`.

2. **`common_base`: `AppInfo` и `OnReturn`.**
   - Добавить `package_info_plus`: точный пин, проверка `fvm flutter build apk --debug` и `ios --no-codesign` на Flutter 3.47.2.
   - `AppInfo { String version; String build; }` и `AppInfoService.read()` — в `services.dart`, регистрация в `CoreDiModule`. Падение плагина → `null`, строка «Версия» без значения.
   - Перенести `OnReturn` из `modules/cases/lib/presentation/widgets/on_return.dart` в `common_base` (Flutter, домена не знает): профилю он нужен так же, как S2 и S3. Обновить импорты в `cases_view.dart` и `case_hub_view.dart`, перенести тест.

3. **`tokens`: почта из сессии и забвение.**
   - Добавить в `SessionAccountService`:
     - `Future<String?> currentEmail()` — почта для карточки S11 без `/me` и для S1.1 после выхода;
     - `Future<void> forget()` — стереть `accountEmail` и `expiredSession`, не бросает.
   - Реализация — в `SessionAccountServiceImpl`, тесты рядом с существующими.
   - Refresh-токен для `logout` читается через `TokensService.getAuthToken()`, новых методов не нужно.

4. **Очистка: закрыть дыры.**
   - `modules/cases`: новый `CasesLocalReset implements LocalDataReset` — стирает `CasesStorageKey.archivedCollapsed`, по образцу `CaseLocalReset`. Добавить в корневой список `CoreDiModule`.
   - `modules/auth`: стирание черновика регистрации — отдельный `RegistrationDraftLocalReset implements LocalDataReset`. Добавить в корневой список. `AuthLocalReset` (дебаг) остаётся: он стирает ещё и согласие.
   - Сверить корневой список с SPEC. Стираются: анкета, S5, S7 с полями работодателя, отметки и пометки `CaseVisitService`, кэш списка дел, свёрнутость, черновик регистрации. Остаются: согласие, вердикт `app_update`, настройки дебага, кэш справочников `reference`. Тест на состав списка — в `test/` приложения.
   - Побочный эффект: 401 через сутки (`SessionAccountService._reset`) и дебаг-сброс теперь тоже стирают свёрнутость и черновик регистрации. Так и задумано, упомянуть в D71.

5. **`auth`: встроенная политика вместо ссылки.**
   - `domain/entities/privacy_policy.dart`: `PrivacyPolicy.edition` — дата редакции, константа рядом с `currentDisclaimerVersion`, с комментарием «поднимать вместе».
   - Экран `presentation/privacy_policy/`, без BLoC: статичный текст. Каркас:
     - `ScreenHeader` с «назад» и `subtitle` «редакция от {D}», шапка липкая;
     - разделы `row-strong` + абзацы `row` `onSurfaceVariant`;
     - пять разделов SPEC §6 — ARB-ключи `policySection*Title/Text`, текст-каркас с пометкой ⏳ Q26 в описании ключа.
   - `router/privacy_policy_router.dart` (`back`).
   - `DisclaimerRouter.openPrivacyPolicy` и `RegisterRouter.openPrivacyPolicy` заменяют `AuthLinks`. Галочки S0 и S1.2 сохраняются сами: экран кладётся поверх, а не заменяет.
   - Удалить `AuthLinks`, `AuthLinksImpl`, `AuthConfig`, регистрацию в `auth_di_module.dart` и `CoreDiModule`, `lib/config/auth_config.dart`, фикстуры в `modules/auth/test/support/fixtures.dart` и `modules/navigation/test/support/pump_navigation.dart`.
   - `AppUrlLauncher` в `auth` больше не нужен — убрать из зависимостей DI-модуля, если других пользователей нет.
   - `AuthExit.profile` с комментарием «на S11, S1.4 пропускается».
   - `LoginScreen.initialEmail` уже есть. Нужен только аргумент роута (шаг 8).

6. **`ui_kit`: компоненты профиля.**
   - `cards/account_card.dart` — `AccountCard`. Два вида:
     - аккаунт: `glass`, аватар 48 `tintPrimary` + `person` 24, почта `row-strong` в одну строку с многоточием, необязательная подпись `caption`;
     - гость: аватар `containerHigh`/`outlineVariant` + `person_outline` `onSurfaceMuted`, «Вы вошли как гость» · «Дело хранится только на этом телефоне».
   - `lists/settings_group.dart` — `SettingsGroup` (заголовок `caps` `onSurfaceMuted` через `SectionCaps`, карточка, грани `outlineVariant`) и `SettingsRow`:
     - высота 52, тач-зона ≥ 48;
     - иконка 20, подпись, необязательная вторая строка;
     - справа `value` или `chevron_right`;
     - тон `accent` / `muted` / `error`;
     - без `onTap` строка не нажимается («Версия»).
   - Проверить, что `ConfirmDialog` с `details` + `footnote` + `ConfirmSecondaryStyle.cancel` + `destructive` даёт `logout-draft` и `delete` без правок. Если плашке нужна иконка `edit_note` — она уже есть в `ConfirmDetailsList` (`(IconData, String)`).
   - Галерея: секция «Профиль». Golden-снимки `AccountCard` (аккаунт, длинная почта, без подписи, гость) и `SettingsGroup` (все тоны, значение, без нажатия).

7. **`modules/profile` — новый модуль** (melos/pub workspace, `analysis_options`, `flutter_test_config.dart` по образцу `cases`).
   - **domain:**
     - `entities/account.dart`: `Account {email, createdAt, AccountCounts counts}`, `AccountCounts {casesActive, casesTotal, documents, submissions}`.
     - `failures/`: `InvalidPasswordFailure`, `RateLimitedFailure(retryAfter: Duration?)`.
     - `repository_interfaces/account_repository.dart`: `getAccount()`, `deleteAccount(password)`.
     - `services/account_sign_out.dart`: `signOut()` и `forgetLocally()`. Первый — очистка + `logout`, второй — только очистка, после `204` удаления. Оба не бросают.
     - `entities/profile_session.dart`: sealed `GuestProfile` / `AccountProfile(email, account?)`.
   - **usecases:**
     - `LoadProfileUseCase`: `hasLiveSession()`. Гость → `GuestProfile`. Иначе `currentEmail()` + `getAccount()`. Ошибка `/me` → `AccountProfile(email, account: null)`. 401 уводит интерцептор.
     - `PrepareLogoutUseCase`: `LocalIntakeDraftService.status()`; черновик с `caseId == null` → строка «Новое дело · анкета, N из 6 шагов» (название — `casesDraftTitle`, шагов — `LocalIntakeDraft.stepCount`).
     - `LogoutUseCase` → `AccountSignOut.signOut()`, вернуть почту для S1.1.
     - `DeleteAccountUseCase(password)` → `deleteAccount`. При `204` — `forgetLocally()`.
   - **data:**
     - `account_urls.dart`;
     - `data_source/account_remote_data_source.dart` (`RestClientService`);
     - DTO `account_response.dart`, `delete_account_request.dart`, `logout_request.dart` — на `json_serializable`;
     - `mapper/account_mapper.dart`;
     - `mapper/account_failure_mapper.dart`: `400 invalid_password`, `429 rate_limited` с `retry_after_sec`, остальное — общий `AppFailure`; по образцу `auth_failure_mapper.dart`;
     - `repository/account_repository_impl.dart`;
     - `service/account_sign_out_impl.dart`: зависимости `TokensService`, `List<LocalDataReset>`, `CaseListCacheReset` (как `LocalDataReset`), `SessionAccountService`, источник данных, `Logger`. Каждый шаг очистки в своём `try`, как в `SessionAccountServiceImpl._reset`. Почта и пароль в лог не идут.
     - Источник `logout` — тот же `RestClientService`: токены уже стёрты, заголовок не подставится.
   - **di:** `ProfileDiModule`. Корневые зависимости — из `CoreDiModule`, как `List<LocalDataReset>` у токенов.
   - **presentation** (BLoC, без Cubit; команды — `UiCommandsConsumer`, как в `cases`):
     - `profile/` — `ProfileBloc`.
       - Состояния: загрузка; гость; аккаунт (почта, подпись или её отсутствие).
       - Подпись — «Аккаунт с {D}», часть «· {N} дел» только при `casesActive > 0`. Дата форматируется в виджете.
       - События: открыть политику; выйти; удалить; войти; создать аккаунт.
       - Выход: показать `ConfirmDialog` `logout` или `logout-draft` по `PrepareLogoutUseCase` → `LogoutUseCase` → роутер `toLoginAfterLogout(email)`.
       - Удалить: есть `counts` — шаг 1; нет — перезапрос; снова нет — тост «Нет сети».
       - Шаг 1: плашка `ConfirmDetailsList`: `cases` · `folder` · `schedule` · `person`. Нулевые строки скрыты, «Данные о вас, должниках и детях» — всегда. Сноска «Скачанные .docx на телефоне останутся.» «Продолжить» → роутер `openDeleteConfirm(email)`.
       - `OnReturn` → перечитать: гость вернулся вошедшим.
       - «Версия» `{version} ({build})` из `AppInfoService`.
     - `delete_account/` — `DeleteAccountBloc`, шаг 2:
       - `ScreenHeader` `close` «Удаление аккаунта» · «шаг 2 из 2»;
       - `AppTextField` `obscureText` с автозаполнением `password`;
       - «Забыли пароль?» → роутер `openPasswordReset(email)`;
       - `StickyActionBar` с «Удалить навсегда» `destructive lg54`, неактивна при пустом поле.
       - Отправка: кнопка в загрузке, поле и «закрыть» неактивны; системная «назад» при отправке не закрывает экран (`PopScope`).
       - Ошибки: `invalid_password` — поле `error` «Неверный пароль», введённое остаётся; `429` — поле `error` с черновым текстом «Слишком много попыток. Повторите через N мин» (⏳, минуты — округление `retry_after_sec` вверх); нет сети — `Toast neutral wifi_off`; 5xx — `Toast error` «Не удалось удалить аккаунт» · «Повторить» (повтор отправки).
       - `204` → роутер `toGuestHomeAfterDelete()`.
   - **router:** `profile_router.dart`: `back`, `openPolicy`, `openLogin`, `openRegister`, `toLoginAfterLogout(email)`, `openDeleteConfirm(email)`; `delete_account_router.dart`: `close`, `openPasswordReset(email)`, `toGuestHomeAfterDelete`.
   - **ARB** (`packages/common_base`): тексты SPEC §7 без группы ПОМОЩЬ. «Версия», заголовки групп «О ПРИЛОЖЕНИИ», «АККАУНТ», «Профиль» — из макета. `429` и описание ключа — ⏳.

8. **`navigation`.**
   - Роуты в `app_router.dart`:
     - `ProfileRoute` `/profile` — без гварда;
     - `DeleteAccountRoute` `/profile/delete` — с `authGuard`;
     - `PrivacyPolicyRoute` `/policy` — без гварда.
   - Комментарий графа и `AuthGuard` обновить: «S8–S10, удаление аккаунта; S11 открыт гостю (D71)».
   - Врапперы и `ProfileRouterImpl`, `DeleteAccountRouterImpl`, `PrivacyPolicyRouterImpl`:
     - `openLogin` → `LoginRoute(exit: AuthExit.profile)`, `openRegister` → `RegisterRoute(exit: AuthExit.profile)`;
     - `toLoginAfterLogout(email)` → `replaceAll([CasesRoute(), LoginRoute(email: email)])`;
     - `toGuestHomeAfterDelete` → `replaceAll([CasesRoute()])` + `Toast success check_circle` «Аккаунт и данные удалены», 3 с. Тост в корневом `Overlay`; показывать с контекста `navigatorKey`, а не со снятого экрана.
   - `LoginScreenWrapper`: новый аргумент `email` — подстановка без тоста. `initialEmail: expiry?.email ?? email`.
   - `auth_exits.dart`: `finishAuth` — `AuthExit.profile` и `ProfileRoute` в стеке → `popUntilRouteWithName(ProfileRoute.name)`, иначе как `home`. `backToLogin` — та же ветка, что у `back`, для S11.
   - `PasswordResetRouterImpl`: в `showLinkSent` и `showMailFailed(backToLogin)` вместо `popUntilRouteWithName(LoginRoute.name)` — снять S1.5 (`maybePop`). S1.5 всегда лежит прямо над входом или над шагом 2. Комментарий поправить.
   - `CasesRouterImpl.openProfile` → `push(ProfileRoute())`. В `CasesRouter` — метод `openProfile`. В `cases_view.dart` `RootHeader(trailing: IconCircleButton(person, …))` для гостя и для вошедшего. Семантика — ARB «Профиль».
   - `DisclaimerRouterImpl.openPrivacyPolicy`, `RegisterRouterImpl.openPrivacyPolicy` → `push(PrivacyPolicyRoute())`.
   - `SessionExpiredHandler._authRoutes` не меняется: политика — не экран входа, при 401 она остаётся в стеке.
   - `build_runner` для `app_router.gr.dart`.

9. **Mockoon** (`mockoon/alimentgo_mock.json`).
   - `GET /api/v1/me` → `200` `Account` (дела, документы, подачи ненулевые) + вариант с `cases_active: 0` по заголовку или правилу, как у соседних моков.
   - `POST /api/v1/me/delete`:
     - `204` на пароль из фикстуры входа;
     - `400 invalid_password` на любой другой;
     - `429` с `retry_after_sec` на пароль `rate`;
     - `500` на пароль `fail`.
   - `POST /api/v1/auth/logout` → `204`.
   - Описать правила в `mockoon/docs/install.md`.

10. **Доки по факту.**
    - `docs/design-documentation.md`: S11, S11-guest, политика, удаление. В строке S2 убрать «кнопки профиля нет до S11».
    - `docs/design.md`: `AccountCard`, `SettingsGroup`/`SettingsRow` в списке кита.
    - `CLAUDE.md`: строка AG-0032 в абзаце «Каркас…»; в структуре — `profile/` с описанием, `auth/` + «политика»; D1–D71.
    - `docs/code_rules/navigation.md` — `AuthExit.profile`, если там перечислены выходы.

## Затрагиваемые модули и файлы

- **Новый модуль:** `modules/profile/**`, регистрация в корневом `pubspec.yaml` (workspace) и в зависимостях `modules/navigation`.
- `packages/common_base`: `AppInfo`, `AppInfoService`, `OnReturn`, ARB `app_ru.arb`, `pubspec.yaml` (`package_info_plus`).
- `modules/tokens`: `session_account_service.dart`, `session_account_service_impl.dart` + тесты.
- `modules/auth`: политика (entity, экран, роутер), `disclaimer_router.dart`, `register_router.dart`, их view, `auth_exit.dart`, `RegistrationDraftLocalReset`. Удаление `auth_links*.dart`, `auth_config.dart`, правки `auth_di_module.dart`, `auth.dart`, тестовых фикстур.
- `modules/cases`: `CasesLocalReset`, `cases_router.dart`, `cases_view.dart` (аватар), перенос `on_return.dart`.
- `modules/ui_kit`: `account_card.dart`, `settings_group.dart`, галерея, goldens.
- `modules/navigation`: `app_router.dart`, `auth_guard.dart` (комментарий), `auth_exits.dart`, `password_reset_router_impl.dart`, `login_screen_wrapper.dart`, `cases_router_impl.dart`, `disclaimer_router_impl.dart`, `register_router_impl.dart`, новые врапперы и роутеры, `test/support/pump_navigation.dart`.
- Корень приложения: `lib/di/core_di_module.dart` (список очистки, `AppInfoService`, убрать `AuthConfig`), `lib/app_bootstrap.dart` (DI-модуль профиля, если нужен на корне), удалить `lib/config/auth_config.dart`.
- `mockoon/alimentgo_mock.json`, `mockoon/docs/install.md`.
- Доки: `docs/decisions.md`, `docs/open-questions.md`, `docs/followups.md`, `docs/design-documentation.md`, `docs/design.md`, `docs/api/openapi.yaml` (уже), `CLAUDE.md`.

## Вне scope

- Экран юриста и группа ПОМОЩЬ (SPEC §6a): отдельная задача, ждёт Q40.
- Финальный текст политики и реквизиты оператора — ⏳ Q26. В задаче только каркас.
- Смена почты и пароля, вход по SMS (§9.10).
- Пуши и напоминания: в приложении их нет.
- Письмо об удалении, срок уничтожения на сервере — бэкенд, ⏳ Q66.
- Отложенная отправка `logout` без сети — сознательно нет.
- `contract/` и `facts` не меняются; модель задача не трогает.

## Риски и запасные варианты

- **`package_info_plus` не собирается на Flutter 3.47.2.** Взять предыдущую совместимую версию. Не вышло — `--dart-define=APP_VERSION/APP_BUILD` из `fvm flutter build` с фолбэком «—». Решение записать в D71.
- **Неполная очистка — ПДн прошлого аккаунта у следующего человека.** Тест на состав корневого списка. Тест `AccountSignOutImpl`: каждый `LocalDataReset` вызван, сбой одного не останавливает остальные, токены стёрты до отправки `logout`. Ручная проверка на устройстве: выйти и войти другим аккаунтом — S2, S5, S7 и «Новое дело» чистые.
- **D51: гвард на S11 убран.** Тест навигации: гость открывает `/profile`, а `/profile/delete` без сессии ведёт на вход.
- **Смена `PasswordResetRouterImpl`.** Если появится вход на S1.5 не поверх входа и не поверх шага 2, `maybePop` поведёт не туда. Тест навигации на оба пути; комментарий о допущении — в коде.
- **Тост после `replaceAll`.** Если тост теряется при смене стека, перенести показ на S2 через аргумент `CasesRoute(notice: …)`.
- **`/me` и `/me/delete` пока только `proposed`.** Если бэкенд изменит форму, меняются DTO и мапперы `profile`; экраны от этого изолированы.
- **152-ФЗ.** Каркас политики и удаление без согласованного срока в релиз не идут. Пометка в D71 и в Q26/Q66.

## Критерии готовности

- **Поведение (на устройстве против Mockoon):**
  - Аватар на S2 открывает S11 у вошедшего и S11-guest у гостя.
  - Карточка: почта и «Аккаунт с {D} · {N} дел»; при `cases_active: 0` — без «· N дел»; без сети — почта из сессии без подписи; длинная почта обрезается.
  - Гость → «Создать аккаунт» или «Войти» → после входа S11 вошедшего, анкета перенесена.
  - Выход без анкеты и с анкетой без дела — правильный вариант диалога. После выхода — S1.1 с почтой, «назад» — гостевой S2. Выход работает в авиарежиме.
  - Удаление: шаг 1 с числами, нулевые строки скрыты. Шаг 2: пустое поле, неверный пароль, `429`, нет сети, `5xx` с «Повторить», «Забыли пароль?» → S1.5 → снова шаг 2. После `204` — гостевой пустой S2, тост 3 с, S0 не показывается.
  - Политика открывается с S0, S1.2 и S11 без сети; «назад» сохраняет галочки S0 и S1.2.
- **Тесты:**
  - unit: `SessionAccountServiceImpl.currentEmail/forget`, `CasesLocalReset`, `RegistrationDraftLocalReset`, `AccountSignOutImpl` (порядок, устойчивость к сбоям, ПДн не в логе), мапперы DTO и ошибок, четыре юзкейса;
  - `blocTest` для `ProfileBloc` и `DeleteAccountBloc` — все состояния и ветки;
  - widget-тесты на каждое состояние S11, S11-guest, шага 2 и политики;
  - навигация: `/profile` гостю, гвард на `/profile/delete`, `AuthExit.profile`, S1.5 → шаг 2, выход → `[Cases, Login]`, удаление → `[Cases]`;
  - golden-снимки новых компонентов кита (светлая тема, D48).
- `fvm dart run melos run analyze` чист, включая `tool/check_ui_kit.dart`. `fvm dart run melos run test` зелёный. Падающие golden'ы `auth` и `ui_kit` от дрейфа рендеринга не трогаем.
- D71 записано. `design-documentation.md`, `design.md`, `CLAUDE.md`, `open-questions.md` и `followups.md` обновлены. `openapi.yaml` закоммичен с `proposed`.
