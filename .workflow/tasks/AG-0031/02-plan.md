# План реализации — AG-0031

## Подход

Одна ветка `feature/AG-0031`, три этапа отдельными коммитами, squash при мерже. Порядок такой, чтобы каждый этап проверялся сам по себе:

- **Этап A — инфраструктура:** `X-Contract-Version` и `426`, 401 с возвратом на прежний экран, кэш списка дел, S2 и S3 без сети и при 5xx.
- **Этап B — действия с делом:** шит, переименование, завершение и возврат в работу, отложенное удаление, «Завершённые» на S2, S3 только для чтения.
- **Этап C — только чтение на S8, «Мои подачи», S9** и `409 case_archived` на записях.

Ключевые решения:

- **426 — сквозной механизм в `network`, экран блокировки — новый модуль `modules/app_update`.**
  - Интерцептор ставит заголовок и превращает `426` в `UpgradeRequiredFailure` и сигнал в поток.
  - Блок — оверлей в `MaterialApp.router(builder:)`, поэтому закрывает и S0/S1.
  - Флаг «нужно обновиться» для текущей версии контракта лежит в `LocalStorage`: холодный старт показывает блок сразу, без `getMeta`.
  - Отвергнуто: экран в `lib/` (там только composition root и конфиг) и в `navigation` (там роуты, а блок — не роут).
- **401 — стирание откладывается до входа.**
  - Кэш списка стирается сразу.
  - Сохраняется запись «сессия истекла»: почта и время — в `SecureStorage`; стек роутов — в памяти.
  - Аккаунт сверяем по нормализованной почте (trim + lowercase): `user_id` в API нет.
  - Сверка — в `SessionOpener` **до** `SessionOpenedListener`. Иначе `IntakeSessionOpenedListener` перенесёт анкету предыдущего человека в новый аккаунт.
  - Тот же аккаунт и меньше 24 ч → восстановить стек: экраны создаются заново и сами перечитывают данные. Иначе — стереть `LocalDataReset` и на старт.
  - Процесс убит → стека нет → старт; запись в `SecureStorage` по-прежнему защищает черновики до сверки.
- **Кэш — только последний ответ `listCases`** (JSON в `SecureStorage`), пишет и читает `CaseRepositoryImpl`. Дела целиком не кэшируются (Д-104). S3 без сети берёт шапку из `cachedSummary(id)`, аргументы роута не меняются.
- **Отложенное удаление — `CaseRemovalQueue` в `case_data`**, синглтон на процесс: удаление переживает уход с S2.
  - Очередь держит id в ожидании, список их отфильтровывает.
  - Отправка — когда закрылся тост, приложение ушло в фон или закрылся bloc S2.
  - Результаты отдаются потоком. Анкета без дела идёт через ту же очередь, но удаляется локально.
- **Локальные данные удалённого дела — общий `CaseLocalData.forget(caseId)`** по образцу `LocalDataReset`. Список собирается в корне приложения: черновик анкеты, черновики S5, черновики ответов S7, отметки «открыто», гостевая пометка. Это шире анализа (там без S5 и S7), но в черновиках S5 и S7 ПДн — фиксируем в D70.
- **Действия — в `modules/cases`.** Use cases — в `domain`, шит и диалоги — общие виджеты `presentation/actions/`. Исход разный — S2 убирает карточку, S3 уходит назад, — поэтому события обрабатывают `CasesBloc` и `CaseHubBloc`. У шита переименования свой маленький bloc. В `CaseRepository` — `updateCase` и `deleteCase`.
- **Только чтение на S8, «Мои подачи», S9 — по `Case.status`.** Все три уже загружают дело, новых запросов не нужно. Незнакомый статус — как `active`.
- **`409 case_archived` → `CaseArchivedFailure` в мапперах `case_data`.** Обрабатывают формы S4.5b, поля S9, S5 и S7: тост, форма закрывается, экран перечитывает дело. Фоновая досылка анкеты — молча, как обычный сбой синхронизации.
- **S9 «Вернуть в работу» вместо «Собрать» — вне scope** (⏳ черновик дизайнера, followups). В этой задаче у завершённого дела на S9:
  - «Собрать» работает, если все поля заполнены;
  - не хватает полей, кроме реквизитов взыскателя → поля только для чтения, «Собрать» неактивна;
  - текст подсказки к неактивной кнопке — вопрос дизайнеру (Д-113): строк не сочиняем.
- **Контракт — на месте по D44, без `contract_version`** (`contract/` нет), как D68 и D69. Значение `X-Contract-Version` — константа `0.1`, пока нет `contract/VERSION`.

## Шаги

### Этап A — инфраструктура

1. **Документы и контракт.**
   - Закоммитить правки `docs/api/openapi.yaml` (уже в рабочей копии, `proposed`). Сверить, что у схемы `Case` тоже есть `custom_title` и `archived_at`: она собирается из `CaseSummary` или своя — проверить и дописать.
   - Черновик D70 в `docs/decisions.md`: пересмотр D68 (кэш списка, возврат после 401), 426, удаление, завершение, `CaseLocalData`. В конце задачи — дополнить.
   - `docs/open-questions.md`: Q66 уже есть. Д-113 (подсказка «Собрать» у завершённого дела на S9) — в `questions-designer.md` задачи.
2. **`packages/network` — версия контракта и 426.**
   - `ContractVersionInterceptor(version)`: заголовок `X-Contract-Version` в `onRequest`. В `onError` на `426` — уведомить `UpgradeRequiredSignal` (простой `Stream<void>` + `bool isRaised`, без домена).
   - `NetworkErrorHandlerImpl._mapBadResponse`: `426` → новый `UpgradeRequiredFailure` в `core_contracts`, проверка первой — до разбора тела, как 401.
   - Блоки, которые сейчас молчат на `UnauthorizedFailure` и `RequestCancelledFailure`, молчат и на нём. Чтобы не трогать каждый bloc, добавить в `core_contracts` геттер `AppFailure.isHandledGlobally` и перевести на него существующие проверки — через grep по `is UnauthorizedFailure`.
   - Подключить в `lib/di/core_di_module.dart`: интерцептор первым в списке, второй `Dio` для `FileDownloader` его не получает.
   - Константа версии — `lib/config/contract_config.dart`.
3. **`modules/app_update`** — новый модуль: `presentation` и `di`, без `data`.
   - `UpgradeRequiredStore`: флаг в `LocalStorage` с версией контракта, на которой поймали 426. Версия сменилась (приложение обновили) — флаг снимается.
   - `UpgradeGate`: виджет-обёртка над `child`; слушает сигнал и флаг и рисует `UpgradeRequiredScreen` поверх всего, «назад» перехвачен `PopScope`.
   - `UpgradeRequiredScreen`: `system_update` 40, заголовок, текст, «Обновить в App Store» / «Обновить в Google Play» `primaryGlow` через `AppUrlLauncher`. Ссылки на магазины — конфиг приложения (`lib/config/store_links.dart`), прокидываются в модуль параметром.
   - Подключение — `lib/alimentgo_app.dart`, `builder:` у `MaterialApp.router`. Модуль добавить в workspace и melos.
4. **Сессия: учётка и запись «сессия истекла».**
   - `modules/tokens`: `SessionAccountStorage` в `SecureStorage` — почта текущего аккаунта (ПДн) и запись `ExpiredSession {email, expiredAt}`.
   - `SessionOpener.open(token, {required Email email})` пишет почту. `LoginUseCase` и `VerifyEmailUseCase` передают почту, у регистрации она из черновика.
   - Перед слушателями — `await PreviousSessionPolicy.settle(email)` (интерфейс в `common_base/services`, реализация — в `navigation`):
     - записи нет → ничего;
     - почта совпала и меньше 24 ч → `resume`;
     - иначе → стереть все `LocalDataReset`, затем `fresh`.
   - Итог `settle` сохраняется в политике для роутера входа.
5. **`SessionExpiredHandler` — новое поведение.**
   - Стирает только кэш списка: отдельный `LocalDataReset` `CaseListCacheReset`, передаётся отдельным полем, а не общим списком.
   - Пишет `ExpiredSession`, запоминает в памяти `router.stack` как `List<PageRouteInfo>`, затем `replaceAll([LoginRoute(email:, reason: sessionExpired, exit: AuthExit.resume)])`.
   - Новые аргументы `LoginScreenWrapper` / `LoginScreen`: подставленная почта и флаг тоста `Toast neutral lock` «Сеанс закончился. Войдите ещё раз» при открытии.
   - `AuthExit.resume` в `auth_exits.dart`: `resume` и стек в памяти есть → `replaceAll(стек)`; иначе — `CasesRoute` (старт). Регистрация из входа наследует `exit`.
   - После входа запись `ExpiredSession` удаляется, стек в памяти — тоже.
6. **Кэш списка в `case_data`.**
   - `CaseStorageKey.casesCache` (`SecureStorage`): JSON ответа `listCases` и время записи.
   - `CaseRepositoryImpl.listCases` после успеха пишет кэш (сбой записи — лог, не ошибка).
   - Новые методы `CaseRepository`: `Future<List<CaseSummary>?> cachedCases()` и `Future<CaseSummary?> cachedSummary(String id)`. Без сети, не бросают.
   - `CaseListCacheReset` + стирание кэша в `CaseLocalReset` (выход из сессии и вход другим аккаунтом).
   - DTO `CaseSummaryResponse`: `custom_title`, `archived_at`. Сущности `CaseSummary` и `Case`: `customTitle`, `archivedAt`, геттер `displayTitle => customTitle ?? title`. Неизвестный статус → поведение `active` (`CaseStatus.isArchived` только у `archived`). `build_runner`.
7. **S2 без сети и при 5xx** (`modules/cases`).
   - `LoadCasesUseCase`: `NoConnectionFailure` / `NetworkInfraFailure` / `ServerFailure` 5xx → `cachedCases()`.
     - Кэш есть → `CasesOverview(source: CasesSource.cache(reason: offline | server))`.
     - Кэша нет → ошибка наверх с причиной.
   - `CasesPhase.offline` делится на `offline` и `serverError`. Новый тост-командой «из кэша»: offline → `Toast neutral wifi_off` «Нет связи — показываем последнее сохранённое» · «Повторить»; server → `Toast error` «Не удалось обновить дела» · «Повторить».
   - Без кэша:
     - offline → `EmptyState offline` «Нет соединения» · «Проверьте интернет и повторите.» · «Повторить»;
     - server → «Не удалось загрузить дела» · «Попробуйте ещё раз через минуту.» · «Повторить»;
     - липкой «Новое дело» нет.
   - Тексты `casesOffline*` заменить (Д-104). У `EmptyState` убрать второе действие «Открыть сохранённые» из кита и галереи.
8. **S3 без сети.** `LoadCaseHubUseCase` при `NoConnectionFailure` на `getCase` берёт `cachedSummary(caseId)`. `CaseHubPhase.offline` с шапкой из кэша (название `displayTitle`, должник), без `more_horiz`, под шапкой `EmptyState offline` «Нет связи» · «Дело откроется, когда интернет вернётся.» · «Повторить». Кэша нет — прежняя ошибка.
9. **Тесты этапа A.**
   - `network`: интерцептор (заголовок, 426 → сигнал) и маппинг 426.
   - `app_update`: стор флага (смена версии снимает), gate (блок поверх, «назад» не закрывает), golden экрана.
   - `navigation`: `SessionExpiredHandler` (кэш стёрт, черновики нет, стек запомнен) и `PreviousSessionPolicy`: тот же аккаунт < 24 ч → resume; другой, ≥ 24 ч или нет записи → стирание до слушателей.
   - `auth`: `SessionOpener` — порядок: сохранить пару → settle → слушатели.
   - `case_data`: кэш (запись, чтение, битый JSON → `null`, стирание).
   - `cases`: блок и view для 4 состояний S2 (offline/5xx × кэш есть/нет) и S3 offline, goldens.

### Этап B — действия с делом

10. **`case_data` — API действий.**
    - DTO `CasePatchRequest` (`json_serializable`, `includeIfNull` по полям — merge-patch: `custom_title: null` отправляется явно, неприсланное не уходит).
    - `CaseRepository.updateCase({caseId, CasePatch patch})` → `Case`, `PATCH /api/v1/cases/{id}`, `application/merge-patch+json`.
    - `CaseRepository.deleteCase(caseId)` → `DELETE`, `204` и `404` — успех.
    - Маппинг `409 turn_in_progress` → существующий `TurnInProgressFailure`, `409 case_archived` → новый `CaseArchivedFailure` — общим маппером для `updateCase`, `patchFacts`, подач и `createTurn` в `TurnRepositoryImpl`.
11. **`CaseLocalData` и очередь удаления.**
    - `common_base/services`: `abstract interface class CaseLocalData { Future<void> forget(String caseId); }`.
    - Реализации:
      - `intake` — черновик с этим `case_id` стирается; анкета без дела — отдельный метод `LocalIntakeDraftService.discard()`;
      - `situation` — `SituationDraftRepository.remove(caseId)` уже есть;
      - `turn` — черновик ответов S7 по делу;
      - `case_data` — `CaseVisitService.forget(caseId)`: отметка и пометка «перенесено».
    - Список — `lib/di/core_di_module.dart`, рядом с `LocalDataReset`.
    - `CaseRemovalQueue` (`case_data/domain/services`, реализация в `data/service`, синглтон в `CaseDiModule`):
      - `schedule(CaseRemoval)` — дело или локальная анкета, `undo(id)`, `flush()`, `Set<String> pendingCaseIds`, `bool isDraftPending`, `Stream<CaseRemovalResult>`;
      - `flush` для дела → `deleteCase`, при успехе `CaseLocalData.forget(id)` по всем; для анкеты → `discard()`;
      - ошибка → id снимается из ожидания, в поток уходит `failed(id)`;
      - flush вызывают: S2 по закрытию тоста, `AppLifecycleListener` на `paused` (регистрируется в `app_bootstrap` вместе с `BackgroundResetObserver`), `CasesBloc.close()`.
12. **`modules/cases/domain`.**
    - Use cases: `RenameCaseUseCase` (trim; пусто → `custom_title: null`), `ArchiveCaseUseCase`, `RestoreCaseUseCase`, `ScheduleRemovalUseCase` / `UndoRemovalUseCase`, `LoadRemovalSummaryUseCase` — числа для плашки удаления из `CaseSummary.digest` и `counts`: версия плана, документы, подачи. Если чисел в сводке не хватает — взять с S3 из `CaseHubData`, на S2 — из сводки; недостающие строки не показываем.
    - `CaseActionsResolver`: состояние дела → набор пунктов шита по таблице SPEC §1. Идёт разбор → «Завершить» неактивен с подписью; черновик → без «Завершить»; завершено → «Вернуть в работу» · «Удалить»; анкета без дела → «Удалить анкету», заголовок «Новое дело», подпись «анкета, N из 6 шагов».
    - `CasesBuilder`:
      - делит список на в работе и `archived` (порядок `archivedAt ↓`);
      - фильтрует `pendingCaseIds` и анкету при `isDraftPending`;
      - завершённые не идут в `CaseStateResolver`, `NowPicker`, «Ещё N дел», «ДЕЛА · N» и в выбор полной или компактной карточки;
      - `CasesOverview.archived` + `isOnlyArchived`.
    - `CasesPrefs` (свёрнутость «Завершённых»): `LocalStorage`, ключ в `cases`, маленький слой `data` в модуле — у фичи появляются свои данные.
13. **Кит `modules/ui_kit`** — с галереей и goldens.
    - `ActionMenuSheet` на `SheetFrame`: заголовок `h1`, подпись `caption`, строки `SheetActionRow` 52 — иконка, подпись, тон `error`, неактивная с `caption`-подписью, грань `outlineVariant` перед деструктивным.
    - `ConfirmDialog`: слот `details` (плашка `containerHigh` со строками «иконка + текст» — `ConfirmDetailsList`), `footnote`, стиль главной кнопки (`primaryGlow` по умолчанию, `primary md50`, `destructive`) и «Отмена» `text`. Тон без иконки, если на кадре её нет, — сверить с `delete` / `close` / `draft-delete`.
    - `CaseCard`: `onLongPress` с `HapticFeedback.lightImpact`; `isMuted` → непрозрачность 0.72.
    - `CollapsibleSectionHeader`: `caps` + `expand_more` / `expand_less`, тач-зона 48.
    - Снять пометку «не используется» с `ButtonVariant.destructive` и тонов `Toast`; `docs/design.md` §4 — новые компоненты и варианты.
14. **Шит и диалоги** (`cases/presentation/actions/`).
    - `CaseActionsSheet` — показ `ActionMenuSheet` по `CaseActionsResolver`, итог — выбранный пункт.
    - `RenameCaseSheet` со своим `RenameCaseBloc`:
      - `AppTextField` «Название», текст выделен, `maxLength` 60, подсказка «Видно только вам. План и документы не меняются.»;
      - «Сохранить» `primaryGlow lg54` неактивна без изменений и в загрузке на время запроса;
      - «Вернуть название из плана» — только при `customTitle`;
      - ошибка → шит остаётся, текст на месте, `Toast error` «Не удалось сохранить название» · «Повторить»;
      - `409 case_archived` → тост Д-112 и закрыть.
    - `CaseDialogs`: удаление дела (название, плашка, сноска), удаление анкеты (без сноски), завершение (`primary md50`).
    - Тексты — SPEC §6 и ANSWERS в ARB `packages/common_base/lib/localization/app_ru.arb`, префикс `caseActions*`.
15. **S2 (`CasesBloc`, `cases_view.dart`).**
    - События: `LongPressed(item)`, `ActionChosen`, `RemovalUndone`, `RemovalToastClosed`, `CompletedToggled`. Подписка на поток очереди: `failed` → карточка вернулась (перестроить overview), `Toast error` «Не удалось удалить дело» · «Повторить» — повтор ставит в очередь заново.
    - Удаление: диалог → `schedule` → карточка пропадает (overview строится заново с фильтром) → `Toast neutral` «Дело удалено» · «Отменить», 5 с (`duration`) → закрытие тоста → `flush`.
    - Удалено последнее дело → пустое состояние; остались только завершённые → `EmptyState search` «Дел в работе нет» + раскрытые «Завершённые» (Д-105), «Новое дело» на месте.
    - Завершение → `Toast success` «Дело завершено», тихий перезапрос. `409 turn_in_progress` → тост и перезапрос (текст — тот же «Не удалось завершить дело»). Ошибка → `Toast error` «Не удалось завершить дело» · «Повторить».
    - Раздел «Завершённые · N»: свёрнут по `CasesPrefs`, при `isOnlyArchived` раскрыт всегда. Карточки — пилюля neutral ЗАВЕРШЕНО (`CaseStatePill`), «{должник} · завершено D», `isMuted`, нажатие → S3.
    - Долгое нажатие — на полной и компактной `CaseCard` любого состояния, не на `NowCard` и не в шите «Ещё N дел».
    - Название везде — `displayTitle`: карточка, «Сейчас», шит, S3.
16. **S3 (`CaseHubBloc`, `case_hub_view.dart`).**
    - `IconCircleButton more_horiz surface` в шапке, `aria-label` «Действия с делом», в офлайне скрыт.
    - После удаления → `CaseHubRouter.backToCasesWithRemoval(caseId)` — возврат на S2, удаление планирует S2 (результат `pop` или параметр возврата `on_return.dart`). Анкету с S3 не удаляют.
    - Завершение → `Toast success` и назад на S2. Переименование → шапка обновляется из ответа `updateCase`.
    - Завершённое (`CaseHubBuilder` → `isArchived`):
      - `InfoBanner surface task_alt` «Дело завершено D. Сроки не считаем, напоминаний нет.», пилюля ЗАВЕРШЕНО;
      - строки План · Документы (→ S8) · Мои подачи, «Истории» нет;
      - «Ситуация изменилась» и правка фактов скрыты;
      - липкая «Вернуть в работу» `secondary md50` без диалога: в загрузке на время запроса, потом `Toast success` «Дело снова в работе» и перечитать; ошибка → `Toast error` «Не удалось вернуть дело в работу» · «Повторить», S3 остаётся только для чтения.
17. **Mockoon** (`mockoon/alimentgo_mock.json`).
    - В `listCases` — 2 завершённых дела (`archived_at`, `next_action: null`) и одно с `custom_title`.
    - `PATCH /cases/:id`: 200 с делом; правило на `status` → `archived_at` (или две выбираемые ответы); `409 turn_in_progress` и `409 case_archived` — выбираемые ответы.
    - `DELETE /cases/:id` → 204.
    - Вариант `426 upgrade_required` для `listCases` — включается выбором ответа в Mockoon; вариант `409 case_archived` для `patchCaseFacts`, подач и `createTurn`.
    - `docs/install.md` / `mockoon/` README — как включать варианты.
18. **Тесты этапа B.**
    - `case_data`: DTO merge-patch (явный `null`), маппинг 409, `CaseRemovalQueue` (undo, flush, ошибка возвращает id, `forget` по всем `CaseLocalData` только после успеха).
    - `cases`: `CaseActionsResolver` по всем строкам таблицы, `CasesBuilder` (завершённые вне «Сейчас» и счётчиков, фильтр ожидающих, `isOnlyArchived`), use cases.
    - Блоки S2 и S3: удаление → undo, удаление → ошибка, завершение, возврат, 409.
    - `RenameCaseBloc`: пустое → `null`, без изменений неактивна, ошибка.
    - Goldens: `s2-menu`, `s3-menu`, `s3-menu-analyzing`, `draft-menu`, `rename`, `rename-error`, `delete`, `draft-delete`, `close`, `s2-closed`, `s2-closed-only`, `s3-closed`. Кит — goldens новых компонентов.

### Этап C — только чтение и 409

19. **S8 (`modules/plan`).** `Case.status == archived` → `PlanState.isReadOnly`:
    - `InfoBanner` как на S3;
    - скрыты «Ситуация изменилась», «Обновить план», «Это не так», «Изменить ответ»;
    - шаг открывает S9, скачивание работает.
20. **«Мои подачи» (`modules/submissions`).** `isReadOnly`:
    - нет липкой «Отметить подачу», карточка не открывает правку;
    - скрыты «Ответ пришёл — отметить», «Добавить дату вручения», «Открыть жалобу»;
    - у подач со сроком справа «срок не идёт» вместо остатка, прогресс — как пришёл с сервера (на `archived_at`);
    - подзаголовок «{должник} · завершено D» (`s7-closed`).
21. **S9 (`modules/documents`).** `isReadOnly`:
    - без «Отметить» и плашки отметки;
    - реквизиты взыскателя (`transient_facts`) вводятся, остальные недостающие поля — только для чтения;
    - «Собрать» неактивна, пока есть пустые поля вне реквизитов; подсказка — после Д-113, до ответа без подписи;
    - скачивание и «Поделиться» работают.
22. **`409 case_archived` на формах** — общий текст `Toast error` «Дело завершили на другом устройстве — изменения не сохранились», затем закрыть форму и перечитать дело:
    - S4.5b (`SubmissionFormBloc`: add, update, delete) — форма закрывается с результатом «перечитать», экран под ней («Мои подачи», S9) перечитывает дело и открывается только для чтения;
    - S9 поля (`SaveFieldsUseCase`) — тост и перечитать;
    - S5 (`SituationBloc` / `SubmitSituationUseCase` → новый `SubmitCaseArchived`) — тост, назад к делу; черновик S5 остаётся;
    - S7 (`QuestionsBloc` / `SubmitAnswersUseCase`, `RestartTurnUseCase`) — тост, к делу;
    - фоновая досылка анкеты (`IntakeSyncServiceImpl`) — как обычный сбой синхронизации, без тоста.
23. **Тесты этапа C.** Блоки и view S8, «Мои подачи», S9 в режиме только чтения; goldens `s8-closed`, `s7-closed`, `conflict-409`. 409 в каждом из четырёх блоков.
24. **Документы.**
    - D70 в `docs/decisions.md` целиком: кэш списка и стирание при 401 (пересмотр D68), возврат после 401 и сверка аккаунта по почте до слушателей входа, `426` и флаг, отложенное удаление и `CaseLocalData`, только чтение и `409 case_archived`, S9 «Собрать» у завершённого дела.
    - `docs/design-documentation.md`: шит, диалоги, «Завершённые», служебные состояния S2 и S3, только чтение S8, «Мои подачи», S9, блок обновления.
    - `docs/design.md`: новые компоненты кита.
    - `docs/architecture.md` §7.1: `custom_title`, `archived_at`.
    - `docs/followups.md`: S9 «Вернуть в работу» вместо «Собрать» (⏳), `min_contract_version` из `getMeta`, восстановление стека после смерти процесса, напоминания и пуши (нет в приложении).
    - `CLAUDE.md`: строка задачи в «Каркас и пакеты…», `modules/app_update` в структуре, D1–D70.

## Затрагиваемые модули и файлы

- `docs/api/openapi.yaml`, `docs/decisions.md`, `docs/design-documentation.md`, `docs/design.md`, `docs/architecture.md`, `docs/followups.md`, `docs/open-questions.md`, `docs/install.md`, `CLAUDE.md`
- `packages/core_contracts` — `UpgradeRequiredFailure`, `isHandledGlobally`
- `packages/network` — `ContractVersionInterceptor`, `UpgradeRequiredSignal`, `network_error_handler_impl.dart`
- `packages/common_base` — `CaseLocalData`, `PreviousSessionPolicy`, ARB `app_ru.arb`
- `modules/app_update` — новый: стор флага, `UpgradeGate`, `UpgradeRequiredScreen`, DI
- `modules/tokens` — `SessionAccountStorage`
- `modules/auth` — `SessionOpener`, `LoginUseCase`, `VerifyEmailUseCase`, `LoginScreen` (почта и тост), `AuthExit.resume`
- `modules/navigation` — `session_expired_handler.dart`, `auth_exits.dart`, `login_screen_wrapper.dart`, `case_hub_router_impl.dart`, `cases_router_impl.dart`, реализация `PreviousSessionPolicy`
- `modules/case_data` — DTO/мапперы `CaseSummary`, `Case`, `CasePatchRequest`; `case_repository.dart` и impl (`updateCase`, `deleteCase`, кэш); `CaseArchivedFailure`; `CaseRemovalQueue`; `CaseVisitService.forget`; `LocalIntakeDraftService.discard`; `case_storage_key.dart`; `case_local_reset.dart`; `CaseListCacheReset`; `turn_repository_impl.dart` (409)
- `modules/cases` — `cases_builder.dart`, `load_cases_use_case.dart`, `load_case_hub_use_case.dart`, `case_hub_builder.dart`, новые use cases и `CaseActionsResolver`, `CasesPrefs` (data), `presentation/actions/*`, `cases_bloc`/`cases_view`, `case_hub_bloc`/`case_hub_view`, `case_card_mapper.dart`, `case_state_pill.dart`
- `modules/ui_kit` — `ActionMenuSheet`, `SheetActionRow`, `ConfirmDialog`, `ConfirmDetailsList`, `CaseCard`, `CollapsibleSectionHeader`, `EmptyState`, `Toast`/`AppButton` (документация), галерея
- `modules/plan`, `modules/submissions`, `modules/documents` — режим только чтения
- `modules/intake` (S4.5b, `discard`, `CaseLocalData`), `modules/situation` (409, `CaseLocalData`), `modules/turn` (409, `CaseLocalData`)
- `lib/alimentgo_app.dart` (`UpgradeGate`), `lib/app_bootstrap.dart` (lifecycle-флаш очереди), `lib/di/core_di_module.dart`, `lib/config/contract_config.dart`, `lib/config/store_links.dart`
- `mockoon/alimentgo_mock.json`
- Тесты и goldens в `test/` перечисленных модулей

## Вне scope

- S9 «Вернуть в работу» вместо «Собрать» — ⏳ черновик дизайнера, followups.
- Проверка `min_contract_version` из `getMeta` — `getMeta` остаётся `draft`; SPEC §5 упоминает его, решено: только `426`.
- Необязательное обновление.
- «История» на S3 — до S10.
- Восстановление удалённого дела, корзина, срок уничтожения на сервере (⏳ Q66, 152-ФЗ).
- Напоминания и пуши — их нет в приложении; отмену делает сервер.
- Восстановление стека после смерти процесса во время 401 — старт.
- Свайп на карточке.
- Правка анкеты существующего дела с S3.
- Кэш дел целиком (`getCase`) — запрещён Д-104.

## Риски и запасные варианты

- **Чужие черновики после 401.**
  - Ошибка сверки аккаунта оставит ПДн предыдущего человека.
  - Защита: сверка в `SessionOpener` до слушателей; безопасное значение по умолчанию — нет записи о почте → стирать; отдельные тесты на порядок вызовов.
  - Запас: если после смены аккаунта `settle` упал → стирать всё.
- **`426` и `409` — сквозные.**
  - Блоки, проверяющие `is UnauthorizedFailure`, начнут показывать ошибку на 426 поверх блока.
  - Защита: `isHandledGlobally` и grep по всем местам в шаге 2.
- **`replaceAll` сохранённого стека.**
  - Роуты с объектными аргументами восстановятся только из памяти — так и задумано. Вложенные роутеры (если есть) — проверить на шаге 5.
  - Запас: если стек не восстанавливается целиком — открыть верхний роут поверх `CasesRoute`.
- **Отложенное удаление.**
  - Мигание карточки при тихом перезапросе. Защита: фильтр `pendingCaseIds` в `CasesBuilder`, а не в view.
  - Удаление, пока S2 закрыт. Защита: очередь — синглтон, flush в `close()` и на `paused`.
  - Убили до отправки → дело вернётся (принято в анализе).
- **Кэш в `SecureStorage`.**
  - На Android большой JSON в Keystore-шифровании медленнее. Список без `facts` — единицы КБ, приемлемо.
  - Запас: шифрованный файл через `FileStorage` с ключом в `SecureStorage`.
- **Числа для плашки удаления.** Хватает ли полей `CaseSummary.digest` (версия плана, документы, подачи) — сверить в шаге 12. Не хватает → строки без чисел скрываются; это вопрос бэкенду в Q66, не новый эндпоинт.
- **Goldens S2 офлайн** (AG-0029) поедут из-за новых текстов Д-104 — ожидаемо, перегенерировать. Падающие goldens `auth` и `ui_kit` от дрейфа рендеринга не трогать.
- **Контракт не подтверждён бэкендом** (Q66). Изменения — на месте по D44; после ответа — `confirmed` или правки.

## Критерии готовности

- Шит открывается с S3 (`more_horiz`) и долгим нажатием на полную и компактную `CaseCard` S2. Пункты — по таблице SPEC §1, «Завершить» при разборе неактивен с подписью.
- Своё название сохраняется, пустое возвращает название из плана; новый план своё название не меняет. Ошибка оставляет шит с текстом.
- Удаление: диалог с реальными числами, нулевые строки скрыты. Карточка пропадает, тост 5 с, «Отменить» возвращает её на место. Запрос уходит после тоста, при уходе в фон или с S2. Ошибка возвращает карточку и показывает тост «Повторить».
- Вместе с делом стираются черновики анкеты, S5 и S7, отметки и пометки. Анкета без дела удаляется локально с отменой.
- Завершённые: раздел свёрнут и помнит состояние; вне «Сейчас», «Ещё N дел» и «ДЕЛА · N»; только завершённые → Д-105.
- S3, S8, «Мои подачи», S9 у завершённого дела — только чтение по SPEC §4 и Д-111. «Вернуть в работу» работает без диалога.
- `409 case_archived` на S4.5b, S9, S5, S7 → тост Д-112, форма закрыта, экран только для чтения.
- S2: 5xx и без сети — с кэшем и без, тексты Д-104. S3 без сети — шапка из кэша.
- 401: S1.1 с почтой и тостом. Тот же аккаунт и меньше 24 ч → прежний экран; другой или 24 ч и больше → данные стёрты до показа S2 и до переноса анкеты.
- 426 на любом запросе, в том числе до входа, → блок обновления поверх всего, без «назад»; локальные данные целы; блок держится после холодного старта до обновления.
- Тексты только из ARB; тач-зоны ≥ 48; только токены и компоненты кита; `analyze:ui` чист.
- Тесты шагов 9, 18, 23 зелёные, новые состояния экранов покрыты goldens (светлая тема).
- `fvm dart run melos run analyze` и `fvm dart run melos run test` зелёные.
- На устройстве против Mockoon: все кадры пакета `AG-0031 Экраны.dc.html`, включая `#answers`, включение вариантов 426 и 409.
- D70 записан; `design-documentation.md`, `design.md`, `architecture.md` §7.1, `followups.md`, `CLAUDE.md` обновлены.
