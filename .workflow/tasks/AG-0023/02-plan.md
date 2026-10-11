# План реализации — AG-0023

## Подход

Экран «Мои подачи» — новый модуль `modules/submissions`. Форма S4.5b и каталог S4.5a остаются в `intake`: при переносе
анкете понадобились бы типы формы (`SubmissionFormArgs` / `SubmissionFormResult`) — зависимость фичи от фичи. У формы
появляются источники «Мои подачи — новая» (`source=subs`) и «Мои подачи — правка» (S4.5b-edit); источники внутри формы —
sealed-тип, а не набор nullable-полей.

Сроки и состояния подач — только из `Case.submission_tracks` бэкенда. Клиент считает лишь подпись формы до сохранения
(из плана — по `Deadline` шага; в правке — по треку, пока поля срока не менялись).

Выход `exit_in_plan` открывает S9 с контекстом шага: «Мои подачи» получает `turnId` (с S8 — напрямую, с S9 — через
`DocumentRoute`) и грузит ход параллельно с делом; ошибка хода список не роняет — выход тогда открывается как «не в плане».
Выход «не в плане» — S9 в варианте «из каталога»: шапка — название дела, срок — `response_term`, без «Отметить».

Контракт — по D44: `contract/` нет, поэтому без `contract_version`; схема правится на месте, запись `D63`, отдельный
коммит `contract:` (как D61, D62). Формулировка «новая `contract_version`» в анализе с D44 расходится — правим по D44.

Работа — двумя PR: **A** — контракт, данные, правка и удаление в форме, почта без вручения, моки; **B** — карточка, экран,
входы с S8 и S9, S9 «из каталога», тексты, документация.

Альтернативы:
- **Перенос формы и S4.5a в `modules/submissions`** (followups §17) — анкета стала бы зависеть от фичи `submissions`;
  выносить общие типы в доменный модуль ради этого — шум. Отвергнуто.
- **Индекс «шаблон → шаг» с S8 в аргументах роута** — S9-submitted пришлось бы тащить его через `DocumentTarget`.
  `turnId` проще.
- **Расширить плановые `DeadlineKind` / `DeadlineFrom` значениями `none` / `decision`** — правка енамов плана ради HTTP-поля.
  У треков свои енамы.

Решения, принятые в обсуждении:
- даты сроков в **шагах** S8 остаются на `DeadlineResolver` (D54) — сведение с треками в followups;
- баннер `stale` на S8 — followups (текста нет); `stale` ставит сервер;
- форма из «Мои подачи» (новая) — без подписи срока; в правке строки §6.1 «Жалобу — до D» — из трека, если ответ и его дата
  не менялись;
- «Отметить» на S9 «из каталога» нет — отметка через «Отметить подачу» на экране;
- почтой без вручения — во всех источниках формы, включая анкету;
- в форме «Мои подачи — новая» блок ответа есть, как в анкете;
- любой `404` на `PUT` / `DELETE` — `SubmissionGoneFailure`: «нет подачи» и «нет дела» по контракту неразличимы.

## Шаги

### PR A

1. **Контракт — `docs/api/openapi.yaml` + D63.** Отдельный коммит `[AG-0023] contract: submissions[].id, submission_tracks, update/delete`.
   - `Facts.submissions.items.id`: `string`, `uuid`, `x-pii: false`, ставит сервер, в запросах необязателен; в `addSubmission`
     тело с `id` — игнорируется.
   - `patchCaseFacts`: элемент `submissions[]` с `id` сохраняет его, без `id` — сервер присваивает новый.
   - `delivered_at` у почты может быть `null` во всех источниках — поправить описание поля и `422` у `addSubmission`.
   - Проверить, что `updateSubmission`, `deleteSubmission`, `SubmissionTrack`, `Case.submission_tracks`, `SubmissionId`
     в working tree — `proposed` и согласованы с этим.
   - `docs/decisions.md` — D63: пересмотр D62 (почта без вручения, сроки с бэкенда, клиентский расчёт — только подпись формы);
     уточнение D14 (`stale` при смене ответа на `formal_reply` / `refusal` и при удалении подачи с `exit_in_plan`);
     S9 «из каталога»; `id` подачи; без `contract_version` по D44. Отвергнутое — из «Альтернатив». Сноска в D14, D62.

2. **`alimony_core`.**
   - `Submission.id` — `String?`, `@JsonKey(includeIfNull: false)`, в `props`; комментарий: ставит сервер, в модель не уходит
     (когда появится `Pseudonymizer.compact`, `id` туда не попадает).
   - `DeadlineResolver.dueAfterDelivery`: и `working_days`, и `calendar_days` от `delivery` (тексты §6.1 появились, Q24);
     `from: refusal` и `unknown` — `null`.
   - Тесты: JSON с `id` и без (ключа нет), чтение старого JSON без `id`; `dueAfterDelivery` для суток.

3. **`case_data`.**
   - `domain/entities/submission_track.dart`: `SubmissionTrack` (`submissionId`, `state`, `deadlineKind`, `deadlineFrom?`,
     `deadlineTotal?`, `elapsed?`, `dueAt?`, `exitTemplateId?`, `exitInPlan`) и енамы `SubmissionTrackState`
     (9 значений + `unknown`), `TrackDeadlineKind` (`working_days`, `calendar_days`, `none`, `unknown`),
     `TrackDeadlineFrom` (`delivery`, `refusal`, `decision`, `unknown`), `@JsonValue`.
   - `data/dto/submission_track_response.dart` + маппер; `CaseResponse.submissionTracks` с `defaultValue: []`;
     `CaseMapper` переносит.
   - `Case.submissionTracks`, `Case.trackOf(String? submissionId)`.
   - `CaseUrls.submission(caseId, submissionId)`; `CasesRemoteDataSource.updateSubmission` (`PUT`, тело — `Submission.toJson()`,
     `200` → `CaseResponse`) и `deleteSubmission` (`DELETE`, `200` → `CaseResponse`).
   - `CaseRepository.updateSubmission({caseId, submissionId, submission}) → Future<Case>`,
     `deleteSubmission({caseId, submissionId}) → Future<Case>`: любой `404` → новый `SubmissionGoneFailure`,
     `422` → `toFieldValidationFailure()` (как у `addSubmission`).
   - `domain/submission_tracks_summary.dart` — чистый: вкладка по `state` (`waiting`, `check`, `overdue`, `in_transit`,
     `appeal` — «Активные»; `closed`, `reply`, `fulfilled` — «С ответом»; `sent` и `unknown` — только «Все»), счётчики,
     `overdueCount`, `waitingCount`, ближайший срок (`due_at` у `waiting` / `check` / `appeal`) и его вид (ответ / жалоба).
     Пригодится S8, экрану и позже S3.
   - Экспорт из `case_data.dart`.
   - Тесты: маппинг треков (незнакомые значения → `unknown`, нет поля → `[]`); `PUT` / `DELETE`: `200`, `404`,
     `422` с `field_messages` и без, прочий `ServerFailure` пробрасывается; summary: приоритет подписи, пусто, только `sent`,
     ближайший — жалоба.

4. **`intake` — форма S4.5b.**
   - `SubmissionFormArgs`: внутри sealed `SubmissionFormSource` — `IntakeCreate(item)`, `IntakeEdit(submission, item?)`,
     `FromPlan(item, SubmissionPlanContext)`, `CaseCreate(item, caseId)`, `CaseEdit(caseId, submission с id, item?, track?, focus)`;
     `focus`: `none | response | deliveredAt`. Существующие конструкторы сохраняют сигнатуры, добавляются
     `SubmissionFormArgs.fromCase` и `SubmissionFormArgs.editInCase`.
   - `SubmissionForm`: почтой без вручения — валидно во всех источниках (убрать `deliveredAtMissing`), «вручение раньше
     отправки» остаётся; «не раньше дня плана» — только `FromPlan`; блок ответа — всё, кроме `FromPlan`.
   - `SubmissionFormBloc`:
     - сохранение: `CaseCreate` → `AddSubmissionUseCase`; `CaseEdit` → `UpdateSubmissionUseCase`; ветки ошибок — как D62
       (`422` у полей или тост, сеть / `5xx` — тост с «Повторить», `401` и отмена — снять загрузку);
     - удаление в `CaseEdit`: подтверждение → `DeleteSubmissionUseCase` с загрузкой;
     - `CaseNotFoundFailure` → `SubmissionCaseGone`, `SubmissionGoneFailure` → `SubmissionGone`;
     - подпись срока: `FromPlan` — `DeadlineResolver.dueAfterDelivery` с видом (рабочие дни / сутки); `CaseEdit` — из трека
       (`due_at`; для `deadline_from: refusal | decision` — под «Дата ответа»), пока поля, от которых он зависит, не менялись;
       `CaseCreate` и анкета — без подписи.
   - Новые итоги `SubmissionFormResult`: `SubmissionUpdated(Case)`, `SubmissionRemoved(Case)`, `SubmissionGone()`;
     `SubmissionAdded` и `SubmissionCaseGone` — повторно.
   - `SubmissionFormRouter.confirmDelete`: + дата подачи и флаг «был выход в плане» — текст §6 с добавкой про жалобу.
   - Вид: `focus: response` — блок ответа раскрыт и в видимой области; `focus: deliveredAt` — фокус на поле; шапка правки — по макету S4.5b-edit.
   - `domain/usecases`: `UpdateSubmissionUseCase`, `DeleteSubmissionUseCase`; регистрация в `SubmissionFormDiModule`.
   - Экспорт из `intake.dart`.
   - Тесты: `SubmissionForm` (почта без вручения во всех источниках, правило дня плана только в `FromPlan`); `blocTest` —
     все источники, сохранение и удаление со всеми ветками, подписи срока (из шага, из трека, сброс при правке поля);
     widget-тесты `CaseEdit`: обычный, раскрытый ответ, фокус на вручении, загрузка удаления.

5. **Mockoon (`mockoon/alimentgo_mock.json`).**
   - Все подачи в фикстурах — с `id`; `getCase` и прочие ответы `Case` — с `submission_tracks`.
   - `getCase` по `case_id`: `subs-all` — все 9 состояний + незнакомое; `subs-sent` — только `sent`; `subs-none` — подач нет;
     `gone` — `404`; запасной `500` — как сейчас.
   - `PUT …/submissions/:submission_id`: `200` — дело; при `response` `formal_reply` / `refusal` — `plan_status: stale`
     и трек `closed` / `appeal`; `submission_id = gone` — `404`; `delivered_at = 2000-01-01` — `422` с `field_messages`.
   - `DELETE`: `200` — дело без подачи; `gone` — `404`.
   - `addSubmission` почтой без `delivered_at` — трек `in_transit`.
   - Маркеры описать в `mockoon/docs/install.md`.

6. **Документы PR A:** `docs/open-questions.md` — Q24 закрыть (тексты §6.1); `docs/followups.md` §17 — почта без вручения ✅.

### PR B

7. **`ui_kit` — `SubmissionCard`** (`cards/submission_card.dart`), геометрия SPEC §3.3.
   - Кит без домена, слоты: `title`, `subtitle`, `status` (`WaitBadge(label)` или пилюля `StatusPill` с тоном: error —
     `deadEnd`, success — `done`, neutral — `inProgress`; новых тонов нет), `progress` (`double?`, `StepProgress`),
     `metaStart`, `metaEnd` (+ признак error), `note`, `errorBorder`, `exit` (текст, «Открыть», `onTap`), `primaryAction`,
     `linkAction`, `onTap`. Тач-зоны ≥ 48.
   - `SubmissionCard.skeleton()` — для загрузки.
   - Галерея (`gallery/sections/patterns_section.dart`) — все кадры `#card`.
   - Golden (светлая тема): каждое состояние, 360 ширина, удвоенное название, скелетон.

8. **`modules/submissions`** — новый модуль (pubspec workspace, melos, `analysis_options`).
   - `domain`:
     - `SubmissionsTarget(caseId, turnId?)`;
     - `LoadSubmissionsUseCase`: `getCase` и `getTurn` параллельно (ошибка хода не фатальна, план — только из `ready`),
       затем `CatalogRepository.get(ensureIds)` по `template_id` подач и `exit_template_id`; дело и ход запоминаются,
       «Повторить» добирает недостающее (как `LoadPlanUseCase`);
     - `SubmissionsBuilder` (чистый): элементы — подача + трек (`trackOf`; трека нет — `unknown`) + названия + контекст
       шага выхода; вкладки и счётчики через `SubmissionTracksSummary`; сортировки SPEC §2; вкладка по умолчанию
       («Активные», при нуле — «С ответом»);
     - итоги для роутера — свои типы (`SubmissionsFormOutcome`: изменено с `Case` / удалено с `Case` / подачи нет / дела нет),
       типов `intake` в модуле нет.
   - `presentation`:
     - `SubmissionsBloc`: состояния загрузка / нет подач / список / ошибка (`offline`, `server`, `notFound`); события —
       старт, вкладка, «Повторить», карточка, выход, «Ответ пришёл», «Добавить дату вручения», «Отметить подачу»,
       итог формы, возврат с S9;
     - итог формы — пересборка из пришедшего `Case` без `getCase`; удаление — тост «Подача удалена»; `SubmissionGone` —
       тост и перечитать; `CaseGone` — состояние `404`; флаг `changed` — наружу при «Назад»;
     - маппер трек → слоты карточки: тексты SPEC §3 / §6, ОТКАЗ / ОПРЕДЕЛЕНИЕ по `refusal_kind`, у `closed` с истёкшим сроком —
       «Срок жалобы истёк D», выход «не в плане» — без «Документ добавлен в план.», сутки — `rowTitle`; `unknown` — без статуса;
     - вид: `ScreenHeader back` «Мои подачи» · название дела, `SegmentedTabs` со счётчиками, список, `StickyActionBar`
       «Отметить подачу» `primaryGlow`; состояния §2.1 (без «нет сети, есть кэш»).
   - `router/submissions_router.dart`: `openExit(context, {templateId, step?, planCreatedAt?, turnId?}) → Future<bool>`,
     `addSubmission(context, {caseId}) → Future<SubmissionsFormOutcome?>`, `editSubmission(context, {…, focus})`,
     `back(context, {changed})`, `toCases(context)`.
   - `di/submissions_di_module.dart`.
   - Тесты: builder (сортировки всех вкладок, вкладка по умолчанию, только `sent`, подача без трека); маппер слотов
     по всем состояниям; `blocTest` — все ветки; widget-тесты — каждое состояние §2.1 и пустые вкладки.

9. **`plan` — строка входа на S8.**
   - `PlanScreenData.submissionsEntry` (`SubmissionsEntry?`): из `SubmissionTracksSummary`, только у `ready` и при наличии
     подач; при `stop` не строится.
   - Вид: строка над шагами, подпись по приоритету SPEC §1 («Срок ответа вышел · N подач» — тон error; «N ждут ответа ·
     ближайший D» / «жалоба до D»).
   - `PlanRouter.openSubmissions(context) → Future<bool>`; `true` — тихое перечитывание плана (D61). `PlanRouterImpl`
     получает `turnId`; `openDocument` передаёт `turnId` в S9.
   - Тесты: построение строки (все подписи, `stop`, нет подач, только `sent`); widget-тест строки.

10. **`documents` — S9.**
    - `DocumentTarget`: `turnId?`, признак варианта «из каталога» (без шага и дня плана).
    - Вариант «из каталога»: шапка — название дела из загруженного `Case`, «Срок ответа» — `passport.responseTerm`,
      плашки «Отметить» нет, нет шаблона — S9-wait.
    - S9-submitted: «Ответ до» — `case.trackOf(submission.id)?.dueAt`, клиентский расчёт в `DocumentBloc` уходит;
      плашка «Мои подачи» · «Открыть» → `DocumentRouter.openSubmissions` (по `true` — `changed`); «Скачать .docx» `secondary` — проверить.
    - Тост отметки — `ToastTone.success`; текст §6.1 по `deadline_kind` трека новой подачи (подача, `id` которой не было
      до записи): рабочие дни / сутки / `none`.
    - Плашка «Отметить» на S9-ready — текст §6.1 по виду `Deadline` шага (рабочие дни, сутки, без срока).
    - Тесты: `LoadDocumentUseCase` и вид «из каталога»; «Ответ до» из трека и без трека; тост трёх видов; плашка с сутками;
      переход в «Мои подачи».

11. **`navigation`.**
    - `SubmissionsScreenWrapper` + `SubmissionsRoute(caseId, turnId?)`, `SubmissionsRouterImpl`:
      выход `exit_in_plan` — `DocumentRoute` со шагом, иначе — вариант «из каталога»; «Назад» — `pop<bool>`;
      «Отметить подачу» — S4.5a → S4.5b `CaseCreate` (новая реализация `DocumentPickerRouter` по образцу
      `NewSubmissionDocumentPickerRouterImpl`); карточка — S4.5b `CaseEdit`; маппинг `SubmissionFormResult` → `SubmissionsFormOutcome`;
      `toCases` — смена стека на список дел.
    - `PlanRouterImpl.openSubmissions`, `DocumentRouterImpl.openSubmissions`, `turnId` в `DocumentRoute` / `PlanScreenWrapper`.
    - Регенерация `*.gr.dart`.

12. **ARB (`packages/common_base/lib/localization/app_ru.arb`).** Тексты SPEC §6 и §6.1; вкладки со счётчиками; пилюли;
    мета карточки с плюралами («N из M рабочих дней / суток», «ответ до D», «решение до D», «жалобу — до D»); подписи строки
    входа с плюралами; диалог удаления; тост «Подача удалена»; плашка «Мои подачи». Госуслуг и обещаний результата нет.

13. **Документация.**
    - `docs/design-documentation.md`: экран «Мои подачи» и его состояния, S4.5b-edit, S9 «из каталога», строка на S8, S9-submitted.
    - `docs/design.md`: `SubmissionCard`; правило 4 — пара `secondary` без `primaryGlow`, когда главное действие выполнено; тон тоста.
    - `docs/open-questions.md`: Q23 закрыть; вопросы клиенту из `docs/questions-client.md` — ⏳ (таблица сроков, данные по
      каталогу, жалоба прокурору по 157 УК, напоминания).
    - `docs/followups.md`: новый раздел AG-0023 — баннер `stale` на S8, сроки шагов S8 против треков, строка на S3, кэш дела,
      `extended`, `batch_id` и отметка комплекса, «Отметить» на S9 «из каталога», группа «Из плана» в S4.5a,
      идемпотентность `addSubmission`; §17 — модуль `submissions` (экран вынесен, форма осталась в `intake` — почему).
    - `CLAUDE.md`: строка об AG-0023 и `modules/submissions` в структуре.

## Затрагиваемые модули и файлы
- `docs/api/openapi.yaml`, `docs/decisions.md` (D63), `docs/design-documentation.md`, `docs/design.md`,
  `docs/open-questions.md`, `docs/followups.md`, `CLAUDE.md`
- `modules/alimony_core`: `models/submission.dart`, `domain/deadline_resolver.dart`
- `modules/case_data`: `domain/entities/case.dart`, `submission_track.dart`, `domain/submission_tracks_summary.dart`,
  `domain/failures/submission_gone_failure.dart`, `domain/repository_interfaces/case_repository.dart`,
  `data/dto/case_response.dart`, `submission_track_response.dart`, `data/mapper/case_mapper.dart`, `data/case_urls.dart`,
  `data/data_source/cases_remote_data_source.dart`, `data/repository/case_repository_impl.dart`
- `modules/intake`: `presentation/submission_form/*`, `domain/usecases/{update,delete}_submission_use_case.dart`,
  `di/submission_form_di_module.dart`, `router/submission_form_router.dart`, `intake.dart`
- `modules/submissions` — новый
- `modules/plan`: `domain/entities/plan_screen_data.dart`, `domain/plan_grouping.dart` / `load_plan_use_case.dart`,
  `presentation/plan_view.dart`, `presentation/bloc/*`, `router/plan_router.dart`
- `modules/documents`: `domain/entities/document_target.dart`, `domain/usecases/load_document_use_case.dart`,
  `presentation/bloc/*`, `presentation/document_view.dart`, `router/document_router.dart`
- `modules/ui_kit`: `cards/submission_card.dart`, галерея, golden
- `modules/navigation`: `routes/app_router.dart`, `screen_wrappers/`, `router_impls/`
- `packages/common_base/lib/localization/app_ru.arb`
- `mockoon/alimentgo_mock.json`, `mockoon/docs/install.md`

## Вне scope
- Перестройка плана по ответу; продление проверки по 157 УК (`extended`, ответ «Срок проверки продлили»).
- `batch_id` и отметка комплекса одной формой.
- Кэш дела офлайн и состояние «нет сети, есть кэш».
- Строка «Мои подачи» на S3; группа «Из плана» в S4.5a; напоминания.
- Баннер `stale` на S8; перевод дат сроков в шагах S8 на треки.
- «Отметить» на S9 «из каталога».
- Перенос формы S4.5b и каталога S4.5a в `modules/submissions`.

## Риски и запасные варианты
- **Сроки 🔒 не подтверждены клиентом** — моки по таблице дизайнера. Изменения ответа клиента ложатся на маппер карточки
  и ARB; домен и данные не меняются (состояние считает сервер).
- **Две логики сроков** — шаги S8 (`DeadlineResolver`, D54) и треки бэкенда могут разойтись. Followups; при заметном
  расхождении на прогоне — подставлять в шаг `due_at` трека подачи `submission_template_id`.
- **Анкета затирает `id`** — черновик пишет `submissions` целиком; старый черновик без `id` — сервер присвоит новые, правка
  с экрана по старому `id` даст `404` → тост и перечитать. Followups §17.
- **После «Отписки» S8 не показывает, что план устарел** — баннер отложен; человек видит выход на карточке.
- **Mockoon без состояния** — `PUT` / `DELETE` отдают заготовки по маркерам, а не реальный список; сценарии проверяются
  по маркерам из `install.md`.
- **`404` без кода** — «нет подачи» и «нет дела» обрабатываются одинаково (тост, назад, перечитать); если бэкенд введёт
  `submission_not_found`, разделим в репозитории.
- **`SegmentedTabs` на 360 со счётчиками** — `Wrap` может перенести сегмент; проверить golden экрана, при переносе —
  короче подписи по согласованию с дизайнером.

## Критерии готовности
- Сценарии и edge cases из `01-analysis.md` проходят на Mockoon; чек-лист SPEC §9 закрыт, кроме строки на S3.
- `SubmissionCard` — golden на каждое состояние, 360 и длинное название; widget-тесты на каждое состояние экрана §2.1,
  пустые вкладки, формы `CaseEdit`, S9 «из каталога», строку на S8; unit — summary, builder, маппер слотов, репозиторий.
- `fvm dart run melos run analyze` и `fvm dart run melos run test` зелёные (кроме известных дрейфующих goldens auth).
- D63, `openapi.yaml`, доки, followups и `CLAUDE.md` синхронизированы; изменение контракта — отдельным коммитом `contract:`.
- Тач-зоны ≥ 48, только токены (`analyze:ui`), строки — ARB, Госуслуг нет.
