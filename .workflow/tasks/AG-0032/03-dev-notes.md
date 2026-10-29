# Заметки разработки — AG-0032

Ветка `feature/AG-0032` от `origin/staging` (AG-0031 уже влита), 11 коммитов `a9e2810…086de5b`, не запушена.

## Что сделано
- **Шаг 1 — доки до кода** (`a9e2810`). D71 с пометкой о пересмотре в D51. Q67 — вопросы дизайнеру Д-119…Д-121 (позже добавлены Д-122 и Д-123), Q68 — бэкенду (`/me`, `/me/delete`, `/auth/logout`, лимит `429`). Q26 и Q66 расширены на аккаунт. Экран юриста — в followups §25. Правка аналитика в `openapi.yaml` проверена и закоммичена (`proposed`).
- **Шаг 2 — `common_base`** (`4cc7906`). `AppInfo` и `AppInfoService` на `package_info_plus 10.2.2`: собран debug APK и iOS без подписи на Flutter 3.47.2. `OnReturn` перенесён из `cases` в новый барель `common_base/widgets.dart`, к нему добавлен тест.
- **Шаг 3 — `tokens`** (`e3b7fb2`). `SessionAccountService.currentEmail()` и `forget()` с тестами.
- **Шаг 4 — очистка** (`0b6d46c`). В корневой список `LocalDataReset` добавлены `CasesLocalReset` (свёрнутость «Завершённых») и `RegistrationDraftLocalReset` (черновик регистрации). `AuthLocalReset` переиспользует `RegistrationDraftLocalReset`. Тест `core_di_module_test` проверяет **полный состав** списка, а не `containsAll`.
- **Шаг 5 — `auth`** (`f053ca7`). Встроенная политика `/policy`: экран без BLoC, каркас разделов SPEC §6, «редакция от {D}». Дата — константа `privacyPolicyEdition` рядом с `currentDisclaimerVersion`. Входы на политику — S0, S1.2 и S11. `AuthLinks`, `AuthConfig` и `lib/config/auth_config.dart` удалены. `AuthExit.profile`. `AppDateFormat.dayMonthYear` («1 октября 2026»).
- **Шаг 6 — `ui_kit`** (`d8e79c9`). `AccountCard`, `SettingsGroup` и `SettingsRow`. `ScreenHeader back` без подзаголовка и с параметром `leadingIcon: close`. Ссылка в `ChecklistRow`. Новые иконки. Секция «Профиль» в галерее, golden-снимок `test/profile/goldens/ag0032_light.png`, правила в `docs/design.md`.
- **Шаг 7 — модуль `modules/profile`** (`8dd7452`, тесты — `3b76150`):
  - domain:
    - `Account`, `ProfileData` (гость или аккаунт), `AccountFailure`;
    - юзкейсы `ReadProfileSessionUseCase`, `LoadAccountUseCase`, `PrepareLogoutUseCase`, `LogoutUseCase`, `DeleteAccountUseCase`;
  - data: DTO, мапперы, `AccountRepositoryImpl`, `AccountSignOutImpl`;
  - presentation: `ProfileBloc` с `ProfileView` и `ProfileDialogs`, `DeleteAccountBloc` с `DeleteAccountView`;
  - ARB — тексты SPEC §7.
- **Шаг 8 — `navigation`** (`8913ec5`):
  - `/profile` без гварда, `/profile/delete` с гвардом;
  - аватар на S2 — `CasesProfileTapped` и `CasesRouter.openProfile`;
  - `AuthExit.profile` в `auth_exits.dart` и в `VerifyEmailRouterImpl`: после входа или регистрации — снова S11, S1.4 пропускается;
  - `LoginRoute(email:)` для входа после выхода;
  - S1.5 в `PasswordResetRouterImpl` снимает себя (`maybePop`) вместо `popUntilRouteWithName(LoginRoute)`;
  - выход → стек `[Cases, Login(email)]`, удаление → `[Cases]` и тост.
- **Шаг 9 — Mockoon** (`b8f222c`). `GET /me` — два варианта ответа плюс 500 и 401. `POST /me/delete`: `wrong` / `rate` / `fail` / любой другой пароль. `POST /auth/logout` → 204. Правила — в `docs/install.md`.
- **Шаг 10 — доки по факту** (`086de5b`):
  - `design-documentation.md`: S11, S11-guest, политика, аватар на S2;
  - `code_rules/navigation.md`: `AuthExit.profile`;
  - `CLAUDE.md`, D71 дополнено.

## Отклонения от плана
| Пункт плана | Что сделано вместо | Почему |
|---|---|---|
| `LoadProfileUseCase` — `hasLiveSession` + `/me` в одном вызове | `ReadProfileSessionUseCase` сразу показывает гостя или почту из сессии, `LoadAccountUseCase` следом добирает подпись и числа | иначе экран ждёт сеть, а спиннер для загрузки экрана кит запрещает. Экрана загрузки и ошибки у профиля нет |
| `AccountSignOutImpl` с зависимостью `CaseListCacheReset` | только корневой `List<LocalDataReset>` | `CaseListCacheReset` уже в этом списке — кэш стирался бы дважды |
| `DisclaimerRouter.openPrivacyPolicy`, `RegisterRouter.openPrivacyPolicy` «заменяют» `AuthLinks` | методы созданы; на S1.2 добавлена ссылка в отметке согласия — `ChecklistRow.link` / `onLinkTap` | на S1.2 ссылки не было вовсе, а `ChecklistRow` ссылок не умел (вариант «а», согласовано) |
| `AppUrlLauncher` убрать | убран только из DI-модуля `auth`; в корне остался | им пользуется `app_bootstrap.dart` |
| Кит: `ConfirmDialog` и `StickyActionBar` «без правок» | `ScreenHeader` без подзаголовка и с крестиком (согласовано). `StickyActionBar` пропускает `destructive lg54` без соседа | шапки S11 и шага 2 из SPEC не ложились на `ScreenHeader`; «Удалить навсегда» `destructive lg54` в липкой панели — прямое требование SPEC, а кит пропускал только `primaryGlow` |
| `person_outline` у гостя | `AlgIcons.person` с `fill: 0`; у аккаунта — `fill: 1` | в Material Symbols это один глиф, контур и заливка различаются осью FILL |
| Тест `OnReturn` «перенести» | написан новый | в `cases` теста не было |
| Описание мок-правил в `mockoon/docs/install.md` | в `docs/install.md`, в общую таблицу | `mockoon/docs/` нет, правила остальных моков живут в `docs/install.md` |

## Ключевые решения
- **Порядок забвения в `AccountSignOutImpl`:**
  1. прочитать почту и refresh-токен;
  2. `TokensService.clear()`;
  3. корневой список `LocalDataReset`;
  4. `SessionAccountService.forget()`;
  5. `logout` через `unawaited`.

  Токены к моменту запроса уже стёрты, поэтому `AuthInterceptor` заголовок не подставит, на 401 refresh не запустит, а `SessionExpiredHandler` не сработает. Каждый шаг — в своём `try`, в лог пишется только тип ошибки, без почты и токенов.
- **Удаление:** после `204` — `forgetLocally()` без `logout`: сессии отозвал сервер.
- **Возврат после входа** — через `_targetOf(exit)` в `auth_exits.dart`: `back` → S5, `profile` → S11. Новые цели добавляются одной веткой.
- **Тост «Аккаунт и данные удалены»** показывается до `replaceAll` с контекста шага 2. Он живёт в корневом `Overlay` навигатора и переживает смену стека — это закреплено навигационным тестом.
- **`/me` не загрузился по «Удалить аккаунт»** — повторный `LoadAccountUseCase`. Не вышло — `Toast neutral` «Нет сети»; при 5xx тот же тост (⏳ Д-121). На 401 и отменённый запрос тост не показываем.
- **`429` на шаге 2:** минуты — вверх до целой, не меньше одной. `rate_limited` без `retry_after_sec` не маппится — уходит общий тост 5xx, как в `auth`.
- **Пароль** живёт только в state блока. `BlocObserver` в проекте нет, `Equatable.stringify` выключен — в логи пароль не попадает.
- **Заголовок «Введите пароль»** — `display`, как в SPEC, а не `h1` по правилу `design.md`: под шапкой, а не вместо неё.

## Затронутые файлы
- Новый модуль: `modules/profile/**`, регистрация в корневом `pubspec.yaml` и зависимость в `modules/navigation/pubspec.yaml`.
- `packages/common_base`: `services/app_info.dart`, `services/app_info_service.dart`, `widgets.dart` и `src/widgets/on_return.dart`, `localization/app_date_format.dart`, ARB с генерацией, `pubspec.yaml`.
- `modules/tokens`: `session_account_service.dart`, `session_account_service_impl.dart` и тест.
- `modules/auth`:
  - добавлено: `privacy_policy_screen.dart`, `privacy_policy_router.dart`, `registration_draft_local_reset.dart`;
  - изменено: `consent.dart` (редакция политики), `auth_exit.dart`, роутеры S0 и S1.2, `disclaimer_view/screen.dart`, `register_view.dart`, `auth_di_module.dart`, `auth.dart`, тестовая обвязка;
  - удалено: `auth_links*.dart`, `auth_config.dart`.
- `modules/cases`: `cases_local_reset.dart`, аватар в `cases_view.dart`, событие, команда и `CasesRouter.openProfile`; 12 golden-снимков S2 перегенерированы.
- `modules/ui_kit`: `account_card.dart`, `settings_group.dart`, `checklist_row.dart`, `screen_header.dart`, `sticky_action_bar.dart`, `alg_icons.dart`, галерея (`profile_section.dart`), тесты и golden-снимок `ag0032_light.png`.
- `modules/navigation`:
  - добавлено: `app_router.dart` и `.gr.dart`, врапперы и реализации роутеров профиля, удаления и политики;
  - изменено: `auth_exits.dart`, `verify_email_router_impl.dart`, `password_reset_router_impl.dart`, `login_screen_wrapper.dart`, `cases_router_impl.dart`, `disclaimer_router_impl.dart`, `register_router_impl.dart`, `auth_guard.dart` (комментарий);
  - тесты: `profile_flow_test.dart`, `auth_flow_test.dart`, `app_router_test.dart`, `pump_navigation.dart`, `navigation_di_module_test.dart`.
- Корень: `lib/di/core_di_module.dart` (список очистки, `AppInfoService`, без `AuthConfig`), `test/di/core_di_module_test.dart`, удалён `lib/config/auth_config.dart`.
- `mockoon/alimentgo_mock.json`, `docs/install.md`.
- Доки: `docs/decisions.md`, `docs/open-questions.md`, `docs/followups.md`, `docs/design-documentation.md`, `docs/design.md`, `docs/code_rules/navigation.md`, `docs/api/openapi.yaml`, `CLAUDE.md`.

## Проверка
- `fvm dart run melos run analyze` — 0 issues (dart, dcl, bloc, l10n, ui).
- `fvm dart run melos run test`:
  - зелёные: `core_contracts` +30, `network` +83, `alimony_core` +97, `case_data` +197, `common_base` +97, `app_update` +15, `debug_service` +76, `cases` +223, `documents` +119, `reference` +47, `profile` +54, `plan` +140, `tokens` +51, `situation` +117, `submissions` +66, `navigation` +116, `turn` +176, `intake` +696; тесты приложения в корне — +49;
  - **`auth` +283 −27 и `ui_kit` +381 −19 — только golden-снимки.** Набор падений совпадает с `staging` один в один: для `ui_kit` сверено диффом списков, для `auth` — по счётчику. Это дрейф рендеринга, снимки не трогал.
- Сборки: `fvm flutter build apk --debug` и `fvm flutter build ios --debug --no-codesign` с `package_info_plus` проходят.
- **На устройстве: не прогонялось.** Ни один критерий плана «на устройстве против Mockoon» не проверен — для тестировщика это блокер. Важнее всего:
  - выйти и войти другим аккаунтом — S2, S5, S7 и «Новое дело» должны быть пустыми;
  - выход в авиарежиме;
  - тост после удаления держится 3 с поверх S2;
  - «назад» с политики сохраняет галочки S0 и S1.2;
  - «Версия» показывает реальные `{version} ({build})`.
- Харнесс: не нужен — модель, промпт, валидатор и контракт хода задача не трогает.

## Ревьюверу смотреть особо
- **`AccountSignOutImpl`** — полнота очистки. Что стирается, решает корневой список в `core_di_module.dart`. Его состав закреплён тестом `core_di_module_test`: новое хранилище с ПДн без записи в этот список тест не поймает, сверять глазами.
- **`PasswordResetRouterImpl`** теперь делает `maybePop`. Это верно, пока S1.5 открывается только поверх входа или шага 2 удаления; допущение записано в комментарии.
- **`StickyActionBar`:** ослаблен `assert` кита — `destructive lg54` без соседа.
- **`ScreenHeader`:** снят `assert` «у `back` всегда есть подзаголовок». Теперь правило держит только `design.md`.
- **`ProfileBloc._onLoad`:** при возврате на экран тем же аккаунтом числа `/me` не сбрасываются до ответа. Если почта в сессии другая — сбрасываются.
- **12 golden-снимков S2 в `cases`** перегенерированы осознанно: в шапке появился аватар.
- **`SessionExpiredHandler._authRoutes`** не менялся: при 401 на шаге 2 удаления стек `[Cases, Profile, DeleteAccount]` вернётся после входа. Это поведение AG-0031.

## Известные ограничения / TODO
- API `proposed`, ждёт бэкенда (⏳ Q68).
- Текст политики — каркас (⏳ Q26), срок уничтожения аккаунта — ⏳ Q66. В релиз ни то ни другое не идёт.
- Вопросы дизайнеру (Q67):
  - Д-119 — после удаления гостевой S2 вместо «S0.1» из SPEC;
  - Д-120 — текст `429`, сейчас черновик в ARB;
  - Д-121 — тост при 5xx `/me`;
  - Д-122 — `row-strong` против `h2` в шапке S11;
  - Д-123 — кнопка «Перейти ко входу» в «Ссылка отправлена» на S1.5 с шага 2 ведёт обратно на шаг 2.
- Экран юриста и группа ПОМОЩЬ — отдельная задача (⏳ Q40, followups §25).
- Без сети `logout` не отправляется и не откладывается — refresh-токен на сервере живёт до своего срока. Решено сознательно (D71).
- В моке удаление ничего не стирает: следующий вход — тот же аккаунт.
- Ссылка в `ChecklistRow` для скринридера сливается со строкой (`MergeSemantics`): отдельно ссылку не озвучить.

## Исправления по ревью/тестам (итерация 1)

Коммит `e0ae0aa`.

- **Критичное — шаг 2 удаления не закрывался** (петля `PopScope` ↔ `maybePop`).
  - `DeleteAccountRouterImpl.close` теперь вызывает `context.router.pop()`, как S9 в `document_router_impl.dart`. Решение «можно ли закрыть» принимает блок: во время отправки `DeleteAccountCloseCommand` не шлётся.
  - Тесты в `modules/navigation/test/routes/profile_flow_test.dart`: «крестик на шаге 2 — снова S11» и «системная «назад» на шаге 2 — снова S11» (`binding.handlePopRoute`). Оба проверяют стек `[Cases, Profile]`. То, что во время отправки шаг 2 не закрывается, по-прежнему проверяет `delete_account_bloc_test`.
- **Незначительное — числа `/me` переносились при любой почте.** Исправлен код, а не заметки.
  - `ProfileBloc._onLoad` переносит `known.account`, только если почта та же: сравнение после trim и нижнего регистра, как на сервере.
  - Если почта сессии не прочиталась, показанное остаётся: за время жизни экрана сессия не меняется. Пустая почта сессии подменяется почтой из `/me`.
  - `blocTest`: другая почта — числа сброшены; та же почта в другом регистре — остаются; почта не прочиталась — состояние не меняется.
- **Незначительное — пустая строка вместо почты.**
  - `AccountProfile.email` теперь `String?`, `ReadProfileSessionUseCase` больше не подставляет `''`.
  - Без почты и без ответа `/me` карточки аккаунта на S11 нет; группы, «Выйти» и «Удалить» работают.
  - Диалог выхода без почты показывает новый ключ `profileLogoutTextNoEmail` — «Дела, план и документы останутся в аккаунте.», первая фраза текста SPEC. Это черновик, вопрос дизайнеру ⏳ Q67 Д-124.
  - «Продолжить» в шаге 1 берёт почту из `account.email`: шаг 1 показывается только с ответом `/me`.
  - Тесты: юзкейс — аккаунт без почты; блок — выход без почты; экран — нет `AccountCard`, текст выхода без почты.
- **Проверка:**
  - `fvm dart run melos run analyze` — 0 issues;
  - тесты: `profile` +60, `navigation` +118, `common_base` +97 — зелёные;
  - на устройстве по-прежнему не прогонялось — для тестировщика это блокер.
- **Не исправлял — пункты «Вне scope» ревью:**
  - двойной `try/catch` в `PrepareLogoutUseCase` безвреден, правка не по замечанию;
  - текст политики «удаляются сразу» ждёт ответа ⏳ Q66 и Q26.

