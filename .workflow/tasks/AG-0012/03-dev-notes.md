# Заметки разработки — AG-0012

Ветка `feature/AG-0012`, коммиты:
- b689f23 — шаги 1–4 (домен и инфраструктура);
- 7641868 — шаг 5 (S5);
- 4e195a4 — шаги 6–7 (навигация, S0, S2);
- 7a2ef38 — шаг 8 (доки).

Контракт и HTTP API не менялись, поэтому отдельного коммита `contract:` нет.

## Что сделано
- **Шаг 1. Домен дела `case_data`.**
  - `PendingCaseService` — «дело из анкеты на устройстве». Методы: `ensureCreated()`, `current()`, стрим `created`. Результат: `PendingCaseCreated | PendingCaseAbsent | PendingCaseFailed(noConnection | server | storage | noSession)`.
  - `CaseRef` переехал сюда из `intake`.
- **Шаг 2. Анкета.**
  - `IntakeSyncServiceImpl` реализует ещё и `PendingCaseService`.
  - Гейт сессии: `hasLiveSession()` проверяется до записи признака «POST уходит» и до любого запроса. Без сессии сервис возвращает `SyncDeferred(noSession)`.
  - Новые причины `SyncDeferReason`: `noSession` и `noDraft` («отправлять нечего»; раньше это отдавалось как `storage`).
  - `IntakeSessionOpenedListener` запускает `sync()` фоном.
  - S4.5 (`SubmissionsBloc`) сохраняет шаг и сразу открывает S5. `IntakeNotSentCommand` и тосты с S4.5 удалены. У `IntakeStepRouter.openSituation(context)` больше нет аргументов.
- **Шаг 3. Хук входа.**
  - `SessionOpenedListener` в `common_base/services`.
  - `SessionOpener` зовёт слушателей после сохранения токенов, не ждёт их и глотает их исключения (с записью в лог).
- **Шаг 4. Корень.**
  - `IntakeSharedDiModule` регистрирует `IntakeSyncServiceImpl` и два алиаса на тот же экземпляр: `IntakeSyncService` и `PendingCaseService`.
  - `CaseDiModule` перенесён в `CoreDiModule.dependencies` и убран из зависимостей `IntakeDiModule` и `SituationDiModule`.
  - Список `List<SessionOpenedListener>` собирается в корне.
- **Шаг 5. S5 без дела.**
  - `SituationArgs.pending()` / `SituationArgs.existing(...)`.
  - Черновик S5 без дела хранится под ключом `SituationDraftRepository.pendingKey`. `rebind(from, to)` переносит его к делу; если у дела уже есть свой черновик, остаётся он (он свежее).
  - `AttachSituationDraftUseCase`.
  - `SubmitSituationUseCase`: есть сессия, нет дела → `ensureCreated()` → `rebind` → ход. Если нет сети — `NoConnectionFailure`, прочее — новая `CaseNotCreatedFailure`.
  - `SubmitAccepted` и `SubmitTurnInProgress` теперь несут `caseId`.
  - `SituationBloc`: при старте спрашивает `current()` и подписан на `created`. Шапка берётся из стейта: «Дело · Новое дело» → `Case.title`. Новая строка ARB — `situationNewCase`.
- **Шаг 6. Навигация.**
  - `AuthExit { home, back }` в `auth/domain/entities`. Это аргумент `LoginRoute`, `RegisterRoute`, `VerifyEmailRoute`; враппер отдаёт его в `*RouterImpl`.
  - Хелпер `router_impls/auth_exits.dart` с методами `finishAuth` и `backToLogin`.
  - `VerifyEmailRouterImpl` при `back` пропускает S1.4.
  - Гвард снят с `/intake` и `/situation`, остался только на `/turn`.
  - Стена на S5 открывает вход и регистрацию с `exit: back`.
- **Шаг 7. Первый запуск и «У меня уже есть аккаунт».**
  - `AcceptDisclaimerUseCase` возвращает `isFirstConsent`: читает согласие до записи.
  - `DisclaimerBloc` — два действия. У `DisclaimerRouter` новые методы `goToIntake` и `goToLogin`.
  - На заглушке S2 кнопка видна только гостю: `AuthGuard.hasSession()`.
  - ARB-ключ `situationWallHaveAccount` переименован в `commonHaveAccount`.
- **Шаг 8. Доки.**
  - `decisions.md`: D51, пометки в D43, D45, D50.
  - `open-questions.md`: Q27 закрыт, новый Q32.
  - Обновлены `design-documentation.md`, `code_rules/navigation.md`, `code_rules/di.md`, `CLAUDE.md`.
  - Пункт DoD в `AG-0011/docs/SPEC.md` отмечен.
  - `followups.md` §10: `404` на S5 в задачу не вошёл.

## Отклонения от плана
| Пункт плана | Что сделано вместо | Почему |
|---|---|---|
| Шаг 4: сервис и алиасы — в `core_di_module.dart` | Сделан модуль `IntakeSharedDiModule` в `intake/di/`, в корне только одна строка в `dependencies`. `CaseDiModule` тоже в корне | Правило `code_rules/di.md` «Корневая часть фичевого модуля»: фичи в `CoreDiModule` не добавляются, data-слой анкеты наружу не экспортируется. Без `CaseDiModule` в корне сервису не из чего взять `CaseRepository`. Согласовано с владельцем |
| Шаг 6: `RegisterRouter.close` ведёт на вход, если входа нет в стеке | `close` (назад) отделён от нового `goToLogin` («Уже есть аккаунт? Войти» и «Вернуться ко входу») | Одна `close` на обе кнопки уводила бы «назад» с S1.2 (открытой со стены) на S1.1, а не на S5. Согласовано с владельцем |
| Шаг 6: `back` — `popUntilRouteWithName(SituationRoute)`, S1.2 без входа в стеке — `replace(LoginRoute(exit))` | Общий хелпер `auth_exits.dart`. `backToLogin`: вход есть в стеке — снять до него; нет — снять до S5 и открыть вход поверх | Одна трактовка на Login, Register, Verify и все диалоги «Вернуться ко входу», включая S1.3 со стены, где входа в стеке нет |
| Шаг 2: `SyncDeferReason.noSession` | Добавлен ещё `noDraft` | Нужно отличать «черновика нет» (`PendingCaseAbsent`) от «хранилище не прочиталось» (`PendingCaseFailed(storage)`) |
| Шаг 5: `Absent` — общий сбой | Отдельный тип `CaseNotCreatedFailure` | Блок показывает на него «Что-то пошло не так», как и на прочие ошибки, но в тестах и логах причина видна |
| Шаг 7: переименовать ключ ARB, «если строка общая» | `commonHaveAccount` вместо `situationWallHaveAccount` | Строка теперь на трёх экранах: стена, S0, S2 |

## Ключевые решения
- **Гейт сессии стоит в сервисе отправки, а не на экранах.** Анкета запускает отправку с каждого шага и со входа в анкету. Проверка на экранах пропустила бы хотя бы один вызов, а `401` стирает черновики. Гейт стоит до `markCreateSent`: иначе первый настоящий POST после входа посчитался бы повтором.
- **Порядок в `SituationBloc._onCaseCreated`: сначала `emit` дела, потом `rebind`.** Запись ввода с этой минуты идёт под `caseId`. Если запись успела раньше переноса, у дела лежит свежий черновик, и `rebind` старый pending просто стирает. В обратном порядке запись между `rebind` и `emit` оставила бы свежий текст под pending-ключом.
- **`created` сообщает о деле один раз** (`_announcedCaseId`). При `SyncCaseGone` память сбрасывается.
- **Заглушка S2 проверяет сессию только при создании.** После входа `finishAuth(home)` делает `replaceAll([Cases])`, экран собирается заново. Для временной заглушки этого достаточно.
- **`SessionOpener` не ждёт слушателей.** Вход не упирается в сеть: `POST /cases` уходит фоном. Если не ушёл, повторят шаг анкеты или «Разобрать».
- **Сложность `_sendOnce`.** Ветка «отправлять нечего» вынесена в `_nothingToSend`: dcl (cyclomatic complexity) ругался после добавления гейта.

## Затронутые файлы
- `packages/common_base`:
  - `services/session_opened_listener.dart` (новый), `services.dart`;
  - ARB `app_ru.arb`: `situationNewCase`, `commonHaveAccount`; сгенерированная локализация.
- `modules/case_data`:
  - `domain/services/pending_case_service.dart` (новый);
  - `domain/entities/case_ref.dart` (перенесён);
  - `case_data.dart`, `di/case_di_module.dart` (комментарий).
- `modules/intake`:
  - `data/service/intake_sync_service_impl.dart`, `data/service/intake_session_opened_listener.dart` (новый);
  - `di/intake_shared_di_module.dart` (новый), `di/intake_di_module.dart`;
  - `domain/entities/sync_outcome.dart`, `domain/repository_interfaces/intake_draft_repository.dart`;
  - `presentation/submissions/bloc/*`, `presentation/shared/intake_step_command*.dart`;
  - `router/intake_step_router.dart`, `intake.dart`, `pubspec.yaml` (+`tokens`);
  - тесты.
- `modules/situation`:
  - `presentation/situation_args.dart`, `presentation/bloc/*`, `presentation/situation_view.dart`, `presentation/situation_screen.dart`, `presentation/situation_dialogs.dart`;
  - `domain/usecases/submit_situation_use_case.dart`, `domain/usecases/save_situation_draft_use_case.dart`, `domain/usecases/attach_situation_draft_use_case.dart` (новый);
  - `domain/entities/submit_outcome.dart`, `domain/failures/case_not_created_failure.dart` (новый);
  - `domain/repository_interfaces/situation_draft_repository.dart`, `data/repository/situation_draft_repository_impl.dart`;
  - `di/situation_di_module.dart`;
  - тесты, golden `situation_new_case.png` (новый).
- `modules/auth`:
  - `domain/entities/auth_exit.dart` (новый), `domain/services/session_opener.dart`, `domain/usecases/accept_disclaimer_use_case.dart`;
  - `presentation/disclaimer/*`, `presentation/register/register_view.dart`;
  - `router/disclaimer_router.dart`, `router/register_router.dart`;
  - `di/auth_di_module.dart`, `auth.dart`;
  - тесты, golden S0 (6 снимков).
- `modules/navigation`:
  - `routes/app_router.dart` (+`.gr.dart`), `guards/auth_guard.dart`;
  - `router_impls/{auth_exits (новый), login, register, verify_email, disclaimer, situation, intake_step}`;
  - `screen_wrappers/{login, register, verify_email, situation, cases_stub}`, `stubs/cases_stub_screen.dart`;
  - `pubspec.yaml` (dev: `case_data`);
  - тесты.
- `lib/di/core_di_module.dart`, `test/di/core_di_module_test.dart`.
- Доки:
  - `docs/decisions.md`, `docs/open-questions.md`, `docs/design-documentation.md`, `docs/followups.md`;
  - `docs/code_rules/navigation.md`, `docs/code_rules/di.md`;
  - `CLAUDE.md`, `.workflow/tasks/AG-0011/docs/SPEC.md`.

## Проверка
- **`fvm dart run melos run analyze`** — чисто: analyzer, dcl, bloc_lint, l10n, `check_ui_kit`.
- **`fvm dart run melos run test`** — красный, причины не в задаче:
  - **Golden в `ui_kit` и в `auth` (все экраны, кроме S0) расходятся на 0,00–0,02%, 15–200 пикселей.** На чистом `staging` расхождение то же самое (проверено через `git stash`). Это шум рендера на этой машине. Сопутствующая ошибка `Bad state: Scope "AuthTestDiModule" is not launched` — последствие упавшего golden-теста при разборе дерева.
  - **`situation_bloc_test` «0 символов» один раз упал по таймауту 30 с.** Полный прогон шёл около 15 минут под нагрузкой. Отдельно все 95 тестов `situation` зелёные.
- **По пакетам отдельно:**

  | Пакет | Результат |
  |---|---|
  | `intake` | 267 ✅ |
  | `situation` | 95 ✅ |
  | `case_data` | ✅ |
  | `navigation` | 62 ✅ |
  | приложение (`test/`) | 49 ✅ |
  | `alimony_core` | 22 ✅ |
  | `auth` | всё, кроме golden-шума выше ✅ |

  Golden S0 обновлены осознанно: новая кнопка.
- **Сценарии на настоящем графе** (`navigation/test/routes`):
  - гость: анкета → S5 «Новое дело», ноль запросов;
  - вход → `POST /cases`, в шапке S5 имя дела;
  - стена → S1.1 → S5 с текстом, хода нет;
  - стена → S1.2 → S1.3 → S5 без S1.4;
  - S1.2 со стены → «Войти» → вход с `back`;
  - S5 без дела с сессией → «Разобрать» → `POST /cases` → ход по `case-9`;
  - нет сети при создании → тост, текст на месте;
  - первое согласие → анкета; новая версия S0 → S2; S0 «У меня уже есть аккаунт» → `[S2, S1.1]`.
- **На устройстве не прогонялось.** Для тестировщика это блокер. Нужно против Mockoon, `FLAVOR=dev`:
  - гость с HTTP-инспектором: анкета и S5 без единого запроса `cases`/`turns`;
  - стена → регистрация → код → S5 с текстом и чипсами;
  - вход не со стены с гостевым черновиком → фоновый `POST /cases`;
  - S0 и S2 «У меня уже есть аккаунт»;
  - рестарт из дебаг-меню: корневой сервис отправки пересоздаётся без утечек.
- **Харнесс** не нужен: промпт, валидатор и контракт хода не менялись.

## Ревьюверу смотреть особо
- [intake_sync_service_impl.dart](../../../modules/intake/lib/data/service/intake_sync_service_impl.dart): порядок гейта сессии относительно `isCreateRetry` и `markCreateSent`; маппинг `ensureCreated` для всех исходов.
- [situation_bloc.dart](../../../modules/situation/lib/presentation/bloc/situation_bloc.dart): `_onCaseCreated` (порядок `emit` → `rebind`), подписка на `created` только в режиме pending, отмена подписки в `close()`.
- [auth_exits.dart](../../../modules/navigation/lib/router_impls/auth_exits.dart): `backToLogin` при `back` без входа в стеке делает `popUntil(S5)`, а затем `push(Login)`. Визуально регистрация уезжает вниз и появляется вход.
- **S4.5 и удалённое дело.** S4.5 больше не ждёт сеть. Если фоновая отправка получит `404 case_not_found`, когда человек уже на S5, диалог «Дело удалено» покажет корень анкеты под S5. На S5 ничего не случится, пока он оттуда не вернётся.
- **Удалён тест «два быстрых тапа кладут один вход».** Гвард на анкете, через который он шёл, снят. Через `/turn` два `push` в одном кадре проходят мимо проверки стека в `AuthGuard`: этот недостаток гварда был и до задачи. Защиту покрывает unit-тест `auth_guard_test` («вход уже в стеке — второй не кладём»).

## Известные ограничения / TODO
- **Q32.** Место и вид «У меня уже есть аккаунт» на S0 и S2 рабочие. На S0 при 360×640 подпись про политику уходит под скролл шита.
- **Цель возврата не переживает перезапуск.** Если приложение убили посреди входа, после старта человек попадёт на S2. Так решено в анализе.
- **Дело, перенесённое после входа, на заглушке S2 не видно** — появится с фичей `cases`.
- **ПДн гостя живут на устройстве без срока.** Риск принят владельцем.
- **Golden-шум на этой машине.** Нужно отдельное решение: пересоздать снимки на эталонной машине или ввести допуск в компараторе.
- **`404 case_not_found` на S5** — `followups.md` §10, модуль «Дело».
- **`createCase` и `patchCaseFacts` по-прежнему `proposed`**, ждут подтверждения бэкендом.

## Исправления по ревью/тестам (итерация 1)

Коммит 31a47a7. Замечания из `04-review.md`: исправлены оба важных, три незначительных оставлены по решению владельца.

- **[x] Вошедший видел «У меня уже есть аккаунт» на S2.** Путь: стена → вход (`back`) → S5 → «назад» до S2.
  - **Как исправлено.** [cases_stub_screen.dart](../../../modules/navigation/lib/stubs/cases_stub_screen.dart) перепроверяет сессию, когда снова оказывается наверху. Заглушка слушает `ModalRoute.secondaryAnimation` своего маршрута: переход в `dismissed` значит, что экран сверху сняли. Враппер и роутер не менялись.
  - **Почему не подписка на роутер.** Этот вариант обсуждался первым, но auto_route 11 при снятии страницы «назад» (`onPopPage`) слушателей роутера не уведомляет. Проверено отладкой: слушатель не вызывался ни разу.
  - **Почему не `AutoRouteAware`.** Ему нужен `AutoRouteObserver` в конфиге роутера приложения и тестов. Для временной заглушки это лишние правки.
  - **Тест.** [situation_flow_test.dart](../../../modules/navigation/test/routes/situation_flow_test.dart), «вошёл со стены, «назад» до S2 — кнопки входа нет». До исправления он падал.
  - Строка «Заглушка S2 проверяет сессию только при создании» в «Ключевых решениях» выше устарела: теперь проверка идёт ещё и при каждом возврате заглушки наверх.
- **[x] Слушатель входа и D51 обещали повтор переноса, которого нет.** Решение владельца: вариант (а), правим формулировки, а не код.
  - Исправлено в D51 ([decisions.md](../../../docs/decisions.md)) и в комментарии [intake_session_opened_listener.dart](../../../modules/intake/lib/data/service/intake_session_opened_listener.dart).
  - Суть новой формулировки: попытка переноса одна и сама не повторяется. Дело создаст следующая отправка — вход в анкету или выход из неё, шаг анкеты, «Разобрать» на S5. До того черновик цел на устройстве. Повтор при старте приложения с сессией не делаем.
  - В «Ключевых решениях» выше фраза «если не ушёл, повторят шаг анкеты или «Разобрать»» читается в этом смысле.
- **[ ] Незначительные — не исправлялись по решению владельца:**
  - `noDraft` не отличает «черновика нет» от сбоя чтения хранилища;
  - устаревшие комментарии `IntakeSyncService.dispose` и `SyncDeferReason.storage`;
  - нет теста на S1.3 со стены → «Вернуться ко входу».

  В `04-review.md` эти пункты не отмечены.

**Проверка:**
- `fvm dart analyze --fatal-infos` в `intake` и `navigation` — чисто;
- dcl по `navigation` — чисто;
- `fvm flutter test` в `navigation` — 63 ✅.

Полный `melos run test` повторно не гонялся: правки затронули только заглушку S2, её тест, комментарий и доку. На устройстве не прогонялось, это по-прежнему блокер для тестировщика. Сценарии — в `04-review.md` → «Тестировщику», для этих правок важны п. «После возврата на S5» и «Вход без сети».
