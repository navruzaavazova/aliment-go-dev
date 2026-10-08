# План реализации — AG-0022

## Подход

Форма S4.5b (AG-0019) остаётся в `modules/intake`. У неё появляется второй источник — `fromPlan` (с S9). В этом режиме
форма **сама** сохраняет подачу через `POST /api/v1/cases/{case_id}/submissions` (`addSubmission`, `proposed`): по
требованиям загрузка, ошибки `422` у полей и тост сети должны остаться на форме. Режим анкеты не меняется: форма отдаёт итог
тому, кто её открыл. У формы свой лёгкий `SubmissionFormDiModule`: из S9 не открывается скоуп анкеты с черновиком и
`IntakeSession`.

Срок шага (`Deadline`) и `Plan.created_at` S9 получает с S8 в аргументах роута, как уже получает номер и название шага.
План хода не меняется, лишний запрос хода S9 не нужен.

Правила, общие для S8, S9 и будущего бэкенда, живут в `alimony_core` (чистый Dart):
- последняя подача документа, сделанная не раньше **дня** плана;
- дата ответа от `delivered_at` — только для `working_days` + `from: delivery`.

Подача из анкеты, сделанная в день плана, даёт ПОДАНО — принято (обсуждение с владельцем).

Альтернативы:
- **Новый модуль `modules/submissions`** (форма + выбор документа). По модулям это чище, но потребует переносить код
  и тесты AG-0019/0020 ради экрана «Мои подачи», которого пока нет (⏳ Q23). Решение — в followups, вместе с «Мои подачи».
- **Форма отдаёт `Submission`, а сохраняет S9.** Тогда форма закрывается до записи: загрузка, `422` у поля и «Повторить»
  с заполненной формой невозможны.
- **S9 сам грузит ход.** Это лишний запрос и аргумент `turnId` ради данных, которые у S8 уже есть.

Контракт не меняется (`facts` те же), новой `contract_version` нет. Новый эндпоинт и уточнение D14 — запись `D62`.

## Шаги

1. **`alimony_core` — правила подачи и срока.**
   - `PlanSubmissions.latestSince(List<Submission>, String templateId, DateTime planCreatedAt) → Submission?`.
     Из подач с этим `template_id` и `submitted_at` не раньше дня плана берётся последняя по `submitted_at`, при равенстве —
     последняя в списке, как в `DeadlineResolver._latestSubmission`. День плана — `planCreatedAt.toLocal()` без времени:
     `submitted_at` — дата без времени, при сравнении в лоб подача «сегодня» окажется раньше сегодняшнего плана.
   - `DeadlineResolver.dueAfterDelivery(Deadline, DateTime deliveredAt) → DateTime?`: дата только при
     `kind == workingDays && from == delivery`, иначе `null`. Без дублирования календаря — через тот же `_calendar`.
   - Экспорт из `alimony_core.dart`.
   - Unit-тесты: граница дня, `created_at` с другим смещением пояса, несколько подач одного документа, чужой
     `template_id`, подача до плана; `dueAfterDelivery` для `working_days`, `calendar_days`, `refusal` и `unknown`.

2. **`case_data` — `addSubmission`.**
   - `CaseUrls.submissions(caseId)`; обновить комментарий о `proposed`-эндпоинтах.
   - `CasesRemoteDataSource.addSubmission(caseId, Map body)`: `POST`, `201` → `CaseResponse`. Тело — `Submission.toJson()`
     из ядра. Проверить, что он отдаёт поля запроса по openapi (`template_id`, `submitted_at`, `channel`,
     `delivered_at`, `response`, `response_at`, `refusal_kind`) с датами в ISO без времени.
   - `CaseRepository.addSubmission({required String caseId, required Submission submission}) → Future<Case>`:
     `404` → `CaseNotFoundFailure`, `422` → `toFieldValidationFailure()` (как у `patchFacts`).
   - Тесты репозитория: `201`, `404`, `422` с `field_messages` и без них, прочий `ServerFailure` пробрасывается.

3. **`intake` — форма S4.5b с источником S9.**
   - `SubmissionFormArgs.fromPlan({required CatalogItem item, required SubmissionPlanContext plan})`.
     `SubmissionPlanContext`: `caseId`, `stepNumber?`, `stepTitle?`, `deadline?`. Геттер `isFromPlan`.
   - Новые итоги `SubmissionFormResult`: `SubmissionAdded(Case caseEntity)` и `SubmissionCaseGone()`.
   - `SubmissionForm` в режиме плана:
     - даты по умолчанию — `today` (передаётся в `fromArgs` из `Clock`); почтой «Дата вручения» пустая;
     - `showsResponse == false`, `response = none`, `_answerError` не проверяется;
     - валидация дат — как в AG-0019 (почтой вручение обязательно).
   - `AddSubmissionUseCase` в `intake/domain/usecases` → `CaseRepository.addSubmission`.
   - `SubmissionFormBloc`:
     - `dueDate` пересчитывается при смене даты и канала через `DeadlineResolver.dueAfterDelivery`; лично от
       `submittedAt`, почтой от `deliveredAt`;
     - сохранение из плана: `validate` → `isSaving: true` → use case;
     - успех → `SubmissionFormFinishCommand(SubmissionAdded(case))`;
     - `FieldValidationFailure` → пути `submitted_at` и `delivered_at` в ошибки полей (текст из `field_messages`, иначе
       общий «Проверьте это поле»), прокрутка к первому; без путей формы — тост;
     - `CaseNotFoundFailure` → `Finish(SubmissionCaseGone())`;
     - `401` и отмена запроса — только снять загрузку;
     - прочее — тост «Не удалось сохранить» с «Повторить» (повтор сохранения), введённое на месте;
     - пока `isSaving`, «Назад» и правки полей игнорируются; повторный тап отсекает `droppable()`.
   - Вид:
     - шапка «Отметить подачу» · «Шаг N · {название}», без шага — без подзаголовка;
     - карточка документа без «Изменить», подпись «Из плана · шаг N»;
     - блока «Что получили в ответ» нет, баннер про Госуслуги как в AG-0019;
     - подпись «Ответ ждём до D — N рабочих дней.» под датой, от которой считается срок, при `dueDate != null`;
     - кнопка «Сохранить подачу» в загрузке, поля `enabled: false`;
     - `PopScope` блокирует системную «назад» во время сохранения.
   - DI: `SubmissionFormDiModule` (`Clock`, `DeadlineResolver(WorkingDayCalendar.ru())`, `AddSubmissionUseCase`,
     `SubmissionFormBloc` по `SubmissionFormArgs`). `SubmissionFormScreen` по умолчанию берёт его, регистрация блока формы
     из `IntakeDiModule` уходит. Анкете это не мешает: форма черновик не знает.
   - Экспорт новых типов из `intake.dart`.
   - Тесты: `SubmissionForm` (значения по умолчанию из плана, без ответа, почтой без вручения → ошибка); блок
     (`blocTest`: оба источника, `dueDate`, все ветки сохранения, блокировка во время сохранения); widget-тесты режима S9:
     лично, почтой, ошибка вручения, загрузка, без срока.

4. **`documents` — S9-ready с «Отметить» и S9-submitted.**
   - `DocumentTarget`: `deadline` (`Deadline?`), `planCreatedAt` (`DateTime?`).
   - `LoadDocumentUseCase`: в `DocumentOutcome` добавляется `CatalogItem item` (нужен аргументам формы); в `DocumentRendered`
     добавляется `Submission? submission` через `PlanSubmissions.latestSince` по `caseEntity.facts.submissions`.
     Без `planCreatedAt` подачи нет.
   - `DocumentState`:
     - поля `item` и `submission`, геттеры `isSubmitted` (`phase == ready && submission != null`) и `dueDate` (срок по
       `submission.deliveredAt`);
     - `markDays` для плашки — `deadline.value`, только при `working_days` + `delivery`;
     - `toString` не печатает дат подачи.
   - `DocumentRouter.markSubmission(BuildContext, {required DocumentTarget target, required CatalogItem item})
     → Future<MarkSubmissionOutcome?>`. `MarkSubmissionOutcome` — тип `documents/domain`: `SubmissionMarked(Case)` |
     `SubmissionCaseGone()`. Типы `intake` в `documents` не попадают.
   - Блок:
     - `DocumentMarkTapped` (только в `ready`) → `DocumentOpenMarkCommand`; вид зовёт роутер и шлёт результат событием;
     - `DocumentSubmissionMarked(Case)` → подача по правилу из шага 1, `changed: true`, перерендера нет; тост success
       «Подача отмечена. Ответ ждём до D», без срока — «Подача отмечена.»;
     - `DocumentMarkCaseGone` → `loadError`, `canRetry: false` (существующий `404` S9 с «Вернуться к плану»);
     - правка поля после отметки — как сейчас: снова `fill`, вид S9-submitted уходит до следующей сборки.
   - Вид:
     - S9-ready без подачи: `InfoBanner` «После подачи отметьте дату — с неё пойдёт отсчёт N рабочих дней.» · «Отметить»
       (AG-0021 SPEC §5); без числа — черновик ⏳;
     - S9-submitted: пилюля `StatusPill` «ПОДАНО ДД.ММ.ГГГГ» (`AlgStatusTone.done`, `check_circle`); в паспорте строки
       «Подано» («Лично» / «Почтой», дата) и «Ответ до» (`WaitBadge`, только при `dueDate`); «Поделиться» и «Скачать .docx»
       в варианте `secondary`; ссылка «Отметить ещё раз»;
     - плашки «Мои подачи» · «Открыть» нет.
   - Тесты: `LoadDocumentUseCase` (подача после плана, до плана, без `planCreatedAt`); блок (отметка, второй раз, `CaseGone`,
     отмена формы `null`, тост с датой и без); widget-тесты S9-ready с плашкой и без числа, S9-submitted с «Ответ до» и без.

5. **`ui_kit` — `DocRow.submitted`.**
   - Конструктор `DocRow.submitted({required title, required String statusLabel, onTap})`: справа `StatusPill` тона
     `done` с `check_circle` вместо иконки скачивания (`DocRow`: статус или действие, не оба). Иконка слева — как у `ready`.
     Тач-зона ≥ 48.
   - Вариант в галерее (`gallery.dart`) и golden-снимок, светлая тема.

6. **`plan` — ПОДАНО на S8.**
   - `PlanDocumentStatus.submitted`, в `PlanDocumentItem` поле `submittedAt`.
   - `PlanGrouping._document(item, plan, facts)`: нет шаблона → `noTemplate`; есть подача по `PlanSubmissions.latestSince`
     с `plan.createdAt` → `submitted` (важнее `missing`: отметить можно только собранный документ, а
     `plan.missing_fields` мог устареть); дальше — как сейчас.
   - `PlanRouter.openDocument` дополнительно передаёт `deadline` шага и `planCreatedAt` (`PlanScreenData.createdAt`).
   - Вид: строка `submitted` → `DocRow.submitted`, тап открывает S9.
   - «Скачать все» (`DownloadPlanDocumentsUseCase` и цель скачивания): поданные документы остаются в архиве — проверить
     фильтр по статусу.
   - Сроки «Ответ до» по документу после возврата получаются сами: тихое перечитывание (D61) + `DeadlineResolver`.
   - Тесты: `PlanGrouping` (подача после плана → `submitted`, до плана → `ready`, нет шаблона → `noTemplate`,
     `submitted` важнее `missing`); widget-тест строки ПОДАНО; блок/use case «Скачать все» с поданным документом.

7. **`navigation`.**
   - `DocumentScreenWrapper` / `DocumentRoute`: аргументы `deadline`, `planCreatedAt`; `PlanRouterImpl.openDocument`
     их передаёт.
   - `DocumentRouterImpl.markSubmission`: `push<SubmissionFormResult>(SubmissionFormRoute(args:
     SubmissionFormArgs.fromPlan(...)))`, затем `SubmissionAdded` → `SubmissionMarked`, `SubmissionCaseGone` →
     `SubmissionCaseGone`, остальное → `null`.
   - `SubmissionFormRouterImpl` не меняется: `finish` и `close` — `maybePop`, а из S9 форма лежит прямо над S9.
     Поправить комментарии интерфейса `SubmissionFormRouter` («назад» — туда, откуда открыли).
   - Регенерация `*.gr.dart`.

8. **ARB (`packages/common_base/lib/localization/app_ru.arb`).**
   - Шапка и подпись карточки формы из плана, подпись срока, тексты плашки «Отметить» (с числом и без), пилюля «ПОДАНО {date}»,
     строки паспорта «Подано» и «Ответ до», «Отметить ещё раз», тосты (с датой, без, «Не удалось сохранить»), общая ошибка
     `422`.
   - Черновики без макета помечаются ⏳ в описании ключа. Госуслуг и обещаний результата нет.

9. **Mockoon (`mockoon/alimentgo_mock.json`).**
   - `POST api/v1/cases/:case_id/submissions`:
     - `201` — дело, где к подаче из анкеты добавлена подача из тела; тело запоминается в глобальной переменной по
       `case_id`;
     - `422` с `field_messages` на `delivered_at` по триггеру (например, дата `2000-01-01`);
     - `404` на `case_id` «gone»;
     - `401`, запасной `500`.
   - `GET api/v1/cases/:case_id`: если по делу есть запомненная подача — добавить её в `submissions`.
   - Описание сценариев — в лейблах ответов; хранится только последняя отметка.

10. **Docs.**
    - `docs/decisions.md`: **D62** — `addSubmission` (добавление одной подачи, ответ `Case`), план не `stale` при отметке
      (уточнение к D14, сноска в D14), сопоставление по `template_id` и дню `Plan.created_at`, форма S4.5b с источником и
      своим DI, `404` с формы → S9 `loadError`, срок на клиенте только для `working_days` + `delivery`.
    - `docs/design-documentation.md`: строки S4.5b (источник S9), S9 (S9-ready «Отметить», S9-submitted), S8 (ПОДАНО).
    - `docs/open-questions.md`: в Q24 новый подпункт (тексты без срока: тост, плашка без числа, подписи для
      `calendar_days` / `refusal`; ошибки `404` и сети на форме); в Q23 — «Мои подачи», `source=subs`, «Открыть», почтой
      без вручения.
    - `docs/followups.md` §17:
      - модуль `submissions` вместе с «Мои подачи»;
      - анкета затрёт подачи с S9 при правке существующего дела;
      - идемпотентность `addSubmission`;
      - отмена отметки;
      - мок хранит одну подачу.
    - `CLAUDE.md`: строка AG-0022 в перечне сделанного.

## Затрагиваемые модули и файлы

- `modules/alimony_core`:
  - `lib/domain/deadline_resolver.dart`;
  - новый `lib/domain/plan_submissions.dart`;
  - тесты.
- `modules/case_data`:
  - `data/case_urls.dart`, `data/data_source/cases_remote_data_source.dart`, `data/repository/case_repository_impl.dart`;
  - `domain/repository_interfaces/case_repository.dart`;
  - тесты.
- `modules/intake`:
  - `presentation/submission_form/*` (args, form, bloc, view, screen);
  - новые `domain/usecases/add_submission_use_case.dart` и `di/submission_form_di_module.dart`;
  - `di/intake_di_module.dart`, `router/submission_form_router.dart`, `intake.dart`;
  - тесты.
- `modules/documents`:
  - `domain/entities/document_target.dart`, `document_outcome.dart`, новый `mark_submission_outcome.dart`;
  - `domain/usecases/load_document_use_case.dart`;
  - `presentation/bloc/*`, `document_view.dart`, `widgets/document_passport_card.dart`;
  - `router/document_router.dart`;
  - тесты.
- `modules/plan`:
  - `domain/entities/plan_screen_data.dart`, `domain/plan_grouping.dart`;
  - `router/plan_router.dart`, `presentation/plan_view.dart`;
  - «Скачать все» — по результату проверки;
  - тесты.
- `modules/ui_kit`:
  - `lists/doc_row.dart`, `gallery.dart`;
  - golden-снимок.
- `modules/navigation`:
  - `screen_wrappers/document_screen_wrapper.dart`;
  - `router_impls/document_router_impl.dart`, `router_impls/plan_router_impl.dart`;
  - `routes/app_router.gr.dart` (генерация).
- `packages/common_base/lib/localization/app_ru.arb` (+ генерация).
- `mockoon/alimentgo_mock.json`.
- `docs/decisions.md`, `docs/design-documentation.md`, `docs/open-questions.md`, `docs/followups.md`, `CLAUDE.md`;
  `docs/api/openapi.yaml` — уже в рабочей копии (`addSubmission`, `proposed`).

## Вне scope

- «Мои подачи», вход `source=subs`, группа «Из плана» в S4.5a, плашка «Срок и ответ пристава…» · «Открыть» (⏳ Q23).
- Подача почтой без даты вручения (статус «В пути»).
- Отмена отметки с S9 и удаление подачи.
- `plan_step_id` в подаче, новая `contract_version`.
- Ключ идемпотентности `addSubmission`.
- Вынос формы в модуль `submissions` — followups.
- Правка анкеты существующего дела (S3) и её конфликт с подачами из S9 — followups.

## Риски и запасные варианты

- **`addSubmission` не подтверждён бэкендом.** Фронт и мок идут по `proposed`. Если бэкенд изменит ответ (например, `201`
  без `Case`), запасной вариант — `getCase` после записи внутри `AddSubmissionUseCase`; экраны не меняются.
- **Граница дня `Plan.created_at`.** Сравнение по локальной дате; план, созданный около полуночи по UTC, может уехать на
  соседний день. Покрывается тестами со смещениями; источник истины — бэкенд.
- **Новый ход «теряет» ПОДАНО.** Подача, отмеченная на прошлом плане, не даёт ПОДАНО на новом, даже если документ тот же.
  Человек может отметить повторно — так задумано (анализ).
- **Дубль подачи** при сбое сети после записи на сервере — принимаем, удаление будущей правкой.
- **`404` с формы → `loadError` на S9**, а не тост + S8, как в анализе. Решение согласуется с существующим `404` S9;
  если владелец захочет тост на S8 — поменяется только обработка `MarkSubmissionCaseGone` в блоке S9.
- **Перенос регистрации блока формы в `SubmissionFormDiModule`** затрагивает анкету. Тесты формы и S4.5 AG-0019 должны
  остаться зелёными. Если скоупы конфликтуют — оставить блок в обоих модулях, без разделения.
- **Тексты без макета** (без срока, ошибки на форме) — черновики в ARB с ⏳ Q24.
- **Мок хранит одну подачу**: «Отметить ещё раз» в Mockoon перезаписывает предыдущую. На поведение приложения не влияет.

## Критерии готовности

- На моке проходит путь S8 → S9-ready → «Отметить» → форма (лично, сегодня; почтой с вручением) → «Сохранить подачу» →
  S9-submitted (пилюля, «Подано», «Ответ до», `secondary`-кнопки, «Отметить ещё раз») + тост с датой → «Назад» → S8
  с ПОДАНО у документа и абсолютным сроком у шага с `submission_template_id`.
- «Отметить ещё раз» создаёт новую запись; S9 показывает последнюю.
- Почтой без даты вручения — ошибка поля, запроса нет. `422` — ошибка у поля или тост; сеть или `5xx` — тост с «Повторить»,
  форма заполнена; `404` — S9 «Документ больше недоступен» · «Вернуться к плану»; «Назад» с формы ничего не сохраняет;
  во время сохранения кнопка в загрузке, поля и «назад» заблокированы.
- Подача из анкеты до дня плана не даёт ПОДАНО ни на S8, ни на S9; плашка «Отметить» есть.
- Шаг без `Deadline`, `calendar_days` или `from: refusal`: подписи срока нет, тост без даты, плашка без числа.
- Режим анкеты формы S4.5b работает как в AG-0019: тесты AG-0019/0020 зелёные.
- Unit-тесты ядра (`PlanSubmissions`, `dueAfterDelivery`), репозитория, use case, блоков; widget-тесты всех новых
  состояний формы, S9 и строки S8; golden `DocRow.submitted`.
- `fvm dart run melos run analyze` и `fvm dart run melos run test` зелёные (падающие goldens auth — известный дрейф,
  не трогаем).
- Тексты только в ARB, только токены кита, тач-зоны ≥ 48, 360 × 640 без переполнения; Госуслуг нет.
- Docs обновлены: D62 и сноска в D14, design-documentation, Q23/Q24, followups §17, CLAUDE.md.
