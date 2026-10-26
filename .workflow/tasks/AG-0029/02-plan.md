# План реализации — AG-0029

## Подход
Новая фича `modules/cases` заменяет заглушки S2 (`CasesStubScreen`) и S3 (`CaseHubStubScreenWrapper`) в `modules/navigation`.

- **«Сейчас» выбирает клиент.** Источники: `CaseSummary.next_action` от сервера, локальный черновик анкеты, отметки «последнее открытое» на устройстве. Логика — `NowPicker` на чистом Dart в `modules/cases/domain`, а не в `alimony_core`: выбор клиентский (локальный черновик, отметки устройства), а ядро переезжает на бэкенд.
- **Фича от фичи не зависит (D46).** О черновике анкеты `cases` узнаёт через интерфейс `LocalIntakeDraftService` в `case_data`; реализует его `intake`, как уже сделано с `PendingCaseService`.
- **Отметки «открыто»** ставит `AutoRouterObserver` в `navigation` по переходам на S3, S8 и S9 с `caseId`: `plan` и `documents` не трогаем, контейнер — только в DI-модуле навигации.
- **Сброс после 24 ч в фоне** — `WidgetsBindingObserver` в `navigation/services`. Время ухода в фон — в памяти: выгрузка системой и так даёт холодный старт.
- **Контракт — на месте по D44, без `contract_version`.** `contract/` ещё нет, так же сделаны D64–D67. Запись D68, отдельный коммит `contract:`. Расхождение с анализом («новая `contract_version`») снято обсуждением.
- **«Новое дело» при существующем черновике** — в этой задаче. Черновик анкеты один на устройство и после отправки не стирается (только при 404 дела и при выходе). Иначе «Новое дело» открыло бы анкету первого дела.

Решения обсуждения:

| Вопрос | Решение |
|---|---|
| «Новое дело» | черновика нет — новая анкета; анкета не закончена — продолжить её; закончена — отправить неотправленное (`hasPendingChanges`), затем стереть черновик и начать чистый; отправка не удалась — тост «Нет сети», черновик на месте |
| «Анкета не закончена» | черновик есть и в `completedSteps` не все `IntakeStep.values`. Анкета пройдена, S5 не начат — повода «Сейчас» нет, на карточке только пилюля «Черновик» |
| «Заполнить» на S3 | только у дела, чей `case_id` совпадает с локальным черновиком; анкета открывается на `resumeStep`. Переход на шаг по секции факта и дело с другого устройства — followups |
| Контракт | по D44, на месте, D68 |

Отвергнуто:
- `NowPicker` в `alimony_core` — выбор не серверный, ядру незачем знать устройство;
- отметки «открыто» из `plan` и `documents` через юзкейсы — три модуля правок вместо одного наблюдателя;
- `getPlan` в `CaseRepository` — у эндпоинта тег `plan`, отдельный `PlanRepository` чище и пригодится S8.

## Шаги
1. **Контракт и решение** — отдельный коммит `[AG-0029] contract: listCases, getPlan, NextAction`.
   - `docs/api/openapi.yaml`: правка уже в рабочем дереве (`listCases`, `getPlan` → `proposed`, `CaseSummary.next_action`, `NextAction`).
   - `docs/decisions.md` — D68: вариант 2 старта; выбор «Сейчас» на клиенте (уровень → последнее открытое → `updated_at`); отметки только на устройстве; «Новое дело» и черновик; «Заполнить» только для локального черновика; S3.D нет (→ S8); два счётчика документов; возврат через 24 ч; контракт на месте по D44.
   - Q60–Q62 в `open-questions.md` уже есть — сверить ссылки на D68.
2. **`case_data` — список и план.**
   - `data/dto/case_summary_response.dart`, `next_action_response.dart`, `case_list_response.dart` (`json_serializable`; незнакомый `kind` → `unknown`).
   - `domain/entities/case_summary.dart`: `id`, `title`, `status`, `planStatus`, `activeTurnId`, `nextAction`, `createdAt`, `updatedAt`. `next_action.dart`: `kind`, `turnId`, `submissionId`, `templateId`, `inPlan`, `dueAt`, `documents`. `next_action_kind.dart`: enum в порядке срочности + `unknown` + геттер `rank`. Переиспользовать `CaseStatus` и `PlanStatus`.
   - `data/mapper/case_summary_mapper.dart`.
   - `CaseRepository.listCases()` → `List<CaseSummary>`, `CasesRemoteDataSource`, `CaseUrls.cases` (GET).
   - Новый `PlanRepository` + `PlanRemoteDataSource` + `data/plan_urls.dart`: `getPlan({caseId})` → `Plan` из `alimony_core` (`fromJson` модели). `404 plan_not_found` → новый `PlanNotFoundFailure`, `404 case_not_found` → существующий `CaseNotFoundFailure`, по `code`, как в `CaseRepositoryImpl`.
   - Регистрация в `CaseDiModule`, экспорт в `case_data.dart`, комментарий в `CaseUrls` о `proposed`.
   - Тесты: мапперы (все `kind`, `unknown`, `null`), репозитории (200, оба 404, сеть).
3. **`case_data` — данные устройства.**
   - `domain/services/case_visit_service.dart`: `markOpened(String caseId)`, `Future<Map<String, DateTime>> lastOpened()`. Реализация в `data/service/` — `LocalStorage` (только id и время, ПДн нет), сбой чтения → пусто, сбой записи — лог, не исключение.
   - `domain/services/local_intake_draft_service.dart`: `Future<LocalIntakeDraft?> status()` (`finished`, `caseId`), `Future<StartNewCaseResult> startNew()` — sealed: `StartNewFresh` | `StartNewContinue` | `StartNewFailed(noConnection | server | storage)`.
   - Добавить `CaseVisitService` в `List<LocalDataReset>` (`lib/di/core_di_module.dart`): после выхода отметки чужие.
   - Unit-тесты сервиса отметок.
4. **`intake` — реализация `LocalIntakeDraftService`.**
   - `IntakeSyncServiceImpl implements LocalIntakeDraftService`; третья регистрация того же экземпляра в `IntakeSharedDiModule`.
   - `status()`: `readForSync()` → `finished = completedSteps ⊇ IntakeStep.values`, `caseId` из `IntakeSyncState`.
   - `startNew()`: нет черновика → `Fresh`; не закончен → `Continue`; закончен и `hasPendingChanges` или нет `caseId` → существующая отправка, сбой → `Failed`; затем `draftRepository.clear()` → `Fresh`. Под той же очередью записей, что и отправка (D45).
   - Unit-тесты на все ветки, в том числе гонка с идущей отправкой.
5. **`ui_kit` — компоненты по `02 Дела` и `AG-0029 Экраны` (`start-2a…2d`).**
   - `NowCard`: тон `urgent` (стекло + `border-error`, иконка `error`) и `regular` (`tint-primary`); капс «СЕЙЧАС» снаружи через `SectionCaps`; заголовок, подпись, кнопка; необязательная строка «Ещё N дел требуют действия» с `onMore`.
   - `CaseCard`: `full` и `compact`; заголовок, `StatusPill`, необязательные подпись и прогресс (до AG-0030 пустые).
   - `CaseCardSkeleton` на `SkeletonShimmerLine`.
   - `FactSection`: заголовок секции, раскрытие, строки «ключ — значение» (переиспользовать `KeyValueList`), необязательное действие «Заполнить».
   - Переиспользовать готовые: `ScreenHeader`, `SummaryCard`, `MetricStrip`, `StepCard`, `EmptyState`, `SheetFrame`, `StickyActionBar`, `AppButton` (`secondary md50`), `InfoBanner`, `Toast`.
   - Галерея, golden-снимки (светлая тема, D48), widget-тесты состояний.
6. **`modules/cases` — домен.** Новый модуль в workspace (`pubspec`, melos), зависит от `case_data`, `reference`, `alimony_core`, `common_base`, `ui_kit`.
   - `domain/now_picker.dart`: на входе `List<CaseSummary>`, `LocalIntakeDraft?`, отметки; на выходе `NowSelection { NowItem? top; List<NowItem> all }`. Правила: `next_action == null` или `unknown` → повода нет; черновик не закончен → уровень `missing_data` («Продолжить»); склейка черновика с делом по `caseId`, без совпадения — локальная карточка-черновик; при равенстве уровней — последнее открытое, без отметки — свежий `updatedAt`; отметки на отсутствующие дела игнорируются. Для `response_overdue` дату и подачу отдаёт сервер (Д-81).
   - `domain/case_pill.dart`: пилюля по `status`, `planStatus`, `activeTurnId`, `nextAction` — минимум до AG-0030, «Черновик» обязательно.
   - `domain/usecases/load_cases_use_case.dart`: гость (`TokensService` / `hasSession`) — без запроса, только черновик; иначе `listCases` + `status()` + `lastOpened()` параллельно.
   - `domain/usecases/load_case_hub_use_case.dart`: `getCase`, `getPlan`, каталог (`CatalogRepository.get(ensureIds)`) параллельно; «Повторить» добирает недостающее (как `LoadPlanUseCase`); `plan_not_found` → черновик или stop (по `planStatus` и последнему ходу из `next_action.kind == stop` / `turnId`). Дело с ПДн — только в памяти.
   - `domain/case_hub_builder.dart`: сводка из `facts`; план — `summary`, число шагов и документов, ближайший срок через `DeadlineResolver` и `WorkingDayCalendar`, `version`, `createdAt`, `turnId`; счётчики «готовы» / «нужны данные» по `Plan.missingFields`, документы «шаблон готовится» не считаются; секции фактов (только чтение).
   - `domain/usecases/start_new_case_use_case.dart` поверх `LocalIntakeDraftService.startNew()`.
   - Unit-тесты: `NowPicker` (6 уровней, равенство, удалённое дело, `unknown`, гость, склейка и дубль), `CasePill`, `CaseHubBuilder`, юзкейсы.
7. **`modules/cases` — представление.**
   - `CasesBloc` (события: загрузка, тихий перезапрос, pull-to-refresh, «Новое дело»; команды навигации — как `plan_command`). Экран S2: шапка «Мои дела», «СЕЙЧАС» + `NowCard`, «ДЕЛА · N», полная карточка при одном деле и компактные при 2+, «Новое дело» в `StickyActionBar` (`secondary md50` при «Сейчас»). Состояния: список, пусто («Что понадобится»), загрузка (скелеты карточек, без скелета «Сейчас», Д-83), «Нет связи» · «Повторить», гость с «У меня уже есть аккаунт». Тихий перезапрос при возврате — подпиской на `secondaryAnimation`, как в заглушке.
   - Шит «Ещё N дел»: `SheetFrame`, дела по приоритету, короткая подпись и кнопка (Д-82), нажатие на карточку → S3.
   - `CaseHubBloc` и экран S3: план есть, черновик без плана, план устарел, stop (главное действие «Что делать дальше» → S8 stop); «Дело не найдено» · «К списку дел»; ошибка сети с «Повторить». Главное действие «Ситуация изменилась» / «Описать ситуацию» / «Обновить план» → S5. «Открыть план · версия N · дата» и «Все документы» → S8 по `plan.turnId`.
   - `router/cases_router.dart`, `router/case_hub_router.dart`: открыть S3, S8, S9 (жалоба: `templateId`, `inPlan` → `turnId` или вход из каталога), S5, анкету, вход.
   - `di/cases_di_module.dart`, `di/case_hub_di_module.dart`; контейнер — только в `_screen.dart`.
   - ARB в `packages/common_base`: тексты из макетов; без макета — черновики с комментарием ⏳ Q61 (Д-77…Д-80, Д-82, Д-90).
   - Тесты: `blocTest` на все переходы, widget-тест на каждое состояние S2, шита и S3.
8. **`navigation`.**
   - `CasesScreenWrapper` (`/cases`) и `CaseHubScreenWrapper` (`/case`, `authGuard`) + `CasesRouterImpl`, `CaseHubRouterImpl`. Переходы из «Сейчас» и S3 — `push` поверх S2 или S3.
   - Удалить `stubs/cases_stub_screen.dart`, `CasesStubScreenWrapper`, `CaseHubStubScreenWrapper` и строки `stubCases*` и `stubCaseHub*` (если `result_stub_screen.dart` больше не нужен — тоже).
   - Перевести на новые роуты `StartRouterImpl.goToHome`, `PlanRouterImpl.openCase`, выходы S6 (`TurnRouterImpl`) и всех, кто ссылается на `CasesStubRoute` и `CaseHubStubRoute` (grep).
   - `services/case_visit_observer.dart` (`AutoRouterObserver`): `didPush` / `didReplace` на `CaseHubRoute`, `PlanRoute`, `DocumentRoute` → `CaseVisitService.markOpened(caseId)`. Подключить в `NavigationDiModule` через `config(navigatorObservers: …)`.
   - Гостевое дело после входа — последнее открытое: подписка на `PendingCaseService.created` → `markOpened` (в `NavigationDiModule` или composition root).
   - `services/background_reset_observer.dart`: `paused` → запомнить время (`AppClock`); `resumed` и прошло ≥ 24 ч → `router.replaceAll([StartRoute()])`. Регистрация в `app_bootstrap.dart`.
   - `build_runner` для `app_router.gr.dart`. Тесты наблюдателей (граница 24 ч, неизвестные роуты, роуты без `caseId`).
9. **Mockoon** (`mockoon/alimentgo_mock.json`): `GET api/v1/cases` — варианты 0 дел, 1 дело, 3 дела с разными `next_action` (все шесть `kind`, `null`, незнакомый `kind`), `5xx`; `GET api/v1/cases/:case_id/plan` — 200 (актуальный и `stale`), `404 plan_not_found`, `404 case_not_found`. Переключение вариантов — тем же способом, что у существующих моков.
10. **Документация.**
    - `docs/design-documentation.md`: S2, «Сейчас», шит, S3, возврат через 24 ч — ✅ AG-0029 со ссылкой на пакет.
    - `CLAUDE.md`: строка AG-0029 в перечне сделанного, `modules/cases` в структуре; `case_data` — `listCases`, `PlanRepository`, `CaseVisitService`, `LocalIntakeDraftService`.
    - `docs/followups.md`: тост «статус подачи изменился» при возврате < 24 ч (Д-89); S3.D; история S10 и журнал событий; «Что изменилось»; правка фактов с S3 (Д-92); «Заполнить» на шаг секции и для дела с другого устройства; черновики форм S9 и S4.5b (Q9); пуши и ссылки из письма; кэш дел для офлайна (§18).

## Затрагиваемые модули и файлы
- `docs/api/openapi.yaml`, `docs/decisions.md` (D68), `docs/open-questions.md`, `docs/design-documentation.md`, `docs/followups.md`, `CLAUDE.md`
- `modules/case_data`: DTO, мапперы, `CaseRepository` + impl, новый `PlanRepository` + impl, `PlanNotFoundFailure`, `CaseVisitService` + impl, `LocalIntakeDraftService`, `CaseDiModule`, `case_data.dart`
- `modules/intake`: `IntakeSyncServiceImpl`, `IntakeSharedDiModule`
- `modules/ui_kit`: `NowCard`, `CaseCard`, `CaseCardSkeleton`, `FactSection`, галерея, goldens
- `modules/cases` — новый модуль (domain, presentation, router, di, test)
- `modules/navigation`: `app_router.dart`, врапперы S2 и S3, `router_impls` (start, plan, turn, новые cases и case_hub), `services/case_visit_observer.dart`, `services/background_reset_observer.dart`, `navigation_di_module.dart`; удаление заглушек
- `packages/common_base`: ARB
- `lib/app_bootstrap.dart`, `lib/di/core_di_module.dart`, корневой `pubspec.yaml` (workspace)
- `mockoon/alimentgo_mock.json`

## Вне scope
- Варианты старта 1 и 3; вход по пушу и ссылке из письма.
- S3.D: «Дозаполнить» и «Все документы» ведут на S8 (Д-87).
- История S10, «Вся история», «Что изменилось» (Д-91); правка фактов с S3 (Д-92).
- Полные состояния карточки дела, подпись и прогресс — AG-0030; удаление, архив, переименование — AG-0031.
- Счётчик «в работе» (Q23); кэш дел для офлайна; S11.
- Тост «статус подачи изменился» при возврате < 24 ч (Д-89).
- «Заполнить» на шаг секции и для дела без локального черновика; черновики форм S9 и S4.5b.

## Риски и запасные варианты
- **Q58 / К-1:** клиент оставляет главный экран «Блоки» — S2 и «Сейчас» переезжают внутрь «Моё дело». Экраны и `NowPicker` самостоятельны, меняется граф навигации.
- **К-2:** другой порядок срочности — правка порядка в `NextActionKind` и тестов `NowPicker`, без экранов.
- **Q62:** бэкенд перекроит `NextAction` — меняются DTO и маппер, домен остаётся.
- **Склейка черновика с серверным делом:** дубль карточки при ошибке сопоставления `caseId` — закрыто тестами `NowPicker`; если `caseId` в черновике ещё нет (дело не создано), карточка локальная.
- **`startNew` и идущая отправка:** гонка за черновик — `startNew` идёт через ту же очередь записей; тест на гонку.
- **Тихий перезапрос при возврате:** если подписки на `secondaryAnimation` не хватит для шитов и диалогов — `AutoRouteAware.didPopNext` с `AutoRouteObserver`.
- **Наблюдатель 24 ч:** на iOS `paused` может не прийти перед выгрузкой — это холодный старт, сброс и так происходит.
- **Тексты без макета** (Д-77…Д-82, Д-89, Д-90) — черновики ⏳ Q61; правка после ответа дизайнера — только ARB.

## Критерии готовности
- Чек-лист SPEC §8 для варианта 2: старт для 0, 1, 2+ дел; приоритет «Сейчас» по §3, без карточки при простом ожидании и идущем разборе; шит «Ещё N дел» по приоритету; черновик виден на карточке и в «Сейчас»; возврат < 24 ч сохраняет экран.
- «Новое дело»: без черновика — новая анкета; незаконченный — продолжение; законченный — чистая анкета, первое дело не тронуто; без сети — тост, черновик на месте.
- S3 в четырёх состояниях, «Дело не найдено», ошибка с «Повторить»; счётчики без «шаблон готовится»; «Заполнить» только у дела из локального черновика.
- Отметки «открыто» ставятся на S3, S8 и S9 и у гостевого дела после входа; стираются при выходе из сессии.
- В коде нет ссылок на `CasesStubRoute` и `CaseHubStubRoute`.
- Тесты: unit — `NowPicker`, `CasePill`, `CaseHubBuilder`, юзкейсы, мапперы, репозитории, `CaseVisitService`, `startNew`, наблюдатели; `blocTest` — `CasesBloc`, `CaseHubBloc`; widget — каждое состояние S2, шита и S3; golden — новые компоненты кита.
- `fvm dart run melos run analyze` и `fvm dart run melos run test` зелёные (известные падения goldens `auth` и `ui_kit` из-за дрейфа рендеринга не трогаем).
- На устройстве против Mockoon: 0, 1 и 3 дела; гость с черновиком; «Нет связи»; каждый переход из «Сейчас» (S9 жалобы в плане и из каталога, S8, S8 stop, S5, анкета); S3 в четырёх состояниях; сброс через 24 ч (часы подменены в debug).
- Обновлены D68, `design-documentation.md`, `CLAUDE.md`, `followups.md`; правка контракта — отдельным коммитом `contract:`.
