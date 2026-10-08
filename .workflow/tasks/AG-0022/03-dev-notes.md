# Заметки разработки — AG-0022

## Что сделано
- **Шаг 1, `alimony_core`.** Новый `PlanSubmissions` (`domain/plan_submissions.dart`). Метод `latest` выбирает последнюю подачу по `submitted_at`, при равенстве — последнюю в списке. Метод `latestSince` — то же, но только подачи не раньше местного **дня** `Plan.created_at`. В `DeadlineResolver` добавлен `dueAfterDelivery(Deadline, deliveredAt)`: дата считается только для `working_days` + `from: delivery`, иначе `null`. Unit-тесты:
  - граница дня и `created_at` в UTC;
  - чужой `template_id`, несколько подач, одна дата;
  - `dueAfterDelivery` для `working_days`, `calendar_days`, `refusal`, `unknown` и даты вне календаря.
- **Шаг 2, `case_data`.** Добавлены `CaseUrls.submissions`, `CasesRemoteDataSource.addSubmission` (`POST`, тело — `Submission.toJson()`) и `CaseRepository.addSubmission`. Ошибки: `404` → `CaseNotFoundFailure`, `422` → `FieldValidationFailure`, остальное пробрасывается как пришло. В том же коммите — `addSubmission` в `docs/api/openapi.yaml` (`proposed`).
- **Шаг 3, `intake`.** Форма S4.5b получила режим плана.
  - Аргументы и итоги: `SubmissionFormArgs.fromPlan`, `SubmissionPlanContext` (`caseId`, шаг, `deadline`), новые итоги `SubmissionAdded(Case)` и `SubmissionCaseGone`.
  - `SubmissionForm.fromArgs(args, today:)`: из плана — «Лично», дата подачи сегодня, `asksResponse: false`. Геттер `deliveredOn` — дата, от которой идёт срок.
  - `AddSubmissionUseCase`.
  - `SubmissionFormBloc`:
    - сохранение — отдельный `on<>` с `droppable()`;
    - срок ответа пересчитывается при смене даты и канала;
    - `422` по путям `submitted_at` / `delivered_at` — ошибка у поля, без пути формы — тост без повтора;
    - `404` → `SubmissionCaseGone`, `401` и отмена запроса — только снять загрузку, прочее — тост с «Повторить»;
    - во время сохранения правки и «назад» игнорируются.
  - Вид:
    - шапка «Отметить подачу» · «Шаг N · …»;
    - карточка документа без «Изменить», с подписью «Из плана · шаг N»;
    - блока ответа нет, под датой подпись срока;
    - кнопка в загрузке, поля выключены, `PopScope`.
  - DI: свой `SubmissionFormDiModule`, регистрация блока формы ушла из `IntakeDiModule`.
- **Шаг 4, `documents`.**
  - `DocumentTarget` получил `deadline` и `planCreatedAt`.
  - В `DocumentOutcome` добавлен `item`, в `DocumentRendered` — `submission` (по `latestSince`).
  - `MarkSubmissionOutcome` (`SubmissionMarked` / `SubmissionMarkCaseGone`) и `DocumentRouter.markSubmission`.
  - Блок: `DocumentMarkTapped` действует только в ready. `DocumentMarkFinished` ставит подачу, `changed: true` и показывает тост. «Дела нет» → `loadError` без повтора.
  - Вид: плашка «Отметить» с числом дней или без; S9-submitted — пилюля «ПОДАНО ДД.ММ.ГГГГ», «Подано», «Ответ до», «Отметить ещё раз».
- **Шаг 5, `ui_kit`.** `DocRow.submitted` — пилюля `done` с `check_circle`. Образцы в галерее, golden `plan_step_cards` и снимки паттернов.
- **Шаг 6, `plan`.**
  - Статус `PlanDocumentStatus.submitted`: важнее `missing`, слабее `noTemplate`.
  - Поданный документ попадает в `DownloadBundle.ready`.
  - Срок шага и `createdAt` идут по цепочке `PlanBloc` → `PlanOpenDocumentCommand` → `PlanRouter.openDocument`.
  - Строка поданного документа — `DocRow.submitted`.
- **Шаг 7, `navigation`.** В аргументах `DocumentRoute` — `deadline` и `planCreatedAt`. `DocumentRouterImpl.markSubmission` открывает `SubmissionFormRoute` с `fromPlan` и переводит итог формы в типы `documents`. `app_router.gr.dart` перегенерирован. `alimony_core` перенесён из `dev_dependencies` в `dependencies`.
- **Шаг 8, ARB.** Тексты формы из плана, S9 (плашка, пилюля, строки паспорта, ссылка, тосты) и S8 (`planDocSubmitted`). Тексты без макета помечены ⏳ Q24.
- **Шаг 9, Mockoon.** Новый `POST api/v1/cases/:case_id/submissions`:
  - `201` — дело с подачей; подача запоминается в глобальной переменной `marked_submission_{case_id}`;
  - `422` с `field_messages` при `delivered_at` = 2000-01-01;
  - `422` без них при `submitted_at` = 2000-01-01;
  - `404` для `gone`;
  - `401` и `500` — флажком «по умолчанию».

  `GET` дела дописывает запомненную подачу. Проверено живым `@mockoon/cli@9.9.0`.
- **Шаг 10, docs.** D62 и сноска в D14; строки S4.5b, S8 и S9 в `design-documentation.md`; `DocRow` и `DateField` в `design.md`; Q23, Q24 (п. 9); followups §17, пункт §16 закрыт; `CLAUDE.md`.

## Отклонения от плана
| Пункт плана | Что сделано вместо | Почему |
|---|---|---|
| Шаг 1: `latestSince` рядом с `_latestSubmission` резолвера | `PlanSubmissions.latest(…, since:)`; `DeadlineResolver` берёт его вместо своего `_latestSubmission` | Одно правило «последней подачи» вместо двух копий |
| Шаг 4: «Поделиться» и «Скачать .docx» на S9-submitted — `secondary` | «Скачать .docx» осталась `primaryGlow` | Главное действие `StickyActionBar` — только `primaryGlow` (кит, правило 4, assert). Вопрос в Q24 (9) |
| Тост «Подача отмечена» — тон `success`, как в макете | `neutral` с `check_circle`; тосты формы — тоже `neutral` | `design.md`: в alimentgo только `neutral` |
| Шаг 6: в `PlanDocumentItem` поле `submittedAt` | Не добавлено | Пилюле S8 дата не нужна |
| Шаг 6: срок и `createdAt` передаёт только `PlanRouter.openDocument` | Добавлены также в `PlanOpenDocumentCommand` и `PlanBloc._openDocument` | S9 открывается через команду блока, а не напрямую |
| Шаг 3: шапка без шага — без подзаголовка | «Документ плана», как у S9 | `ScreenHeader` с «назад» требует подзаголовок (assert) |
| Шаг 3: в форме из плана секция «Как подавали» | «Как подали» | Так в макете (кадр `mark-s9`) |
| Шаг 3: поля `enabled: false` | `DateField.enabled` и `DocRow(caption:)` — новое в ките; вкладки канала — `IgnorePointer` | У `DateField` не было выключенного состояния, у `DocRow` — подписи |
| Шаг 4: «Ответ до» — дополнительная строка паспорта | Подана и срок посчитан — «Подано» + «Ответ до» вместо «Срок ответа»; срок не посчитан — «Срок ответа» как был | Два бейджа срока подряд дублируют друг друга; кадр `#mkafter` строки «Срок ответа» не показывает |

## Ключевые решения
- **ПОДАНО — по дню, а не по моменту плана.** `submitted_at` — дата без времени, `created_at` — момент времени. Сравниваются местные даты, иначе подача «сегодня» оказалась бы раньше сегодняшнего плана.
- **Подача после отметки без дня плана.** Если `planCreatedAt == null` (S9 открыт не с S8), берётся `PlanSubmissions.latest`: подачу только что записали. При открытии S9 без дня плана ПОДАНО нет — так в плане.
- **`422` лично по `delivered_at` ставит ошибку у даты подачи.** Лично `delivered_at = submitted_at`, отдельного поля вручения нет. Тексты сервера живут в `rejectedTexts`, пока у поля стоит `IntakeError.rejected`.
- **«Назад» с формы — событие блока**, а не прямой вызов роутера: во время сохранения его глушит блок, а системную «назад» — `PopScope(canPop: !isSaving)`.
- **Начальный `dueDate` считается в инициализаторе блока** (`_initialState`), без `emit` в конструкторе.
- **Типы `intake` в `documents` не попадают:** перевод `SubmissionFormResult` → `MarkSubmissionOutcome` — в `DocumentRouterImpl`. Название `SubmissionMarkCaseGone`, а не `SubmissionCaseGone`, чтобы не конфликтовать с `intake` в модуле навигации.
- **`DocumentState.toString` не печатает дат подачи**, только `submitted: bool`.

## Затронутые файлы
- `modules/alimony_core`: `lib/domain/plan_submissions.dart` (новый), `lib/domain/deadline_resolver.dart`, `lib/alimony_core.dart`, тесты `plan_submissions_test.dart` и `deadline_resolver_test.dart`.
- `modules/case_data`: `data/case_urls.dart`, `data/data_source/cases_remote_data_source.dart`, `data/repository/case_repository_impl.dart`, `domain/repository_interfaces/case_repository.dart`, тесты.
- `modules/intake`:
  - новые `di/submission_form_di_module.dart`, `domain/usecases/add_submission_use_case.dart`;
  - `presentation/submission_form/*`, `presentation/shared/intake_error*.dart`, `di/intake_di_module.dart`, `router/submission_form_router.dart`, `intake.dart`;
  - тесты: `submission_form_plan_bloc_test.dart`, `submission_form_plan_view_test.dart`, правки старых, `support/plan_form_fixture.dart`, `support/submission_form_test_module.dart`, golden `submission_form_from_plan.png`.
- `modules/documents`:
  - новый `domain/entities/mark_submission_outcome.dart`;
  - `domain/entities/document_target.dart`, `document_outcome.dart`, `domain/usecases/load_document_use_case.dart`, `presentation/bloc/*`, `document_view.dart`, `widgets/document_passport_card.dart`, `router/document_router.dart`, `di/document_di_module.dart`, `documents.dart`;
  - тесты: `document_mark_bloc_test.dart`, `document_mark_view_test.dart`, правки фикстур и харнесса, goldens `document_ready.png` (обновлён), `document_ready_mark.png`, `document_submitted.png`.
- `modules/plan`: `domain/entities/plan_screen_data.dart`, `download_bundle.dart`, `domain/plan_grouping.dart`, `presentation/bloc/plan_bloc.dart`, `plan_command.dart`, `presentation/plan_view.dart`, `router/plan_router.dart`, тесты.
- `modules/ui_kit`: `lists/doc_row.dart`, `inputs/date_field.dart`, `gallery/sections/patterns_section.dart`, тесты и goldens паттернов (`patterns_*`, `plan_step_cards`).
- `modules/navigation`: `screen_wrappers/document_screen_wrapper.dart`, `submission_form_screen_wrapper.dart`, `router_impls/document_router_impl.dart`, `plan_router_impl.dart`, `routes/app_router.dart`, `app_router.gr.dart`, `pubspec.yaml`, `test/routes/plan_flow_test.dart`.
- `packages/common_base/lib/localization/app_ru.arb` и сгенерированная локализация.
- `mockoon/alimentgo_mock.json`.
- `docs/api/openapi.yaml`, `docs/decisions.md`, `docs/design-documentation.md`, `docs/design.md`, `docs/open-questions.md`, `docs/followups.md`, `CLAUDE.md`.

## Проверка
- **analyze:** `fvm dart run melos run analyze` — чисто, `analyze:ui` — 566 файлов без нарушений.
- **test:** `fvm dart run melos run test`, по пакетам:
  - зелёные: `alimony_core` 59, `case_data` 94, `intake` 439, `documents` 92, `plan` 125, `navigation` 80, `common_base` 95, `core_contracts` 30, `network` 75, `reference` 34, `situation` 115, `turn` 120, `tokens` 35, `debug_service` 76;
  - красные: `auth` 271 / −27 и `ui_kit` 307 / −16 — известный дрейф снимков 0.00–0.02 % в пакетах, которые задача не меняла. Снимки, которые меняла задача (`patterns_*`, `plan_step_cards`), перегенерированы и зелёные;
  - приложение в корне (`fvm flutter test`) — 49 зелёных: melos остановился на `ui_kit`, поэтому прогнал отдельно.
- **Граф навигации:** S8 → S9 → «Сформировать» → «Отметить» → форма → «Сохранить подачу» → S9-submitted → «назад» → S8 с ПОДАНО (`plan_flow_test.dart`).
- **Mockoon:** живой `npx @mockoon/cli@9.9.0` — `201` с подачей, `GET` дела с ней, `422` ×2, `404`.
- **На устройстве не прогонялось** ни в одном режиме (`FLAVOR=dev`, мок). Для тестировщика это блокер: нужен путь из критериев готовности плана на моке, а также 360 × 640 и крупный шрифт на реальном экране.
- **Харнесс** не нужен: промпт, валидатор и контракт хода не менялись.

## Ревьюверу смотреть особо
- `SubmissionFormBloc`: общий `on<SubmissionFormEvent>` и отдельный `on<SubmissionFormSaveTappedEvent>` с `droppable()`. Событие сохранения доходит до обоих обработчиков, общий его пропускает (`case …: break`).
- `PlanGrouping._document`: порядок статусов `noTemplate` → `submitted` → `missing` → `ready`, и `DownloadBundle` кладёт `submitted` в готовые.
- `DocumentState`: поля `item`, `submission` и `submissionDue` переносятся во всех трёх копирующих конструкторах (`copyWith`, `withFile`, `withFileWork`) и в новом `withSubmission`.
- Граница дня в `PlanSubmissions.latestSince` (`toLocal()` у `created_at`).
- Перенос регистрации блока формы из `IntakeDiModule` в `SubmissionFormDiModule`: старые тесты анкеты зелёные, но стоит глянуть скоупы, когда форма открыта поверх анкеты.
- Плюрализация в ARB: «отсчёт N рабочего дня / рабочих дней» (`documentMarkBanner`) и «— N рабочий день / рабочих дня / рабочих дней» (`intakeSubmissionDueCaption`).

## Известные ограничения / TODO
- **Решение владельца:** «Скачать .docx» на S9-submitted — `primaryGlow` вопреки макету (кит, правило 4). Нужен ответ дизайнера или исключение в ките — Q24 (9).
- `addSubmission` — `proposed`, бэкенд не подтвердил. Запасной вариант на случай другого ответа — `getCase` после записи (план, риски).
- Без идемпотентности: при сбое сети после записи повтор даёт дубль подачи. Отмены и удаления отметки нет (followups §17).
- Анкета существующего дела, когда появится S3, затрёт подачи с S9 — followups §17.
- Мок хранит одну отметку на дело до перезапуска окружения.
- Красные тосты S9 из AG-0021 (`ToastTone.error`) расходятся с `design.md` — не правил, вне задачи.
- «Мои подачи», `source=subs`, почтой без даты вручения — ⏳ Q23.

## Исправления по ревью/тестам (итерация 1)

Ревью пришло в чате, файла `04-review.md` нет — пункты отмечены здесь. Коммит `e0ac79b`.

- [x] **1. С S9 можно было отметить подачу датой раньше дня плана, и S9 и S8 её не видели.**
  - Ядро: `PlanSubmissions.planDay(planCreatedAt)` — местная дата без времени, одно правило для ПОДАНО (`latestSince`) и для формы.
  - `SubmissionPlanContext.planCreatedAt`: `DocumentRouterImpl.markSubmission` берёт его из `target.planCreatedAt`.
  - Форма в режиме плана хранит `SubmissionForm.notBefore` — день плана. Если дата подачи или отправки раньше него, `validate` ставит у этого поля новую ошибку `IntakeError.submittedBeforePlan`: запроса нет, форма прокручивается к полю. Без дня плана ограничения нет.
  - Текст ошибки — черновик в ARB «Дата раньше, чем построен план: отметьте подачу по нему» (⏳ Q24, п. 9 дописан).
  - Тесты:
    - `SubmissionForm`: лично и почтой раньше дня плана — ошибка; в день плана — проходит; граница при `created_at` в UTC; без дня плана — без ограничения;
    - блок: запроса нет, прокрутка к «Дате подачи»;
    - ядро: `planDay`.
  - Docs: D62 («из плана дата подачи не раньше дня плана»), Q24, строка S4.5b в `design-documentation.md`.
- [x] **2. После отметки тост брал подачу из дела, а не отправленную.** Выбран первый вариант:
  - `SubmissionAdded(case, submission:)` → `SubmissionMarked(case, submission:)`;
  - тост «Ответ ждём до D» считается по отправленной подаче, состояние S9 (пилюля, «Подано», «Ответ до») — по правилу из дела, как у S8 после перечитывания;
  - тест: «Отметить ещё раз» датой раньше прошлой — S9 показывает прошлую отметку, тост — срок отправленной.

**Проверка:**
- `fvm dart run melos run analyze` — чисто.
- `intake` 445, `documents` 93, `navigation` 80, `alimony_core` 60 — зелёные.
- Снимки не менялись.
- На устройстве по-прежнему не прогонялось.
