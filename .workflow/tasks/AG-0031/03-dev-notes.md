# Заметки разработки — AG-0031

Ветка `feature/AG-0031`, 18 коммитов от `24b1d1d` до `cde4f5d`, по одному на шаг плана. Решения — D70.

## Что сделано

**Этап A — инфраструктура**
- **Шаг 1.** Контракт в `docs/api/openapi.yaml`, статус `proposed`:
  - эндпоинты `updateCase` и `deleteCase`;
  - поля `custom_title`, `archived_at`, `digest.plan_version`, `digest.documents`;
  - ответы `409 case_archived` и `426`, заголовок `X-Contract-Version`;
  - черновик D70 и вопрос Д-113.
- **Шаг 2.** `ContractVersionInterceptor` в основном `Dio` и в `Dio` refresh. Ответ 426 становится `UpgradeRequiredFailure` и поднимает `UpgradeRequiredSignal`. Поллинг хода на 426 останавливается.
- **Шаг 3.** `modules/app_update`:
  - `UpgradeGate` стоит в `MaterialApp.router(builder:)`, над навигатором;
  - системная «назад» перехвачена дочерним `BackButtonDispatcher`;
  - вердикт сервера помнится в `LocalStorage` по версии контракта;
  - экран блока собран по кадру `update`.
- **Шаги 4–5.** 401:
  - `SessionAccountService` в `tokens` хранит почту аккаунта и запись об истёкшей сессии в `SecureStorage`;
  - `SessionOpener` после пары токенов вызывает `settle(email)` и только потом оповещает слушателей входа;
  - `SessionExpiredHandler` сразу стирает только кэш списка и открывает `LoginRoute(expiry: SessionExpiry(email, stack))`;
  - на S1.1 подставлена почта и показывается тост `lock`; если вошёл тот же человек меньше чем через 24 ч, открывается прежний стек.
- **Шаг 6.** `CaseListCache` хранит в `SecureStorage` последний ответ `listCases`. Его стирают `CaseListCacheReset` при 401 и полный сброс данных. В `CaseSummary` и `Case` появились `customTitle`, `archivedAt`, `displayTitle`, `isArchived`, в `Case` — ещё `digest`.
- **Шаги 7–8.**
  - S2: без сети и при 5xx показывается список из кэша с тостом и «Повторить». Если кэша нет — «Нет соединения» или «Не удалось загрузить дела» (Д-104).
  - S3 без сети: шапка из кэша и «Нет связи».

**Этап B — действия с делом**
- **Шаг 10.** В `CaseRepository` появились `updateCase` (принимает sealed `CasePatch`) и идемпотентный `deleteCase`. Ответы 409 разбирает один маппер `toCaseConflict` — для фактов, подач, хода и дела.
- **Шаг 11.** Отложенное удаление:
  - `CaseRemovalQueue` — одна на процесс, с потоками `failures` и `scheduled`;
  - при уходе приложения в фон очередь отправляется (`AppLifecycleListener.onHide`);
  - после удачного удаления `CaseLocalData.forget` стирает черновик анкеты, S5, отметку «открыто» и гостевую пометку; дело убирается и из кэша;
  - анкету без дела удаляет `LocalIntakeDraftService.discard()`.
- **Шаг 12.** Домен в `cases`:
  - `CaseActionsResolver` раскладывает пункты шита по SPEC §1, `RemovalDetails` собирает плашку из `digest`;
  - завершённые дела вынесены в `CasesOverview.archived`, `without()` скрывает ожидающие удаления;
  - `RenameCaseUseCase`, `SetCaseArchivedUseCase`, свёрнутость «Завершённых» в `CasesPrefsRepository`.
- **Шаг 13.** Кит:
  - новые `ActionMenuSheet` и `SheetActionRow`, `ConfirmDetailsList`, `CollapsibleSectionHeader`;
  - `ConfirmDialog` получил режим вопроса (`tone: null`), `CaseCard` — `onLongPress` и `isMuted`;
  - `Toast.show(onDismissed:)`;
  - иконки `moreHoriz`, `taskAlt`, `replay`, `folder`, `systemUpdate`.
- **Шаги 14–15.** S2:
  - шит действий, диалоги удаления и завершения, шит переименования со своим `RenameCaseBloc`;
  - удаление с тостом «Отменить», раздел «Завершённые · N», пустое состояние Д-105;
  - `displayTitle` на карточке, в «Сейчас» и на S3.
- **Шаг 16.** S3:
  - `more_horiz` в шапке (через `ScreenHeader.trailing`), удаление уходит в очередь и возвращает на S2, завершение — с тостом;
  - завершённое дело только для чтения: «План · версия N» · «Документы · N» · «Мои подачи · N»;
  - «Вернуть в работу» без диалога;
  - добавлен переход `CaseHubRouter.openSubmissions`.

**Этап C — только чтение и 409**
- **Шаг 19.** S8 завершённого дела: есть баннер, нет «Ситуация изменилась», «Это не так» и «Изменить ответ» (на S8-stop). «Скачать все» работает.
- **Шаг 20.** «Мои подачи» завершённого дела:
  - подзаголовок «{должник} · завершено D» и баннер;
  - нет отметки, правки, ссылок и «Открыть жалобу»;
  - у подач со сроком справа «срок не идёт».
- **Шаг 21.** S9 завершённого дела: нет «Отметить» и «Отметить ещё раз». Поля дела только для чтения, реквизиты взыскателя вводятся. «Собрать» неактивна, пока пусты обязательные поля дела.
- **Шаг 22.** `409 case_archived`:
  - S4.5b закрывается с итогом `SubmissionCaseArchived` и тостом Д-112, «Мои подачи» и S9 перечитывают дело;
  - поля S9 — тост и перечитать;
  - S5, повтор хода на S6 и S7 — тост и к делу.
- **Шаг 17.** Mockoon:
  - `PATCH` и `DELETE /cases/:id` хранят состояние в глобальных переменных;
  - новый вариант списка «AG-0031» с завершёнными делами;
  - вариант 426 у `GET /cases`;
  - `race-409` отвечает `409 case_archived` на всех записях, `busy` — `409 turn_in_progress` при завершении;
  - описано в `docs/install.md`.
- **Шаг 24.**
  - D70 итоговый, обновлены `design-documentation.md`, `design.md` (компоненты), `architecture.md` §7.1;
  - `followups.md` §24 и Q65 с открытыми Д-113…Д-115;
  - `CLAUDE.md`: строка задачи и `modules/app_update` в структуре.

## Отклонения от плана
| Пункт плана | Что сделано вместо | Почему |
|---|---|---|
| Шаг 2: `AppFailure.isHandledGlobally` и перевод на него всех проверок 401 в блоках | не делал; на 426 только останавливается поллинг хода | блок обновления стоит над навигатором, тосты и экраны блоков под ним не видны |
| Шаг 3: флаг держится до смены версии контракта | вердикт помнится, но любой ответ кроме 426 снимает блок | иначе QA, выключив 426 в Mockoon, навсегда остаётся под блоком; в проде это та же проверка «на каждом ответе» из SPEC §5 |
| Шаг 4: `PreviousSessionPolicy` в `common_base`, реализация в `navigation`, `AuthExit.resume` | `SessionAccountService` в `tokens`; стек передаётся аргументом `LoginRoute(expiry:)`, решение — через `LoginSucceededCommand(resumesSession)` | сверка — часть сессии; стек живёт только в памяти процесса, вместе с роутом |
| — | старт ведёт на S1.1 с почтой, если после 401 процесс перезапустился (`StartTarget` стал sealed) | гостевой старт показал бы чужие черновики, которые ждут сверки |
| Шаг 7: убрать второе действие `EmptyState` из кита | оставил, из галереи убран только пример «Открыть сохранённые» | второе действие используется в ошибках S6–S9 («Вернуться к делу») |
| Шаг 11: черновик ответов S7 в `CaseLocalData` | не стирается | черновик один на устройство, ключ — `turnId`, `case_id` в нём нет |
| Шаг 12: `ScheduleRemovalUseCase` / `UndoRemovalUseCase`, `LoadRemovalSummaryUseCase` | bloc работает с `CaseRemovalQueue` напрямую; плашка — `RemovalDetails.of(summary)` | обёртки были бы в одну строку; числа приходят в `digest` по варианту «а» |
| Шаг 13: шит на `SheetFrame` с ручкой, как на кадрах | `SheetFrame` с крестиком | листы кита не должны расходиться (`ActionSheet`, `OptionSheet`); вопрос дизайнеру — Д-115 |
| — | в кит добавлены `ScreenHeader.trailing`, `Toast.dismissCurrent()`, необязательная вторая кнопка `AlertCard`; правая мета `SubmissionCard` теперь у правого края (`FlexFit.tight`) | `more_horiz` на S3; тост «Отменить» после ухода с S2; S8-stop завершённого дела; «срок не идёт» на кадре `s7-closed` |
| Шаг 16: возврат с S3 после удаления — `backToCasesWithRemoval` | S3 ставит удаление в общую очередь, S2 показывает тост по потоку `scheduled` | один путь показа тоста для S2 и S3, без параметров возврата |
| Порядок этапов | Mockoon (шаг 17) сделан после этапа C | сначала код, затем окружение для проверки на устройстве |

## Ключевые решения
- **Скрытие ожидающих удаления — в состоянии S2** (`hiddenCaseIds` и `isDraftHidden` из очереди, `CasesState.visible`), а не во view. Поэтому тихий перезапрос не возвращает удалённую карточку, а «Отменить» возвращает её без запроса на сервер. После `flush` карточка остаётся скрытой, пока не придёт список без неё.
- **Тост «Отменить» закрылся без нажатия — удаление уходит.** Это `Toast.onDismissed`: он срабатывает по таймеру, при вытеснении другим тостом или вместе со снятием оверлея. В `dispose` view S2 тост снимается (`Toast.dismissCurrent`), так что после ухода с S2 мёртвой кнопки «Отменить» нет.
- **Шит переименования создаёт свой bloc через фабрику из `_screen.dart`** (`renameBloc`): контейнер DI трогают только там.
- **Признак завершённого дела везде берётся из `Case.status`.** S8 и S9 получают дату (`archivedAt`), а если сервер её не прислал — `updatedAt`: только чтение важнее точной даты в баннере. Незнакомый статус считается делом в работе.
- **Перехват «назад» под блоком обновления ставится после первого кадра.** `Router` подписывается на диспетчер позже `initState` блока, и без задержки `deferTo` падал на assert при холодном старте с запомненным вердиктом.
- **Сверка аккаунта: при сбое или при неизвестной почте данные стираются.** Это безопасный вариант по умолчанию: чужие данные дороже потерянного черновика.
- **В Mockoon нет хелперов `or`, `and`, `not`** — условие «завершено» собрано цепочкой `{{else if}}`.

## Затронутые файлы
- **Контракт и документы:**
  - `docs/api/openapi.yaml`, `docs/decisions.md` (D70), `docs/design-documentation.md`, `docs/design.md`;
  - `docs/architecture.md`, `docs/followups.md` (§24), `docs/open-questions.md` (Q65, Q66), `docs/install.md`;
  - `CLAUDE.md`, `.workflow/tasks/AG-0031/docs/questions-designer.md` (Д-113…Д-115).
- **Пакеты:**
  - `packages/core_contracts` — `UpgradeRequiredFailure`;
  - `packages/network` — `ContractVersionInterceptor`, `UpgradeRequiredSignal`, маппинг 426;
  - `packages/common_base` — `CaseLocalData`, ARB.
- **Новый модуль `modules/app_update`** — вердикт, `UpgradeGate`, экран блока, DI.
- **Модули — сессия и данные:**
  - `modules/tokens` — `SessionAccountService`, `ExpiredSession`, `PreviousSession`, ключи хранилища, DI;
  - `modules/auth` — `SessionOpener`, вход и подтверждение почты, `LoginScreen` и `LoginView` (почта, тост), sealed `StartTarget`, `StartRouter.goToSessionExpired`;
  - `modules/navigation` — `SessionExpiredHandler`, `SessionExpiry`, врапперы и роутеры входа и старта, `openSubmissions` у S3, маппинг итогов формы;
  - `modules/case_data`:
    - DTO, мапперы и сущности (`custom_title`, `archived_at`, `digest`, `CasePatch`, `CaseRemoval`);
    - `CaseListCache`, `CaseListCacheReset`, `CaseRemovalQueue`, `case_conflict_mapper`, `CaseArchivedFailure`;
    - `forget` у отметок и черновика анкеты.
- **Модули — экраны:**
  - `modules/cases` — домен действий, `presentation/actions/*` (шит, диалоги, переименование), S2 и S3, `data/` (настройки);
  - `modules/plan`, `modules/submissions`, `modules/documents` — только чтение;
  - `modules/intake`, `modules/situation`, `modules/turn` — 409, `discard`, `forget`, `SituationCaseLocalData`.
- **Кит `modules/ui_kit`:**
  - новые `ActionMenuSheet`, `SheetActionRow`, `ConfirmDetailsList`, `CollapsibleSectionHeader`;
  - правки `ConfirmDialog`, `CaseCard`, `Toast`, `ScreenHeader`, `AlertCard`, `SubmissionCard`;
  - иконки, галерея.
- **Приложение и Mockoon:**
  - `lib/app_bootstrap.dart` (блок, отправка очереди в фоне), `lib/di/core_di_module.dart`;
  - `lib/config/contract_config.dart`, `lib/config/store_links.dart`;
  - `mockoon/alimentgo_mock.json`.
- **Снимки:**
  - новые: `cases` (S2 и S3, 16 шт.), `app_update/update.png`, `auth/login_session_expired.png`, `plan/plan_closed.png`, `submissions/s7_closed.png`, `ui_kit/ag0031_light.png`;
  - перегенерирован осознанно один: `ui_kit/.../submission_card_360.png`, правая мета у края.

## Проверка
- **analyze:** `fvm dart run melos run analyze` — чисто (analyzer, dcl, bloc_lint, l10n, правила кита).
- **test:** `fvm dart run melos run test`, а корень приложения — отдельным `fvm flutter test`, потому что цепочка melos останавливается на `auth`.
  - **Зелёные пакеты:**

    | Пакет | Тестов |
    |---|---|
    | core_contracts | 30 |
    | network | 83 |
    | alimony_core | 97 |
    | app_update | 15 |
    | debug_service | 76 |
    | case_data | 191 |
    | common_base | 95 |
    | documents | 114 |
    | reference | 47 |
    | cases | 215 |
    | tokens | 47 |
    | submissions | 66 |
    | plan | 136 |
    | situation | 116 |
    | navigation | 99 |
    | turn | 176 |
    | intake | 692 |
    | приложение (корень) | 49 |

  - **`auth` — 279 зелёных, 27 падений; `ui_kit` — 371 зелёный, 20 падений.** Это снимки, которые падают и на `staging` из-за дрейфа рендеринга: набор сверен с базой, новых падений нет.
- **На устройстве — не прогонялось.** Ни экраны, ни `FLAVOR=dev` против Mockoon не проверены — **для тестировщика это блокер.** Mockoon проверял отдельно: CLI 9.9.0 через `npx` и `curl` по маршрутам `PATCH`/`DELETE /cases/:id`, варианту списка «AG-0031», 409 `race-409` и `busy`.
- **Харнесс:** не нужен — промпт, валидатор и контракт хода не менялись.

## Ревьюверу смотреть особо
- **Сверка после 401** (`SessionAccountServiceImpl.settle`, порядок в `SessionOpener`). Ошибка здесь оставит ПДн прежнего человека или перенесёт его анкету в чужой аккаунт.
- **`SessionExpiredHandler`:**
  - стек собирается из `stackData` без экранов входа;
  - защита от второго 401 подряд — если сверху уже вход, стек не перезаписывается;
  - восстановление через `replaceAll(resumeTo)`: экраны создаются заново и сами перечитывают данные.
- **`UpgradeGate`:** блок ставится в `Stack` над навигатором, «назад» перехватывается дочерним `BackButtonDispatcher`. Нужно проверить системную «назад» на Android и predictive back.
- **Гонки очереди удаления:**
  - `flush` из тоста, из `close` и из `onHide`;
  - скрытые id в состоянии S2 против `pendingCaseIds` очереди;
  - `CasesRemovalScheduled` приходит как с S2, так и с S3.
- **`Toast.onDismissed`:** вытеснение другим тостом тоже отправляет удаление — это намеренно.
- **`ConfirmDialog` с `tone: null` и `ConfirmSecondaryStyle.cancel`:** у «Отмены» системная «назад» даёт `secondary`, вызывающие считают это отменой.
- **`SubmissionCard` с `FlexFit.tight`** у правой меты меняет раскладку и обычных карточек: на 360 правая мета теперь занимает половину строки.

## Известные ограничения / TODO
- S9 завершённого дела: «Собрать» неактивна без подписи (⏳ Д-113); «Вернуть в работу» вместо «Собрать» — черновик дизайнера.
- Тексты без макета ждут подтверждения (⏳ Д-114):
  - склонение «1 подача и её сроки»;
  - подпись «завершено D» без имени должника.
- Ручка или крестик у шита действий — ⏳ Д-115.
- Id приложения в App Store нет: «Обновить в App Store» ведёт на главную магазина.
- `min_contract_version` из `getMeta` не проверяется — только 426 (D70).
- Если процесс убит после 401, стек не восстанавливается: после входа открывается S2.
- Сессии, открытые до AG-0031, не знают почту: первый 401 — без подстановки почты, и вход сотрёт данные.
- Черновик ответов S7 при удалении дела не стирается.
- `race-409` в Mockoon: после 409 экран не становится «только для чтения», потому что `GET` отвечает «в работе». Д-112 до конца проверяется на живом бэкенде.
- Контракт ждёт подтверждения бэкенда, а срок уничтожения удалённого дела — оператора ПДн (⏳ Q66).
- Снимки секций галереи кита (`feedback`, `cases`) не перегенерированы: они падали и до задачи.
- Всё отложенное собрано в `docs/followups.md` §24.
