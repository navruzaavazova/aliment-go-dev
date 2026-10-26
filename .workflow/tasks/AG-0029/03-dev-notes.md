# Заметки разработки — AG-0029

Ветка `feature/AG-0029`, 11 коммитов от `staging` (контракт — отдельным `contract:`).

## Что сделано
- **Шаг 1 — контракт и решение** (`12a89a3`). `listCases`, `getPlan` → `proposed`, `CaseSummary.next_action`, схема `NextAction` — правка из рабочего дерева. D68 в `docs/decisions.md`, ссылки на D68 в Q60–Q62, диапазоны D/Q в `CLAUDE.md`. Без `contract_version` — по D44, как D64–D67.
- **Шаг 2 — `case_data`: список и план** (`1bd8fdf`, `edd98fe`):
  - `CaseRepository.listCases()` → `CaseSummary` + `NextAction`; `NextActionKind` в порядке срочности, `rank`, незнакомое → `unknown`;
  - `PlanRepository.getPlan()` → `Plan` из ядра; `404 plan_not_found` → новый `PlanNotFoundFailure`, `404 case_not_found` и `404` без кода → `CaseNotFoundFailure`;
  - в `Case` добавлены `activeTurnId` и `nextAction` — по схеме `Case` наследует `CaseSummary`, а S3 без плана иначе не узнает о `stop`.
- **Шаг 3 — данные устройства** (`1bd8fdf`, `8643927`):
  - `CaseVisitService` — отметки «открыто» в `LocalStorage` (id + время, ПДн нет), битое читается пустым и стирается, сбой записи — лог;
  - стирание при выходе — `CaseLocalReset` в `List<LocalDataReset>` (`lib/di/core_di_module.dart`);
  - интерфейс `LocalIntakeDraftService` (`status()`, `startNew()` → `StartNewFresh | StartNewContinue | StartNewFailed`).
- **Шаг 4 — `intake`** (`8643927`): `IntakeSyncServiceImpl` реализует `LocalIntakeDraftService` — тот же экземпляр, третья регистрация в `IntakeSharedDiModule`. `startNew()` сначала дожидается идущей отправки, законченную анкету досылает и стирает.
- **Шаг 5 — кит** (`5839d4f`, `c051654`): `NowCard`, `CaseCard`, `CaseCardSkeleton`, `CaseSummaryCard`, `CallToPlan`, `FactList` / `FactRow` / `FactExpanded`, `RootHeader`; `SummaryCard` расширен под S3. Секция галереи «Дела», golden-снимки `cases.png` и `cases_360.png`, widget-тесты.
- **Шаг 6 — домен `modules/cases`** (`b244095`, `e156b79`):
  - `NowPicker` — выбор «Сейчас»;
  - `CasePill` — пилюли карточек;
  - `CasesBuilder` — склейка списка с черновиком анкеты;
  - `CaseHubBuilder`, `FactSections` — S3;
  - юзкейсы `LoadCasesUseCase`, `StartNewCaseUseCase`, `LoadCaseHubUseCase`, `ResolveComplaintUseCase`.
- **Шаг 7 — представление** (`e156b79`):
  - `CasesBloc` и экран S2: «Сейчас», шит «Ещё N дел», карточки, загрузка, пусто, «Нет связи», гость, pull-to-refresh;
  - `CaseHubBloc` и экран S3: план / черновик / устарел / stop, «Дело не найдено», ошибка с «Повторить»;
  - роутеры, DI, 131 ключ ARB.
- **Шаг 8 — навигация** (`9aa8e95`):
  - `CasesScreenWrapper` (`/cases`) и `CaseHubScreenWrapper` (`/case`, `authGuard`), заглушки и строки `stub*` удалены, все ссылки переведены на `CasesRoute` / `CaseHubRoute`;
  - `CaseVisitObserver` в конфиге роутера; `BackgroundResetObserver` (24 ч); `CreatedCaseVisitMarker` (дело из анкеты → последнее открытое). Наблюдатели подключаются в `lib/app_bootstrap.dart`.
- **Шаг 9 — Mockoon** (`ce56998`):
  - `GET api/v1/cases`: по умолчанию 10 дел — все виды повода; флажком — 3 дела, 1 дело, 0 дел, 500, 401;
  - `GET api/v1/cases/:case_id/plan`: план хода `mock-ready`; `plan-stale` — устарел; `draft` / `stop` / `subs-none` — `plan_not_found`; `gone` — `case_not_found`;
  - дела `draft`, `stop`, `plan-stale` для S3;
  - таблица моков в `docs/install.md`.
- **Шаг 10 — документация** (`3c68a3a`):
  - `design-documentation.md` — S2, S3, правило возврата;
  - `design.md` — паттерны кита;
  - `CLAUDE.md` — перечень сделанного и структура;
  - `followups.md` §22.

## Отклонения от плана
| Пункт плана | Что сделано вместо | Почему |
|---|---|---|
| Ссылки на заглушки: `start`, `plan`, `turn` (шаг 8) | Ещё 7 router impl и ~60 строк в 8 тестах навигации | Так показал grep; согласовано на старте |
| `case_list_response.dart` (шаг 2) | `ListParser(forKey: 'items')` | Из обёртки нужен только `items` |
| `CaseVisitService` прямо в `List<LocalDataReset>` (шаг 3) | Обёртка `CaseLocalReset`, по образцу `IntakeLocalReset` | Реализация сервиса не экспортируется из `case_data` |
| Компоненты `NowCard`, `CaseCard`, `CaseCardSkeleton`, `FactSection` (шаг 5) | Плюс `CaseSummaryCard`, `CallToPlan`, `FactList` / `FactRow` / `FactExpanded`, `RootHeader`; `SummaryCard` расширен | Имена и состав — из `docs/design.md` §5.2 (при расхождении прав `docs/`). Корневая шапка — по `design.md` §3: «вместо `ScreenHeader`» |
| — (не было в плане) | `Case.activeTurnId`, `Case.nextAction` | S3 без плана иначе не узнает о `stop`; поля уже есть в схеме `Case` |
| «Открыть жалобу» → S9 по `templateId` и `inPlan` (шаги 6–7) | `ResolveComplaintUseCase`: при `in_plan` берёт шаг из `getPlan`, без плана или шага — S9 «из каталога» | S9 «в плане» нужны номер шага, название, срок и день плана — в `NextAction` их нет |
| Тихий перезапрос при возврате — подписка на `secondaryAnimation` (шаг 7) | Так и сделано, вынесено в виджет `OnReturn` (S2 и S3) | Нужен на двух экранах |
| Тесты навигации — только переименование роутов (шаг 8) | Общий `DefaultTestServer` и `casesScreensGet` (пустой список, `plan_not_found`); кнопка «Заполнить анкету» → «Завести первое дело»; 3 теста поправлены по смыслу (см. «Ревьюверу») | S2 и S3 теперь настоящие и ходят в сеть |
| `AuthGuard.hasSession` | Удалён | Звала только заглушка S2 |

## Ключевые решения
- **`NowPicker` живёт в `modules/cases`, не в `alimony_core`.** Выбор зависит от устройства: анкета и отметки «открыто».
- **Уровни «Сейчас».** «Нужны данные» и «анкета не закончена» — один уровень (`NowKind.rank` = 3). В одном деле серверный повод и анкета сравниваются, побеждает старший.
- **Повода нет:** идёт разбор (`active_turn_id`), `next_action: null` или незнакомый `kind`.
- **Карточка-черновик без дела** показывается первой, если дела ещё нет, или анкета не закончена, а дела на сервере нет. Законченная анкета, чьё дело есть в списке или исчезло, карточки не даёт — без дублей и призраков.
- **`CasePill`, порядок:** идёт разбор → серверный повод → «Черновик» (`status: draft` или незаконченная анкета) → «План устарел» → без пилюли. «Ждём ответ» — AG-0030.
- **«Новое дело» у гостя с законченной анкетой** → `StartNewContinue`, та же анкета: дело без входа не создать, а стирать единственную анкету нельзя. Подтверждения пользователя нет — решено мной.
- **`startNew()` во время идущей отправки** ждёт её (`_flight`) и только потом стирает черновик — иначе посреди `POST` потерялся бы `case_id`. Тест на эту гонку есть.
- **S3 при идущем разборе** отдельно не обрабатывается: S5 по `409 turn_in_progress` сам уводит на S6 (`SubmitTurnInProgress`).
- **S3, состояние:** `stop` по `next_action` с известным ходом → `draft` (плана нет) → `stale` (`plan.stale` или `plan_status: stale`) → `plan`. При «устарел» обе кнопки ведут на S5, поэтому вторая «Ситуация изменилась» из макета не выведена.
- **Счётчики документов на S3** — только документы из каталога. «Шаблон готовится» не считается, `missing_fields` → «нужны данные», остальные «готовы». Цветом выделено одно число — правило `MetricStrip`.
- **Раскрытие фактов** хранится в состоянии блока (`expanded`), а не в виджете.
- **`CaseVisitObserver`** берёт `caseId` из `route.data?.args` (`CaseHubRouteArgs`, `PlanRouteArgs`, `DocumentRouteArgs`). Новый экземпляр на каждый навигатор: один наблюдатель к двум навигаторам не цепляется.
- **`BackgroundResetObserver`.** Время ухода — от первого `paused`, держится в памяти; при ≥ 24 ч — `replaceAll([StartRoute])`. Снимается при сбросе DI (`dispose` → `detach`).
- **`CreatedCaseVisitMarker`** отмечает открытым каждое дело из анкеты, не только гостевое. При равном уровне свежесозданное дело встаёт первым — в духе SPEC §1.
- **Кнопки профиля в `RootHeader` нет** до S11 (согласовано).

## Затронутые файлы
- Документы: `docs/api/openapi.yaml`, `docs/decisions.md` (D68), `docs/open-questions.md`, `docs/design-documentation.md`, `docs/design.md`, `docs/followups.md` (§22), `docs/install.md`, `CLAUDE.md`.
- `modules/case_data`:
  - DTO: `case_summary_response`, `next_action_response`, `case_response`;
  - мапперы: `case_summary_mapper`, `case_mapper`;
  - данные: `cases_remote_data_source`, `plan_remote_data_source`, `plan_urls`, `case_repository_impl`, `plan_repository_impl`, `service/case_visit_service_impl`, `service/case_local_reset`, `storage/case_storage_key`;
  - домен: `case_summary`, `next_action`, `next_action_kind`, `case`, `plan_not_found_failure`, `plan_repository`, `case_visit_service`, `local_intake_draft_service`;
  - `case_di_module`, `case_data.dart`, тесты.
- `modules/intake`: `data/service/intake_sync_service_impl.dart`, `di/intake_shared_di_module.dart`, тест сервиса.
- `modules/ui_kit`:
  - `cards/`: `now_card`, `case_card`, `case_card_skeleton`, `case_summary_card`, `call_to_plan`, `summary_card`;
  - `lists/`: `fact_list`, `fact_row`;
  - `navigation/root_header`;
  - `gallery/sections/cases_section` и экран галереи, `ui_kit.dart`;
  - `test/patterns/cases_test.dart`, `cases_golden_test.dart`, goldens `cases.png`, `cases_360.png`.
- `modules/cases` — новый модуль: `domain/`, `presentation/cases/`, `presentation/hub/`, `presentation/widgets/`, `router/`, `di/`, `cases.dart`, `test/`.
- `modules/navigation`:
  - `routes/app_router.dart` и `.gr.dart`;
  - `screen_wrappers/cases_screen_wrapper`, `case_hub_screen_wrapper`;
  - `router_impls/cases_router_impl`, `case_hub_router_impl` и все, что ссылались на заглушки;
  - `services/case_visit_observer`, `background_reset_observer`, `created_case_visit_marker`;
  - `di/navigation_di_module`, `guards/auth_guard`, `navigation.dart`, `pubspec.yaml`;
  - удалены `stubs/` и врапперы заглушек;
  - тесты: `support/pump_navigation.dart`, `routes/*`, `di/`, `services/`.
- `packages/common_base`: `app_ru.arb` (+131 ключ `cases*`, −6 `stub*`), сгенерированная локализация.
- `lib/app_bootstrap.dart`, `lib/di/core_di_module.dart`, корневой `pubspec.yaml` (workspace).
- `mockoon/alimentgo_mock.json`.

## Проверка
- **`fvm dart run melos run analyze`** — зелёный по всем этапам: `dart` (`--fatal-infos`), `dcl`, `bloc`, `l10n`, `ui`. Метрики `dcl` дают предупреждения о числе параметров в `CaseHubBuilder` и `CasePill._of`; анализ они не роняют, такие же есть в `plan`.
- **`fvm dart run melos run test`** — зелёные:

  | Пакет | Тесты |
  |---|---|
  | `core_contracts` | 30 |
  | `network` | 75 |
  | `alimony_core` | 97 |
  | `cases` | 98 |
  | `debug_service` | 76 |
  | `case_data` | 147 |
  | `documents` | 108 |
  | `common_base` | 95 |
  | `reference` | 47 |
  | `tokens` | 35 |
  | `situation` | 115 |
  | `plan` | 134 |
  | `navigation` | 94 |
  | `submissions` | 62 |
  | `turn` | 173 |
  | `intake` | 679 |
  | приложение (`fvm flutter test` в корне, отдельно) | 49 |

  Падают только старые golden-снимки: `auth` — 27, `ui_kit` — 17. Это известный дрейф рендеринга, не трогаем. По `ui_kit` набор падений совпал с базой до моих правок (сверка через `git stash`), снимок паттернов S8 с `SummaryCard` проходит.
- **Mockoon:** окружение поднято `npx @mockoon/cli@9.9.0`. Через `curl` проверены `GET cases`, `…/plan` (актуальный, устаревший, `plan_not_found`) и `GET cases/stop`. Ответы разобраны DTO приложения временным тестом, тест удалён.
- **На устройстве: не прогнано** — симулятора и сборки в этой сессии не было. Не проверены: 0, 1 и 3 дела; гость с черновиком; «Нет связи»; каждый переход из «Сейчас» (S9 жалобы в плане и из каталога, S8, S8 stop, S5, анкета); S3 в четырёх состояниях; pull-to-refresh; тихий перезапрос при возврате; сброс через 24 ч. **Для тестировщика это блокер.** Часы для 24 ч в debug не подменяются: `BackgroundResetObserver` берёт `SystemAppClock`, проверять — переводом времени устройства.
- **Харнесс:** не нужен — промпт, валидатор и контракт хода не тронуты.

## Ревьюверу смотреть особо
- **`IntakeSyncServiceImpl.startNew()`.** Ожидание `_flight`, затем `sync()`, затем `clear()`. Между отправкой и стиранием нового полёта быть не должно: анкета в этот момент закрыта, на этом допущении всё держится.
- **`NowPicker` и `CasesBuilder`:** склейка анкеты с делом по `case_id` и правила карточки-черновика (дубль / призрак).
- **`OnReturn` через `secondaryAnimation`.** Срабатывает и на закрытие шита и тоста поверх S2, тогда перезапрос лишний, но тихий. Если окажется шумно — `AutoRouteAware.didPopNext`.
- **`CaseVisitObserver`** считает «открытием» любой push или replace S3, S8, S9, в том числе `replaceAll` из S6 и S7.
- **Тесты навигации, исправленные по смыслу:**
  - `intake_flow_test` «после S4.5 повторный вход открывает S4.5» — анкета открывается роутом: по D68 «Новое дело» законченную анкету начинает заново;
  - «черновик до AG-0025…» — возврат через «Продолжить» в «Сейчас»;
  - `situation_flow_test` «вошёл со стены…» — проверка, что открыт S2 «Мои дела», без «Завести первое дело»: у гостя был черновик.
- **Mockoon:** S8 по `mock-ready` — первые три запроса после старта окружения отвечают `processing` (так было и раньше).
- **`ResolveComplaintUseCase`** — лишний `getPlan` при каждом «Открыть жалобу» из «Сейчас».

## Известные ограничения / TODO
- Тексты уровней 2, 3, 5, 6, шита, «Нет связи», пилюль `Жалоба`, `Стоп`, `Готово к подаче`, `Идёт разбор` — черновики ⏳ Q61. Порядок уровней — ⏳ Q60. Подтверждение API — ⏳ Q62.
- Карточки дел — минимум до AG-0030: подпись и прогресс пустые, «Ждём ответ» нет.
- Нет прогресса анкеты в «Плана пока нет»: `LocalIntakeDraft` знает только `finished` и `case_id`. Нет «Заполнить» на конкретный шаг и для дела с другого устройства.
- Нет истории, «Что изменилось», правки фактов с S3, S3.D, тоста «статус подачи изменился», кэша дел, пушей — `followups.md` §22.
- Старые черновики без региона (до AG-0028) считаются законченными, хотя `resumeStep` вернёт их на S4.4 — только dev-данные.

## Исправления по ревью/тестам (итерация 1)

Все замечания `04-review.md` закрыты кодом. Ни одно не отложено. Коммиты: `e2ca772` (код), `a1375f8` (`contract:`), `a9d5ce6` (`last_turn` в клиенте и Mockoon), `9bd6691` (docs).

### Важные
- **Идущий разбор на S2 и S3 никуда не вёл.** Исправлено.
  - Дело с идущим ходом (`activeTurnId`, теперь поле `CaseHubData`): главное действие S3 — «Смотреть разбор» → S6 этого хода (`CaseHubOpenTurnCommand`, `CaseHubRouter.openTurn` → `push(TurnRoute)`). Нового хода не запускает.
  - Вместо «Плана пока нет» — `CallToPlan` «Идёт разбор». Подсказки под кнопкой нет.
  - Тексты — черновики ⏳ Q61 (`casesHubOpenTurn`, `casesHubProcessingTitle/Text`).
  - Карточка S2 с «Идёт разбор» по-прежнему ведёт на S3 — переход оттуда. Прямой переход на S6 — с карточками AG-0030, записано в followups §22.
  - followups §11 закрыт (заодно отмечены удалённые заглушки S3/S8); строка в D68.
- **`stop` на S3 прятался за старшим поводом.** По решению владельца (бэкенд пишется после фронта) поле добавлено в контракт сейчас.
  - `Case.last_turn` — последний законченный ход `{turn_id, status}`, схема `LastTurn`, всё `proposed`. Отдельный коммит `contract:`, D68, вопрос бэкенду в Q62.
  - В `case_data`: `LastTurn`, `LastTurnResponse` (статус через `TurnStatus.fromWire`, незнакомое → `unknown`), `Case.lastTurn`.
  - `CaseHubBuilder._stopTurnId` берёт `stop` из `last_turn`; без поля — из `next_action`, как раньше. Если `last_turn` есть и он не `stop`, старый `next_action: stop` не считается.
  - Mockoon: `last_turn` у всех дел. Новое дело `stop-hidden`: в `next_action` просроченная жалоба, `last_turn` — stop `mock-stop`, план — `plan_not_found`. В списке теперь 11 дел. Строки добавлены в таблицу `docs/install.md`.

### Незначительные
- **«Открыть жалобу» без индикатора.** `CasesState.openingCaseId`: пока `ResolveComplaintUseCase` дотягивает план, кнопка `NowCard` этого дела в `isLoading`. Если жалобу открыли из шита, а у дела нет «Сейчас», индикатор не виден: шит уже закрыт.
- **Отметки «открыто».**
  - Чтение-и-запись идут по одной (`_exclusive`), очередь у экземпляра. Статическая очередь, как у черновика анкеты, повисла бы в fake-зонах `testWidgets`. Поэтому `CaseVisitService` в DI теперь `registerLazySingleton`.
  - Новый метод `retainOnly(caseIds)`: `LoadCasesUseCase` зовёт его после `listCases` и выкидывает отметки удалённых дел. Если выкидывать нечего, записи нет. У гостя не зовётся.
- **`startNew()` при непрочитанном черновике.** У `IntakeDraftRepository.readForSync` появился `strict`: хранилище не открылось → `IntakeDraftNotReadFailure` (новый сбой в `intake_failure.dart`). `startNew()` в этом случае возвращает `StartNewFailed(storage)`. Битый или чужой черновик репозиторий, как и раньше, стирает и отдаёт «нет», тогда `StartNewFresh` — верно (тест есть).
- **Карточка шита «Закончите анкету»** у существующего дела → S3. Без дела → анкета. В анкету ведёт кнопка.
- **Гонка `forget()` на S3.** `CaseHubRequested` и `CaseHubRefreshed` — подтипы `CaseHubLoadEvent`, один обработчик с `sequential()`. Тест: второе событие ждёт первое, `forget` — после.
- **`CaseHubState.copyWith` не сбрасывал `error`.** Теперь `error` передаётся через `ValueWrapper`, успешная загрузка ставит `ValueWrapper(null)`. Тест «Повторить после ошибки» есть.

### Вопрос владельцу
- **Гость с законченной анкетой → «Новое дело».** Владелец решил: вход. Новый исход `StartNewLoginRequired` (`noSession` при досылке) → `CasesOpenLoginCommand` → S1.1. После входа анкета уходит слушателем входа, и «Новое дело» работает как у вошедшего. D68 и `design-documentation.md` обновлены.

### Проверка
- **`fvm dart run melos run analyze`** — зелёный: `dart`, `dcl`, `bloc`, `l10n`, `ui`.
- **`fvm dart run melos run test`** — зелёные:

  | Пакет | Тесты |
  |---|---|
  | `core_contracts` | 30 |
  | `network` | 75 |
  | `alimony_core` | 97 |
  | `cases` | 109 |
  | `case_data` | 151 |
  | `common_base` | 95 |
  | `documents` | 108 |
  | `debug_service` | 76 |
  | `reference` | 47 |
  | `tokens` | 35 |
  | `situation` | 115 |
  | `submissions` | 62 |
  | `navigation` | 94 |
  | `plan` | 134 |
  | `turn` | 173 |
  | `intake` | 681 |
  | приложение (`fvm flutter test`) | 49 |

  Падает только известный дрейф golden-снимков: `auth` −27, `ui_kit` −17. Тот же набор, что в первой итерации.
- **Mockoon:** поднят `npx @mockoon/cli@9.9.0`. `GET cases` (11 дел), `GET cases/stop-hidden`, `GET cases/stop-hidden/plan` (404) и дело по умолчанию с `last_turn` разобраны DTO приложения временным тестом, тест удалён.
- **На устройстве: по-прежнему не прогнано** — блокер для тестировщика. Добавились сценарии:
  - S6 → «Ждать» → S3 «Смотреть разбор» → S6;
  - `stop-hidden` на S3 — stop и «Что делать дальше»;
  - гость с законченной анкетой → «Новое дело» → S1.1;
  - «Открыть жалобу» на медленной сети — кнопка в загрузке.

### Ревьюверу смотреть особо
- Контракт снова тронут на месте по D44 (`Case.last_turn`, `required`, nullable). Клиент терпит отсутствие поля — ответ сервера без `last_turn` даст `null`.
- `CaseVisitService` стал одиночкой. `CaseLocalReset` по-прежнему держит свой экземпляр: стирание при выходе с параллельной отметкой теоретически может вернуть одну отметку. На практике выход и открытие дела одновременно не случаются.
