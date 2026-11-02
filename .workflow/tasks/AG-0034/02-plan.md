# План реализации — AG-0034

## Подход
Одна задача, шесть фаз, каждая — отдельный коммит и проверяется сама: docs и контракт → ядро → анкета → S8 и кит → S5 и S3 → моки.

Решения, принятые на планировании (отличия от `01-analysis.md` — в D73):
- **Контракт — на месте по D44, без `contract_version`.** `contract/` ещё нет, так делали D64–D72; `appContractVersion` (`'0.1'`, AG-0031) не трогаем. Изменение — запись D73 и отдельный коммит `[AG-0034] contract: …`.
- **Срок 6 р.д. от получения листа считает клиент:** новое значение `Deadline.from: writ_received`, `DeadlineResolver` берёт дату из `facts.enforcement.writ_received_at`. Без этого S8-wait «Подождите до {даты}» остался бы с относительным сроком: сейчас срок считается только от подачи. Старый клиент читает значение как `unknown` и показывает относительный срок. Это единственное изменение контракта плана.
- **Модель:** в приложении нет `Pseudonymizer`, `PromptBuilder` и `harness/`. `writ_initiation_due_at`, `writ_initiation_expired` и [ФОРМАТ] описываются в `architecture.md` для бэкенда. В `alimony_core` — чистая функция срока как эталон для порта. Харнессом не проверяем: его нет. Фикстуры — Mockoon.
- **`writ_channel` — существующий `SubmissionChannel` (`in_person | post`),** а не новый enum `office | post`: смысл тот же («канцелярия под штамп» = `in_person`).
- **Анкета:** первым шагом — новый `IntakeStep.status`. Набор шагов ветки задаёт чистая функция `IntakeRoute.of(status)`. **S4.4 остаётся одним шагом с телом по статусу** («Возбуждено» — как сейчас, «Окончено» — плюс вопросы окончания, «Не возбуждено» — «Подача листа»). Альтернатива — отдельные шаги на каждую ветку — отвергнута: `withStatus` (D47) уже держит ОСП и долг при «не возбуждено», валидация и секции ОСП и долга переиспользуются.
- **S8:** плоский список шагов по `n`. Условный шаг — `StepCard` с плашкой условия, документами и «Пришёл ответ». Плашка «план устарел» — по `plan.stale`, тем же `InfoBanner`, что на S3. «Пришёл ответ» — через уже существующий `SubmissionFormArgs.editInCase` или `openDocument`.
- **S5:** чипсы управляются флагом `SituationArgs.showsHints`, его ставит вызывающий экран (анкета, S8, S3). Модуль ситуации про `enforcement` не знает. В ветке «Возбуждено» чипсы «Не возбуждено» и «Производство окончено» скрыты: статус уже известен с шага 1 (вопрос клиенту — Q55).

## Шаги

### Фаза 1 — docs и контракт (коммит `[AG-0034] contract: …`)
1. `docs/api/openapi.yaml`, `Facts.enforcement` (все `x-pii: false`, описание и ссылка на AG-0034):
   - `writ_sent: boolean|null`;
   - `writ_channel: in_person | post | null` (как у `submissions[].channel`);
   - `writ_received_at: date|null`;
   - `closed_reason: actual_execution | sent_to_employer | impossible | unknown | null`;
   - `writ_lost: bailiffs | creditor | no | null`;
   - `closing_order_on_hand` — `$ref YesNoUnknown`.
   В описание `Enforcement` — какие поля в какой ветке и что скрытое уходит `null` (D47).
2. `openapi.yaml`, `Deadline.from`: добавить `writ_received` с описанием: отсчёт от `enforcement.writ_received_at`, `submission_template_id` не используется. В `PlanStep.phase` — пометка «на S8 не группирует (D73), остаётся для модели». У `StepCondition.depends_on_step` — описание: шаг, документ которого получил ответ («Пришёл ответ»).
3. `docs/decisions.md` — **D73**: ветки анкеты (шаг статуса, `IntakeRoute`, стирание при смене статуса), плоский S8, «Пришёл ответ», плашка «план устарел» на S8, `writ_received`, контракт по D44, `SubmissionChannel` для `writ_channel`, чипсы S5. У D54 (группы S8) и D58 (S5 с S8) — пометка «пересмотрено в D73».
4. `docs/open-questions.md`:
   - Q37 закрыть: группы не выводим, деление — порядок `n` и `condition`;
   - в Q55 добавить черновые тексты (подсказка способа подачи, «Пришёл ответ», плашка S8, диалог смены статуса, шаг статуса, «Подача листа», вопросы окончания), обязательную сумму и 0 в «Не возбуждено», чипсы S5 в новых ветках и скрытые чипсы в «Возбуждено».
5. `docs/architecture.md`:
   - §6 — срок 6 р.д. от `writ_received_at` (`from: writ_received`);
   - §7.2 — новые поля `enforcement`;
   - §7.3 — в compact добавляются вычисляемые `writ_initiation_due_at` и `writ_initiation_expired` (считает код, D13);
   - §7.8 — [ФОРМАТ]: шаги в хронологическом порядке, ожидание — отдельный шаг `wait` с `deadline`, ветка — шаг с `condition` и `depends_on_step`.
6. `docs/design-documentation.md`:
   - S4: шаг статуса, «шаг N из M» по ветке, «Подача листа», вопросы окончания, диалог смены статуса;
   - S8: плоский список, подсказка о способе подачи, «Мои подачи» внизу, «Пришёл ответ», плашка «план устарел», «Скачать все» без условных шагов;
   - S5 без чипсов в новых ветках;
   - S3 — новые поля, «Прошлые подачи» по ветке.
7. `CLAUDE.md` — строка про AG-0034 в перечне задач (D73), упоминание `IntakeRoute` в описании `intake`.

### Фаза 2 — ядро `modules/alimony_core`
8. Enum'ы в `models/enums/` по образцу `EnforcementStatus` (`@JsonEnum(alwaysCreate: true)`, `@JsonValue`, `unknown`, `wireValue`): `ClosedReason`, `WritLost`. `writ_channel` — `SubmissionChannel`, `closing_order_on_hand` — `YesNoUnknown`.
9. `models/enforcement.dart`: поля `writSent`, `writChannel`, `writReceivedAt` (`@DateOnlyNullableJson`), `closedReason`, `writLost`, `closingOrderOnHand` с `unknownEnumValue`. Обновить doc-комментарий о составе полей по статусу, перегенерировать `.g.dart`, обновить экспорт в `alimony_core.dart`.
10. `DeadlineFrom.writReceived` (`@JsonValue('writ_received')`). В `DeadlineResolver.resolve` ветка до поиска подачи: при `writReceived` старт — `facts.enforcement?.writReceivedAt`, `submission_template_id` игнорируется, остальное (рабочие и календарные дни, вне календаря → `null`) — общим кодом. `dueAfterDelivery` при `writReceived` возвращает `null`, как сейчас для `refusal`.
11. `domain/writ_initiation_deadline.dart`: `WritInitiationDeadline.of(Facts, WorkingDayCalendar, {required DateTime today}) → ({DateTime dueAt, bool isExpired})?`. Срок — 6 р.д. (константа с комментарием о правиле), `null` — листа не направляли или даты нет. Приложение её не вызывает, это эталон для compact на бэкенде (architecture §7.3).
12. Тесты:
    - `DeadlineResolver`: `writ_received` с датой, без даты, праздники через календарь 2026, `submission_template_id` при нём не влияет;
    - `WritInitiationDeadline`: в срок, ровно в день срока, истёк, нет данных;
    - JSON `Enforcement`: новые поля туда и обратно, незнакомые значения → `unknown`;
    - `Deadline` с `from: writ_received` и с незнакомым `from`.

### Фаза 3 — анкета `modules/intake`
13. `domain/entities/intake_step.dart`: добавить `status` первым; убрать `number`, `count`, `progress`, `next`, `previous`. Json хранит имя шага, старые черновики читаются.
14. `domain/entities/intake_route.dart` — чистый класс `IntakeRoute.of(EnforcementStatus?)`:
    - `active` и `null` / `unknown`: `status, parties, children, writ, enforcement, debtor, submissions`;
    - `notOpened`, `closed`: `status, parties, children, writ, enforcement`;
    - API: `steps`, `count`, `number(step)`, `progress(step)`, `next(step)`, `previous(step)`, `contains(step)`, `isFinished(completedSteps)`.
15. `EnforcementDraft`:
    - новые поля с json;
    - `withStatus` расширить по D47: `notOpened` оставляет ОСП (регион, название, адрес), долг (сумма, приблизительно, период) и поля «Подачи листа», стирает поля расчёта и окончания; `active` стирает «Подачу листа» и окончание; `closed` стирает «Подачу листа»;
    - `withWritSent(bool?)`: не `true` → `writChannel` и `writReceivedAt` = `null`.
    Обновить doc-комментарий класса.
16. `IntakeDraft`:
    - `route` → `IntakeRoute.of(enforcement.status)`;
    - `resumeStep`: S4.4 без суммы или региона — только если S4.4 в маршруте; S4.6 — только если `debtor` в маршруте; шаг вне маршрута (черновик стоял на S4.6 или подачах, а статус — не «возбуждено») → последний шаг маршрута;
    - **миграция**: статус выбран, а `status` не в `completedSteps` (черновик до AG-0034) → при чтении шаг `status` считается пройденным; статуса нет и черновик дальше шага 1 → `resumeStep` = `status`. Миграцию делать в `fromJson`-пути репозитория или в геттере `completedSteps` — выбрать в разработке, покрыть тестом;
    - `withStatusChanged(EnforcementStatus)`: `enforcement.withStatus`, `debtor` → пустой, `submissions` → `[]`, из `completedSteps` убираются `debtor` и `submissions`, если их нет в новом маршруте.
17. Сохранение смены статуса. `IntakeDraftRepositoryImpl` объединяет `completedSteps` с сохранённым (`intake_draft_repository_impl.dart:98`), поэтому сузить набор сейчас нельзя. Добавить явный режим «заменить набор» (параметр `replaceCompletedSteps` у записи или отдельный метод) и `SaveIntakeStatusUseCase`, который зовёт его только при смене статуса. Обычное сохранение шага не меняется.
18. `data/mapper/facts_patch_mapper.dart`:
    - идёт по `draft.route.steps`, а не по `IntakeStep.values`;
    - шаг `status` даёт `enforcement.status` (секция `enforcement` собирается одним объектом: статус от шага 1, остальное — от S4.4, если он пройден);
    - пройден шаг `status`, а `debtor` и `submissions` в маршруте нет → `debtor_profile` / `liability` / `bailiff_work` с полями анкеты — `null`, `submissions: []` (D47, скрытое — `null`);
    - новые поля `enforcement` по ветке, поля расчёта при `notOpened` — `null`.
19. `data/service/intake_sync_service_impl.dart`: `_isFinished` → `draft.route.isFinished(draft.completedSteps)`, `step: draft.route.number(draft.resumeStep)`.
20. Шаг статуса — `presentation/status/` (`status_screen.dart`, `status_view.dart`, `status_form.dart`, `bloc/`) по образцу `enforcement/`:
    - три чипса «Возбуждено / Не возбуждено / Окончено» (без «не знаю», `IntakeChoiceChips`);
    - ссылка «Проверить в базе ФССП» (`IntakeLinks`);
    - без выбора — ошибка у поля по «Дальше»;
    - статус меняется, а дальше шага 1 что-то заполнено (пройден любой шаг после `status`) → `ConfirmDialog` (`intake_dialogs.dart`); подтвердили — `SaveIntakeStatusUseCase` с `withStatusChanged`, отмена — статус и черновик прежние. Первый выбор и повтор того же статуса идут без диалога.
21. S4.4 (`presentation/enforcement/`): убрать чипсы статуса, статус читать из `IntakeSession.draft`. Разбить форму и вид на секции (виджеты в `enforcement/widgets/`): `OspSection`, `DebtSection` (с веткой расчёта), `ProceedingSection` (номер, даты, пристав, начальник, «Проверяли на сайте ФССП»), `ClosingSection`, `WritDeliverySection`. Состав по статусу:
    - `active` — `ProceedingSection` (без даты окончания), `OspSection`, `DebtSection`;
    - `closed` — `ProceedingSection` с датой окончания, `OspSection`, `DebtSection`, `ClosingSection` (основание окончания — 4 варианта, «Терялся ли исполнительный лист?» — 3, «Есть ли на руках постановление об окончании?» — да / нет / не знаю); сумма 0 разрешена;
    - `notOpened` — заголовок шага «Подача листа»; `WritDeliverySection`: «Вы уже направляли исполнительный лист в ОСП?» да / нет; «да» — «Каким способом направляли?» (канцелярия под штамп / почта заказным с уведомлением) и «Дата получения ваших документов службой судебных приставов» (не позже сегодня — ошибка у поля, как на S4.6); «нет» — подсказка «Найдите ОСП по месту жительства должника» со ссылкой `r98.fssp.gov.ru/iss/osp` (в `IntakeLinks`). Затем `OspSection` и `DebtSection` без постановления о расчёте; сумма обязательна.
    Обязательность полей и ошибки — по образцу текущей формы. Ответы ветки проверять в правилах формы, а не в виджетах.
22. Оболочка (`flow/intake_flow_view.dart`, `flow/bloc/`):
    - `IntakeFlowBloc` берёт маршрут из `IntakeSession.draft.route` (перечитывать после сохранения шага статуса);
    - «Назад» и «Дальше» — через `route.previous` / `route.next`, последний шаг маршрута → `IntakeOpenSituationCommand`;
    - шапка «Анкета · шаг N из M» и прогресс — `route.number` / `route.count` / `route.progress`;
    - `IntakeAction.of`: подачи — как сейчас; S4.4 в ветке без подач — «К описанию ситуации» (`toSituation`);
    - `_StepBody`: `IntakeStep.status => StatusScreen`;
    - `intake_step_title.dart`: заголовки «Исполнительное производство» и «Подача листа» (S4.4 при `notOpened`).
23. `IntakeFlowRouter.openSituation`: передать `showsHints` (`true` только при `active`), реализация — в `navigation`.
24. ARB (`packages/common_base`): тексты шага статуса, «Подачи листа», вопросов окончания, диалога смены статуса, ссылки ОСП. Черновые — под Q55, с комментарием в ARB.
25. Тесты:
    - unit: `IntakeRoute` (три ветки, `null`, `unknown`, `isFinished`); `EnforcementDraft.withStatus` и `withWritSent`; `IntakeDraft.withStatusChanged`, `resumeStep` и миграция старого черновика (со статусом / без статуса / стоял на S4.6 при «окончено»); маппер патча по трём веткам и после смены статуса; режим «заменить набор» репозитория; `_isFinished` и `step` sync-сервиса;
    - блоки: шаг статуса (первый выбор, смена с диалогом, отмена), S4.4 в трёх ветках, валидация даты получения листа и суммы 0 в «окончено», оболочка — переходы и «N из M» по ветке;
    - widget и golden: шаг статуса (пусто и с ошибкой), S4.4 «Возбуждено», «Окончено», «Подача листа» — «да» и «нет», диалог смены статуса. Обновить снимки S4.4 и оболочки, которые поменялись.

### Фаза 4 — S8 `modules/plan` и `modules/ui_kit`
26. Кит:
    - `cards/step_card.dart`: необязательные `condition` (плашка условия над содержимым) и `action` (текстовая кнопка внизу карточки);
    - `ConditionRow` удалить, если вне S8 он не используется (проверить grep), иначе оставить;
    - галерея (`gallery.dart`) — `StepCard` с условием и действием; golden-снимки кита.
27. `domain/plan_grouping.dart` и `domain/entities/plan_screen_data.dart`:
    - `PlanGroupKind`, `PlanStepGroup`, `_groups` и `_kind` убрать; `PlanScreenData.steps` — плоский список в порядке `n`;
    - `PlanStepItem.condition` — `step.condition?.text` при любом `phase`;
    - `isMuted` у шагов больше нет;
    - `PlanStepItem.replyTarget` (новая сущность `PlanReplyTarget { templateId, title, submissionId? }`): у шага есть `condition.depends_on_step`, у шага с этим `n` есть документ из каталога (первый), не архив → документ и подача по нему из `PlanSubmissions.latest(facts.submissions, templateId)` (с `id`, D63); иначе `null`;
    - `PlanScreenData.isStale` — `plan.stale`, в архиве `false`;
    - `PlanScreenData.downloadable` — документы шагов без `condition`.
    Обновить doc-комментарий класса.
28. `presentation/plan_view.dart`:
    - порядок: архивные баннеры → плашка «план устарел» (`InfoBanner` с действием «Обновить план» → `PlanSituationChangedTapped`, если не только чтение) → `_Summary` → предупреждения → допущения → шаги 1…N (`_Step` → `StepCard` с `badge` для `wait`, `condition`, `action` «Пришёл ответ» при `replyTarget` и не только чтение) → подсказка о способе подачи (`InfoBanner`, не в архиве) → `_SubmissionsEntry` (условия показа прежние, D63);
    - `_groupTitle` и ARB групп убрать.
29. События и команды (`bloc/plan_event.dart`, `plan_command.dart`, `plan_bloc.dart`): `PlanReplyArrivedTapped(PlanReplyTarget)` → подача есть — команда `PlanOpenSubmissionEditCommand`, нет — существующее открытие S9 этого документа (номер и название шага, срок, день плана). Результат `true` → тихая перезагрузка (как после S9, D61).
30. `router/plan_router.dart`: `Future<bool> editSubmission(BuildContext, {required String submissionId, required String templateId, …})`. Реализация в `modules/navigation` — `SubmissionFormRoute(args: SubmissionFormArgs.editInCase(...))`, как в `my_submissions_router_impl.dart:68`.
31. «Скачать все» (`PlanDownloadAllTapped` → `DownloadPlanDocumentsParams.documents`) — из `downloadable`. Нет готовых среди них — кнопки нет (D56, правило прежнее).
32. ARB: «Пришёл ответ», плашка «план устарел» на S8 (если текст S3 не подходит), подсказка о способе подачи (сжатый текст инструкции клиента, черновик под Q55).
33. Тесты:
    - `PlanGrouping`: порядок по `n`; условие при `phase: now` и без `phase`; `replyTarget` (подача есть / нет / шаг без документа / `depends_on_step` указывает на несуществующий шаг / архив); `downloadable` без условных; `isStale` (текущий / архив); план без `wait` и `condition`;
    - `PlanBloc`: «Пришёл ответ» в обе стороны, перезагрузка после `true`;
    - widget и golden S8: шаги с `wait` и `condition` и «Пришёл ответ», плашка «план устарел», старый план без `wait` и `condition`, архив (без плашки и кнопки), S8-wait. Обновить прежние снимки S8.

### Фаза 5 — S5 `modules/situation` и S3 `modules/cases`
34. `presentation/situation_args.dart`: `showsHints` (по умолчанию `true`) в `pending` и `existing`. `false` — без чипсов, только поле. При `true` в ветке «Возбуждено» скрыть `SituationHint.notInitiated` и `proceedingsClosed`: список видимых чипс — функция в `domain/` от флага, порядок и нумерация в `message` прежние (D49). Передают флаг:
    - анкета (п. 23);
    - S8 — по `facts.enforcement.status` в `PlanScreenData`;
    - S3 и S2 — по фактам дела (`case_hub_router`, `cases_router`).
    Реализации роутеров — в `navigation`.
35. S3 (`domain/fact_sections.dart`, `presentation/hub/case_hub_view.dart`): новые поля в «Производство и долг» через `FactRow` с подписями из ARB; `FactSectionKind.submissions` не показывается при `notOpened` и `closed`.
36. Тесты: S5 golden без чипсов и с урезанным набором, блок S5 — `message` без скрытых чипс; `FactSections` по веткам, golden S3 с новыми полями.

### Фаза 6 — моки `mockoon/`
37. `alimentgo_mock.json`:
    - ходы `mock-ready-steps` (документ → `wait` с `deadline` → шаг с `condition.depends_on_step` и документом жалобы), `mock-not-opened-wait` (`wait` с `from: writ_received`), `mock-not-opened-expired` (жалоба), `mock-closed`;
    - сценарии `POST /turns` по подстроке `message` (как существующие);
    - план `plan-stale` и `GET /plan` — в новом виде с `wait` и `condition`;
    - фикстуры дел с новыми полями `enforcement` для S3.
    Описание сценариев — в `mockoon/docs` (файл с описанием моков).

## Затрагиваемые модули и файлы
- `docs/api/openapi.yaml`, `docs/decisions.md`, `docs/open-questions.md`, `docs/architecture.md`, `docs/design-documentation.md`, `CLAUDE.md`.
- `modules/alimony_core`: `models/enforcement.dart`, `models/enums/` (новые `closed_reason.dart`, `writ_lost.dart`; `deadline_from.dart`), `domain/deadline_resolver.dart`, новый `domain/writ_initiation_deadline.dart`, `alimony_core.dart`, тесты.
- `modules/intake`: `domain/entities/intake_step.dart`, новый `intake_route.dart`, `enforcement_draft.dart`, `intake_draft.dart`; новый `domain/usecases/save_intake_status_use_case.dart`; `data/repository/intake_draft_repository_impl.dart`; `data/mapper/facts_patch_mapper.dart`; `data/service/intake_sync_service_impl.dart`, `intake_links_impl.dart`; новый `presentation/status/`; `presentation/enforcement/*` (+ `widgets/`); `presentation/flow/*`; `presentation/shared/intake_dialogs.dart`; `router/intake_flow_router.dart`; `di/intake_di_module.dart`; тесты.
- `modules/plan`: `domain/plan_grouping.dart`, `domain/entities/plan_screen_data.dart` (+ `plan_reply_target.dart`), `presentation/plan_view.dart`, `presentation/bloc/*`, `router/plan_router.dart`, тесты и фикстуры (`test/support/plan_fixture.dart`).
- `modules/ui_kit`: `cards/step_card.dart`, `lists/condition_row.dart`, `gallery.dart`, golden-снимки.
- `modules/situation`: `presentation/situation_args.dart`, `presentation/situation_view.dart`, `bloc/`, `domain/`.
- `modules/cases`: `domain/fact_sections.dart`, `presentation/hub/case_hub_view.dart`, `router/case_hub_router.dart`, `router/cases_router.dart`.
- `modules/navigation`: `router_impls/plan_router_impl` (`editSubmission`, `showsHints`), `intake_flow_router_impl.dart`, роутеры S3 и S2.
- `packages/common_base`: ARB.
- `mockoon/alimentgo_mock.json`, `mockoon/docs`.

## Вне scope
- Спецблоки из документа 30.10 — отдельные задачи.
- Правила клиента для веток «Не возбуждено» и «Окончено» в `rules/` — followup вместе со спецблоками.
- Бэкенд: `Pseudonymizer.compact` с `writ_initiation_*` и [ФОРМАТ] в `PromptBuilder` — только описание в `architecture.md`.
- Харнесс и прогоны против живой модели — `harness/` нет, ключа нет (Q1).
- Чистка готовых дел с S4.6 и подачами без правки анкеты.
- Чипсы S5 для «Не возбуждено» и «Окончено» — до ответа клиента (Q55).
- `contract_version` и `appContractVersion` — по D44.
- Подтверждение схемы бэкендом (`x-status: confirmed`).

## Риски и запасные варианты
- **Модель не разбивает ожидание и ветки на отдельные шаги.** S8 обязан рисовать старый план как нумерованный список без бейджей и плашек — это проверяет golden-снимок. Проверка моделью — после ключа (Q1) и харнесса.
- **Сужение `completedSteps` ломает инвариант «только объединять».** Узкое место — один use case и режим записи, покрытые тестом. Обычное сохранение шага не меняется.
- **Миграция старых черновиков:** черновик до AG-0034 стоит на шаге вне маршрута, у него нет `status` в `completedSteps`. Покрыто тестами `resumeStep`. Запасной вариант — открыть такой черновик на шаге статуса.
- **Номер шага для S2 и бэкенда сдвигается на +1** из-за шага статуса: старые черновики на сервере покажут «шаг N» на единицу меньше. Принимаем: реальных данных нет, только моки.
- **Mockoon статичный:** после PUT подачи с отпиской план сам не становится `stale`. Цепочку «отписка → плашка» на устройстве смотрим на деле `plan-stale`, логику покрывает тест блока.
- **«Скачать все» без условных шагов:** если модель поставит базовый документ шагу с `condition`, он выпадет из архива. Скачать его можно по одному. Риск — в D73.
- **Форма S4.4 разрастается.** Разбиение на секции обязательно, иначе файл уйдёт за 700 строк.
- **Тексты без источника** — черновики под Q55. Правки клиента меняют только ARB.

## Критерии готовности
- `fvm dart run melos run analyze` чист, `fvm dart run melos run test` зелёный. Падающие goldens auth и ui_kit, не связанные с задачей, — дрейф рендеринга, их не трогаем; новые и изменённые снимки этой задачи зелёные.
- Анкета: шаг 1 — статус. «Шаг N из M»: M = 7 в «Возбуждено», 5 в «Не возбуждено» и «Окончено». В новых ветках нет S4.6 и подач, после S4.4 — S5 без чипсов. Смена статуса в заполненной анкете спрашивает подтверждение; после «да» патч стирает S4.6 и подачи (`null` / `[]`), после «отмены» ничего не меняется. Старый черновик со статусом открывается на прежнем шаге, без статуса — на шаге 1.
- Ядро: `DeadlineResolver` считает 6 р.д. от `writ_received_at`, `WritInitiationDeadline` покрыта тестами, незнакомые enum → `unknown`.
- S8: шаги 1…N без групп, `wait` с бейджем, условный шаг с плашкой, документами и «Пришёл ответ» (подача есть → правка S4.5b, нет → S9). После возврата план перечитывается, `stale` → плашка с «Обновить план» → S5. Подсказка о способе подачи и «Мои подачи» внизу. «Скачать все» без документов условных шагов. В архиве нет плашки и «Пришёл ответ». Старый план без `wait` и `condition` рисуется без падения.
- S3: новые поля в «Производство и долг», без «Прошлых подач» в ветках без подач.
- У каждого нового состояния S4, S5, S8 и S3 есть widget- или golden-тест.
- На устройстве против Mockoon пройдено:
  - три ветки анкеты и смена статуса;
  - S8 по `mock-ready-steps` и `plan-stale`;
  - S8-wait по `mock-not-opened-wait`;
  - жалобы по `mock-not-opened-expired`.
- Docs обновлены (D73, Q37 закрыт, Q55 дополнен, architecture §6, §7.2, §7.3, §7.8, design-documentation, `CLAUDE.md`). Контракт — отдельным коммитом `[AG-0034] contract: …`.
