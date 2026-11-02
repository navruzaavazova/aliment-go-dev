# Заметки разработки — AG-0034

## Что сделано
- **Фаза 1, docs и контракт (п. 1–7).** В `openapi.yaml` добавлены поля веток `enforcement` (`writ_sent`, `writ_channel`, `writ_received_at`, `closed_reason`, `writ_lost`, `closing_order_on_hand`, все с `x-pii: false`), `Deadline.from: writ_received`, описание `depends_on_step` и пометка, что `phase` больше не группирует S8. Коммит контракта отдельный (`22b26ed`). Записано решение D73; в D54 и D58 — пометки «пересмотрено». Q37 закрыт, Q55 дополнен. Обновлены `architecture.md` (§6, §7.2, §7.3, §7.8), `design-documentation.md` (S4, S4-status, S4.4, S5, S8, S3), `design.md` (`StepCard`), `CLAUDE.md`, `docs/install.md` (сценарии Mockoon).
- **Фаза 2, ядро (п. 8–12).**
  - Новые enum'ы `ClosedReason` и `WritLost`, новые поля `Enforcement`.
  - `DeadlineFrom.writReceived`; `DeadlineResolver` при нём считает срок от `enforcement.writ_received_at`, `submission_template_id` не нужен.
  - `WritInitiationDeadline` — эталон расчёта срока возбуждения для бэкенда: 6 р.д., признак «срок истёк».
  - `EnforcementStatus.isInactive` — признак «производства нет» (не возбуждено или окончено).
- **Фаза 3, анкета (п. 13–25).**
  - Новый первый шаг `IntakeStep.status`. `IntakeRoute.of(status)` даёт маршрут: 7 шагов при «Возбуждено», 5 — при «Не возбуждено» и «Окончено». `IntakeStep.number/next/…` убраны.
  - `EnforcementDraft.withStatus` и `withWritSent` стирают поля чужой ветки (D47).
  - `IntakeDraft`: геттер `route`, возвраты в `resumeStep` (на шаг статуса; на последний шаг маршрута, если черновик стоит вне него), `withStatusChanged`, миграция старых черновиков в `fromJson`.
  - Репозиторий: `save(…, replaceCompletedSteps)`. Новый `SaveIntakeStatusUseCase`. Маппер патча идёт по шагам маршрута.
  - Шаг статуса `presentation/status/`: чипсы, «Проверить в базе ФССП», `ConfirmDialog` через роутер.
  - S4.4 собран из секций `enforcement/widgets/`: производство, окончание, «Подача листа», ОСП, долг.
  - Оболочка анкеты: «шаг N из M», «назад» и «дальше» по маршруту, после последнего шага — S5.
- **«Анкета N из M» вне анкеты.** На S2, в шите дела, в диалогах удаления и выхода из профиля «из M» теперь по ветке. Для этого `IntakeProgress` в `LocalIntakeDraft` (`case_data`), правки в `cases` и `profile`. В плане этого пункта не было, согласовано в чате.
- **Фаза 4, S8 и кит (п. 26–33).**
  - `StepCard` получил `condition` и `actionLabel`/`onAction`; `ConditionRow` и его ARB удалены.
  - `PlanScreenData.steps` вместо групп; добавлены `staleSince`, `isReadOnly`, `PlanStepItem.replyTarget` (`PlanReplyTarget`).
  - Вид: плашка «план устарел» → S5; шаги с капсом «Шаги · N»; подсказка о способе подачи (кроме архива); «Мои подачи» внизу.
  - «Пришёл ответ»: событие `PlanReplyArrivedTapped`, команда `PlanOpenSubmissionEditCommand`, `PlanRouter.editSubmission` (правка подачи с фокусом на ответе) или S9. После сохранения план перечитывается.
  - «Скачать все» пропускает шаги с условием.
- **Фаза 5, S5 и S3 (п. 34–36).**
  - `SituationArgs.showsHints` и `SituationHint.visible`. При `true` видны 3 чипса, при `false` — ни одного, подпись «Добавьте, если подходит» тоже скрыта. Скрытые чипсы из старого черновика в ход не уходят.
  - Флаг ставят анкета, S8 (в том числе S8-stop) и S3.
  - S3: поля веток в «Производство и долг»; `FactSections.visible` убирает «Прошлые подачи» при «не возбуждено» и «окончено».
- **Фаза 6, моки (п. 37).**
  - Ходы `mock-ready-steps`, `mock-not-opened-wait` (`from: writ_received`), `mock-not-opened-expired`, `mock-closed`. Сценарии `POST /turns` по словам `ready_steps`, `not_opened_wait`, `not_opened_expired`, `closed_plan`; стоят раньше старых сценариев, потому что `not_opened_wait` содержит `wait`.
  - Дела `GET cases/not-opened` (`writ_received_at` — 2 дня назад) и `GET cases/closed`.

## Отклонения от плана
| Пункт плана | Что сделано вместо | Почему |
|---|---|---|
| п. 27: `PlanScreenData.downloadable` | поля нет: `DownloadBundle.fromPlan` пропускает шаги с `condition` | комплект и так собирается из данных экрана, второй источник не нужен |
| п. 27: `PlanScreenData.isStale` (bool) | `staleSince` (дата) | тексту плашки нужна дата, как на S3 (`casesHubStaleBanner`) |
| п. 23: `showsHints` в фазе 3 | сделано в фазе 5 вместе с `SituationArgs` | одна правка модуля `situation` |
| п. 26: `isMuted` у `StepCard` | параметр оставлен, S8 его не ставит | API кита; удалять незачем |
| п. 34: флаг с S2 | S2 открывает S5 с флагом по умолчанию (`true`) | у `CaseSummary` нет фактов; статус дела на S2 неизвестен |
| п. 21: основание окончания чипами | радио-строками `SheetOptionRow` | вариант «Исполнительные документы направлены для удержания на работу должника» в однострочный чип не помещается и обрезался бы |
| — (нет в плане) | `LocalIntakeDraft.stepCount` → `IntakeProgress` в `cases`, `profile`, `case_data` | константа 6 давала бы неверное «из M» по веткам; согласовано в чате |
| — (нет в плане) | `EnforcementStatus.isInactive` в ядре | признак нужен анкете, S8 и S3, а фичи друг от друга не зависят |

## Ключевые решения
- **Миграция старых черновиков — в `IntakeDraft.fromJson`.** Статус выбран, а шаг статуса не пройден — шаг считается пройденным. `unknown` выбранным статусом не считается.
- **`resumeStep` смотрит на `isCompleted(status)`, а не на «статус выбран».** Черновик, собранный в памяти без пройденного шага статуса, тоже откроется на шаге 1. Поэтому в тестах и в `IntakeHarness.pumpStep` шаг статуса добавлен пройденным (`completeStatus`).
- **Смена статуса.** `withStatusChanged` убирает из пройденных только шаги вне нового маршрута; S4.4 остаётся пройденным, чтобы снимок фактов стёр поля чужой ветки на сервере. Диалог показывается, только если в анкете пройден S4.4, S4.6 или подачи и статус был реально выбран: с одними сторонами терять нечего. Форма S4.6 из сессии забывается (`IntakeSession.forget<DebtorForm>()`), иначе стёртые ответы вернулись бы вместе с шагом.
- **Снимок в короткой ветке.** При пройденном шаге статуса уходят `debtor_profile`/`liability`/`bailiff_work` с полями анкеты `null` и `submissions: []` (D47).
- **Статус в патче.** Секция `enforcement` собирается одним объектом: `status` — от шага 1, остальные поля — от S4.4. Если S4.4 не пройден, уходит только `{status}`.
- **Форма S4.4.** Статус приходит из черновика, а форма, сохранённая в сессии, приводится к нему через `withStatus` при открытии шага. Вместо пяти полных конструкторов — `_copy` с маркером «не менять», он различает «снять ответ» (`null`) и «не трогать».
- **«Пришёл ответ».** Подача без `id` считается «не подавали» — ведём на S9, потому что правка подачи требует `id` (D63). Кнопка скрыта в архиве и у завершённого дела.
- **Подсказка о способе подачи** — одна, внизу S8; в архиве её нет, у завершённого дела есть.

## Затронутые файлы
- docs: `docs/api/openapi.yaml`, `docs/decisions.md`, `docs/open-questions.md`, `docs/architecture.md`, `docs/design-documentation.md`, `docs/design.md`, `docs/install.md`, `CLAUDE.md`.
- `modules/alimony_core`:
  - `models/enforcement.dart`, `models/enums/{closed_reason,writ_lost,deadline_from,enforcement_status}.dart`;
  - `domain/deadline_resolver.dart`, `domain/writ_initiation_deadline.dart`, `alimony_core.dart`;
  - тесты.
- `modules/intake`:
  - домен: `domain/entities/{intake_step,intake_route,intake_draft,enforcement_draft}.dart`, `domain/usecases/{save_intake_status_use_case,save_intake_step_use_case}.dart`, `domain/repository_interfaces/intake_draft_repository.dart`, `domain/services/intake_links.dart`;
  - данные: `data/{mapper/facts_patch_mapper,repository/intake_draft_repository_impl,service/intake_sync_service_impl,service/intake_links_impl}.dart`;
  - презентация: `presentation/status/*`, `presentation/enforcement/*` (+ `widgets/`), `presentation/flow/*`, `presentation/shared/{intake_dialogs,intake_error,intake_error_text,intake_step_command,intake_step_command_handler}.dart`;
  - `router/intake_flow_router.dart`, `di/intake_di_module.dart`;
  - тесты и снимки.
- `modules/case_data`: `domain/services/local_intake_draft_service.dart` (`IntakeProgress`, `stepCount`).
- `modules/cases`:
  - S2: `domain/entities/{case_state,case_actions_menu,removal_details,case_list_item}.dart`, `domain/case_actions_resolver.dart`, `domain/case_state_resolver.dart`, `presentation/cases/*`, `presentation/actions/*`;
  - S3: `domain/fact_sections.dart`, `presentation/hub/*`, `router/case_hub_router.dart`;
  - тесты и снимки `s2_draft_*`.
- `modules/profile`: `domain/usecases/prepare_logout_use_case.dart`, `presentation/profile/*`, тесты.
- `modules/plan`:
  - домен: `domain/plan_grouping.dart`, `domain/entities/{plan_screen_data,plan_reply_target,plan_outcome,download_bundle}.dart`, `domain/usecases/load_plan_use_case.dart`;
  - презентация: `presentation/plan_view.dart`, `presentation/bloc/*`;
  - `router/plan_router.dart`;
  - тесты и снимки.
- `modules/ui_kit`: `cards/step_card.dart`, удалён `lists/condition_row.dart`, `ui_kit.dart`, `gallery/sections/patterns_section.dart`, тесты, снимки `patterns_*` и `plan_step_cards`.
- `modules/situation`: `domain/entities/situation_hint.dart`, `presentation/situation_args.dart`, `presentation/situation_view.dart`, `presentation/bloc/*`, тесты и снимки.
- `modules/navigation`: `router_impls/{intake_flow,plan,case_hub}_router_impl.dart`, тесты маршрутов.
- `packages/common_base`: `app_ru.arb` и сгенерированная локализация.
- `mockoon/alimentgo_mock.json`.

## Проверка
- `fvm dart run melos run analyze` — чисто (exit 0). DCL выдаёт прежние предупреждения о числе параметров (`PlanGrouping._item`, `PlanRouter.openDocument`), они были до задачи.
- `fvm dart run melos run test`:
  - зелёные: alimony_core 114, intake 743, plan 168, cases 228, situation 120, navigation 121, profile 60, case_data 214, documents 119, submissions 66, turn 177, history 52, reference 47, common_base 97, app_update 15, debug_service 76, tokens 51, network 83, core_contracts 30;
  - `auth` −27 и `ui_kit` −19 — известный дрейф снимков рендеринга (memory: не трогать). Падения в `ui_kit` — тот же набор, что до задачи; снимки `patterns_*` и `plan_step_cards`, которые задача меняла, проходят.
- Снимки обновлены осознанно (просмотрены):
  - все шаги анкеты: шапка «шаг N из 7» и прогресс;
  - S4.4: `closed` (вопросы окончания, поверхность 2500), `not_opened` («Подача листа» «нет»), `required`; новый `not_opened_sent`;
  - новые: шаг статуса (`status_empty`, `status_error`), диалог смены статуса;
  - S2: `s2_draft_menu`, `s2_draft_delete` («3 из 5»);
  - S8: `plan_ready`, `wait`, `archive`, `closed`, `downloading_*`, `incomplete_sheet`; новый `plan_stale`;
  - S5: все — 3 чипса вместо 5; новый `no_hints`;
  - кит: `patterns_light/dark/large_text` (поверхность 4100), `plan_step_cards` (шаг-ветка).
- Моки: тела новых ходов и дел (после подстановки шаблонов) разобраны моделями ядра одноразовым тестом, в репозиторий он не вошёл. Срок `writ_received` 31.10 → 10.11.
- **На устройстве: не прогонялось** ни в одном `APP_MODE`. Для тестировщика это блокер — пройти против Mockoon:
  - три ветки анкеты и смену статуса (диалог, «Отмена», стирание S4.6 и подач);
  - S8 по `ready_steps` и по любому тексту (`mock-ready`): «Пришёл ответ» → S9 или правка подачи → отписка → плашка «план устарел» → «Обновить план»;
  - S8-wait по `not_opened_wait` (с флажком на `GET cases/not-opened` — дата);
  - жалобы по `not_opened_expired`;
  - S5 без чипс после короткой ветки.
- Харнесс: не запускался — `harness/` нет, ключа модели нет (Q1). [ФОРМАТ] и `writ_initiation_*` описаны в `architecture.md` для бэкенда; разбивает ли модель шаги на `wait` и `condition`, проверить нечем.

## Ревьюверу смотреть особо
- `intake/lib/data/repository/intake_draft_repository_impl.dart` (`replaceCompletedSteps`) и `domain/usecases/save_intake_status_use_case.dart` — единственное место, где сужается набор пройденных шагов.
- `intake/lib/domain/entities/intake_draft.dart`: `fromJson` (миграция), `resumeStep` (порядок возвратов), `withStatusChanged`.
- `intake/lib/data/mapper/facts_patch_mapper.dart`: склейка `enforcement` из двух шагов; `null` для S4.6 и `[]` для подач в короткой ветке (см. ограничения).
- `intake/lib/presentation/status/bloc/status_bloc.dart`: условие диалога (`_needsConfirm`).
- `plan/lib/domain/plan_grouping.dart` (`_replyTarget`) и `plan/lib/presentation/plan_view.dart`: порядок слоёв и что видно при `isReadOnly`.
- `situation`: фильтр чипс черновика в блоке; скрытая подпись счётчика при пустом наборе.

## Известные ограничения / TODO
- **Снимок короткой ветки шлёт `submissions: []`** при каждой отправке анкеты. Подачу, отмеченную с S9 по жалобе из плана, повторная отправка анкеты сотрёт. Тот же риск и раньше был у «Возбуждено» на шаге подач, а также Q56 (ответы S7 стираются снимком). Сейчас анкета после создания дела почти не пересылается, но править ли это — вопрос к бэкенду или к Q56.
- «Вы уже направляли исполнительный лист в ОСП?» необязателен, как остальные вопросы-чипы. Если клиент скажет «обязателен» — нужен текст ошибки (Q55).
- Черновые тексты под ⏳ Q55: шаг статуса, ошибка, диалог смены статуса, «Подача листа» (подпись даты, «Найти ОСП»), капс «Шаги», «Пришёл ответ», плашка «план устарел» на S8, сжатая подсказка о способе подачи, подписи фактов S3. Вопросы клиенту из анализа — в Q55.
- Ссылка поиска ОСП `r98.fssp.gov.ru/iss/osp` — из инструкции клиента, но домен региональный (`r98`); уточнить у клиента.
- S2 открывает S5 со стандартным набором чипс: статуса дела у `CaseSummary` нет.
- Правил клиента для веток «Не возбуждено» и «Окончено» в `rules/` нет — план по новым полям корректен только после их переноса (followup со спецблоками). Контракт — `proposed`, ждёт бэкенда.
- В моке на устройстве `case_id` всегда `…0001`: даты веток и факты S3 видны только с флажком «по умолчанию» на ответах `not-opened` и `closed`.

## Исправления по ревью/тестам (итерация 1)

Коммит `b02101b`. Исправлены все семь пунктов `04-review.md`.

**Важные**
- **«Отмена» смены статуса** (`intake/lib/presentation/status/bloc/status_bloc.dart`). На `StatusChangeAnsweredEvent(isConfirmed: false)` форма возвращается к `StatusForm.fromDraft(_session.draft)`, кладётся в сессию и показывается (`_restoreSaved`). Тесты: `status_bloc_test` проверяет `state.form.status` и форму в сессии; `status_view_test` — что после «Отмены» выбран прежний чип «Возбуждено».
- **«Пришёл ответ» и старая подача** (`plan/lib/domain/plan_grouping.dart`). `_replyTarget` берёт `PlanSubmissions.latestSince(…, plan.createdAt)` — так же, как пилюля ПОДАНО у строки (D62). Подача раньше дня плана → S9 «Отметить». Тест «подача до дня плана — S9». D73 дополнен.
- **Чипсы S5 при неизвестном статусе.** Флаг `bool showsHints` заменён набором `SituationHintSet { none, withoutStatus, all }` в `situation` (`SituationArgs.hints`, `SituationHint.visible(set)`).
  - Роутеры анкеты (`IntakeFlowRouter.openSituation`), S8 (`PlanRouter.editSituation`, в том числе со стопа) и S3 (`CaseHubRouter.openSituation`) получают `EnforcementStatus?`.
  - Перевод статуса в набор — `navigation/lib/router_impls/situation_hints_of.dart`: не возбуждено или окончено → `none`, возбуждено → `withoutStatus`, `null` / `unknown` → `all`.
  - S2 (`CasesRouter`) статус не передаёт → `all`.
  - В `PlanScreenData` и `PlanStopped` вместо `showsSituationHints` теперь `enforcementStatus`.
  - Тесты: `situation_hints_of_test`, `SituationHint.visible` для трёх наборов, S5 «статус неизвестен — все пять чипс»; в вызывающих тестах проверяется переданный статус.
  - D73 и `design-documentation.md` (S5) обновлены.

**Незначительные**
- `CLAUDE.md`: строка Q37 убрана из «Открытых решений»; в перечне задач — `SituationHintSet`.
- `intakeStatusChangeText` — общей фразой «Ответы, которые к новому статусу не относятся, сотрутся.»: состав стираемого зависит от перехода. Черновик под Q55, описание в ARB дополнено.
- `planSubmitHint` — срок привязан к штампу: «…под штамп: срок ответа 16 рабочих дней — со дня штампа. Жалобы в ГУФССП и выше — только почтой.» Сверить при согласовании Q55.
- `enforcement_form.dart` (`applyTo`): комментарий исправлен — статус уходит из формы, но совпадает с черновиком (форма приводится к нему при открытии шага, без выбранного статуса S4.4 не откроется). Поведение не менялось.

**Снимки, обновлены осознанно:** `status_change_dialog` (новый текст), S8 `plan_ready`, `plan_closed`, `plan_downloading_document`, `plan_stale` (новый текст подсказки). Снимки S5 не изменились: по умолчанию в харнессе набор `withoutStatus` — те же 3 чипса.

**Проверка**
- `fvm dart run melos run analyze` — exit 0.
- `fvm dart run melos run test` — все пакеты зелёные, кроме известного дрейфа `auth` −27 и `ui_kit` −19.
  - `plan` 169, `intake` 743 — после пересъёмки снимков с новыми текстами;
  - `situation` 122, `cases` 228, `navigation` 122, остальные без изменений.
- На устройстве — по-прежнему не прогонялось (блокер для тестировщика, сценарии — в разделе «Проверка» выше). Дополнительно проверить: «Отмена» в диалоге смены статуса (чип и шапка — прежние), S5 после S2 и у дела без статуса — пять чипс.

## Исправления по ревью/тестам (итерация 2)

Ветка `bugfix/AG-0034` от `staging` (AG-0034 уже влита PR #27), коммит `a6b8b9b`. Основание — замечания владельца после просмотра на устройстве и незначительное замечание итерации 2 ревью.

**Шаг «Исполнительное производство» выглядел пустым** — на экране были только три чипса и ссылка. Шаг остаётся первым, как просил клиент (документ от 30.10).
- Кит: новый `StepHero` (`ui_kit/lib/feedback/step_hero.dart`).
  - Иконка 44 `accentText` в круге 96 `tintOf(primary)`, вопрос `h1` и пояснение `emptyText` — всё по центру.
  - Появление: масштаб 0,85 → 1 и проявление за 400 мс, при «уменьшить движение» — сразу.
  - Иконка для скринридера скрыта.
  - Иллюстраций-картинок (SVG, Lottie) в проекте нет, поэтому рисунок — иконка, как у `EmptyState`.
  - Образец в галерее («Обратная связь»). Снимок — отдельным файлом `test/feedback/step_hero_test.dart`, потому что снимки секций галереи дрейфуют и в задачах не перегенерируются.
- Экран шага (`intake/lib/presentation/status/status_view.dart`): тело по центру (`IntakeStepBody(isCentered: true)`), сверху `StepHero` с `AlgIcons.gavel`, ниже чипсы по центру (новый параметр `alignment` у `IntakeChoiceChips`, по умолчанию прежний `start`) и «Проверить в базе ФССП» по центру.
- Тексты — черновики под ⏳ Q55: `intakeStatusQuestion` «Что с исполнительным производством?», `intakeStatusExplanation` «От ответа зависят следующие вопросы анкеты. Не уверены — проверьте дело в базе ФССП по ссылке ниже.»
- Docs: `design.md` — строка `StepHero`; `design-documentation.md` — S4-status.

**«Мои подачи»** — по решению владельца оставлены как есть:
- шага подач в ветках «Не возбуждено» и «Окончено» нет;
- строка «Мои подачи» на S8 — внизу, видна при подачах у дела.

**Незначительное итерации 2** — doc-комментарий `PlanReplyTarget.submission` теперь говорит про подачу не раньше дня плана (`latestSince`, D62).

**Снимки, обновлены осознанно:** `status_empty`, `status_error`, `status_change_dialog` (новый вид шага под диалогом); новый `ui_kit/test/feedback/goldens/step_hero.png`.

**Проверка**
- `fvm dart run melos run analyze` — чисто, проверка кита — 844 файла без замечаний.
- `intake` 744: добавлен тест шага на 360 × 640 с шрифтом 1,6 без переполнения.
- `ui_kit`: `step_hero_test` зелёный. Падают те же 19 снимков дрейфа, что и до правки, в тех же файлах (badges, blocks, buttons, feedback, lists, navigation, submission_card, fonts, theme).
- На устройстве — не прогонялось. Тестировщику: шаг 1 анкеты — иллюстрация с анимацией появления, вопрос и пояснение по центру, чипсы и ссылка под ними; ошибка «Выберите, что с производством» под чипсами; маленький экран и крупный шрифт.
