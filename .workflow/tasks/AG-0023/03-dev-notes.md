# Заметки разработки — AG-0023

Две ветки — два PR. PR A `feature/AG-0023` уже вмержен в `staging` (#17). PR B `feature/AG-0023-b`
от обновлённого `staging`, в нём шесть коммитов, не запушен.

## Что сделано

### PR A — контракт, данные, форма, моки (шаги 1–6)
- **Контракт** (`docs/api/openapi.yaml`, отдельный коммит `contract:`), D63, сноски в D14 и D62:
  - `facts.submissions[].id` — uuid от сервера, `x-pii: false`; `patchCaseFacts` сохраняет `id`
    и присваивает его подачам без `id`;
  - `Case.submission_tracks` / `SubmissionTrack`;
  - `PUT` и `DELETE /cases/{id}/submissions/{submission_id}`, ответ `200` + `Case`;
  - почтой `delivered_at` может быть `null`. Всё в `proposed`.
- **`alimony_core`:** `Submission.id` (`includeIfNull: false`). `DeadlineResolver.dueAfterDelivery`
  считает и `calendar_days`.
- **`case_data`:**
  - `SubmissionTrack` с енамами, DTO и маппер; `Case.submissionTracks`, `Case.trackOf`;
  - `CaseRepository.updateSubmission` и `deleteSubmission`: `404` → `SubmissionGoneFailure`, `422` → `FieldValidationFailure`;
  - `SubmissionTracksSummary` (вкладки, счётчики, ближайший срок), `SubmissionTab`, `SubmissionDue`.
- **`intake` — форма S4.5b:**
  - sealed `SubmissionFormSource`: `IntakeCreate/IntakeEdit/PlanMark/CaseCreate/CaseEditSource`;
    у `SubmissionFormArgs` добавлены `fromCase` и `editInCase(…, track, focus)`;
  - новые итоги формы `SubmissionUpdated`, `SubmissionRemoved`, `SubmissionGone`;
  - почтой без вручения — валидно везде, ошибка `deliveredAtMissing` и её ARB-ключ удалены;
  - подпись срока `SubmissionDueCaption` четырёх видов (§6.1): из плана — по шагу, в правке — из трека,
    пока поля срока не меняли;
  - фокус при открытии: блок ответа или дата вручения;
  - удаление из дела: `ConfirmDialog` со своим текстом, загрузка, тост сети;
  - `UpdateSubmissionUseCase`, `DeleteSubmissionUseCase`.
- **Mockoon:** 11 подач во всех состояниях и незнакомое (`subs-sent`, `subs-none`, `gone`). `PUT` и
  `DELETE` хранят состояние в глобальных переменных Mockoon, `stale` ставится по D63. Проверено curl-ом
  через `mockoon-cli 9.9.0`, маркеры описаны в `docs/install.md`.
- **Доработка по ходу:** S9 временно считала срок только в рабочих днях. В PR B это заменено треками.

### PR B — экран, входы, S9, документация (шаги 7–13)
- **Кит:**
  - `SubmissionCard` (слоты SPEC §3.3) и `SubmissionCardSkeleton`;
  - `SectionLinkCard` — строка входа;
  - `GlassPanel.borderColor`;
  - шиммер `PlanSkeleton` вынесен в `SkeletonShimmerLine`;
  - assert правила 4 у `StickyActionBar` разрешает пару `secondary`;
  - секция галереи «Карточка подачи» и golden-снимки.
- **`modules/submissions`:**
  - `LoadMySubmissionsUseCase`, `MySubmissionsBuilder` (вкладки и сортировки §2, шаг плана у выхода
    «в плане»);
  - `SubmissionCardMapper` (тексты §3 и §6);
  - `MySubmissionsBloc`, экран со всеми состояниями §2.1, роутер `MySubmissionsRouter`.
- **`plan`:** `SubmissionsEntry` в `PlanScreenData`, строка над шагами, `PlanRouter.openSubmissions`;
  если подачи меняли — план перечитывается.
- **`documents`:**
  - `DocumentTarget.entry` (план / «Мои подачи» / каталог) и `turnId`; `caseTitle` и `track` в итогах загрузки;
  - вариант «из каталога»;
  - «Ответ до» и тост — из трека; тост `success`, у суток «Решение ждём»;
  - плашка «Отметить» по §6.1, плашка «Мои подачи» на S9-submitted;
  - «Скачать .docx» у поданного — `secondary`.
- **`navigation`:**
  - `MySubmissionsRoute` (`/submissions`, под гвардом) и `MySubmissionsRouterImpl` — переводит итог формы в типы `submissions`;
  - `CaseSubmissionDocumentPickerRouterImpl`, у `SubmissionDocumentPickerRoute` есть `caseId`;
  - `turnId` в `PlanRouterImpl` и `DocumentRoute`.
- **ARB:** тексты SPEC §6 и §6.1, подписи строки на S8, тексты S9.
- **Документация:**
  - `design-documentation.md`: строка «Подачи», S4.5b, S8, S9;
  - `design.md`: `SubmissionCard`, `SectionLinkCard`, правило 4, `Toast success`;
  - D63 дополнен решениями по входам и S9; Q23 закрыт частично, обновлён Q24, новые Q53 (клиент) и Q54 (бэкенд);
  - followups §17 и новый §18; `CLAUDE.md`.

## Отклонения от плана
| Пункт плана | Что сделано вместо | Почему |
|---|---|---|
| Классы и роут экрана `Submissions*` | `MySubmissions*` (модуль — `submissions`) | у `intake` уже есть `SubmissionsScreen/Bloc/State/View` (S4.5); согласовано |
| Источники формы `IntakeCreate`, `FromPlan`… | `IntakeCreateSource`, `PlanMarkSource`, `CaseCreateSource`, `CaseEditSource`… | голое `FromPlan` и подобные имена легко спутать |
| `confirmDelete` с датой и флагом выхода | отдельный метод `SubmissionFormRouter.confirmCaseDelete` | у анкеты свой текст, без неявного переключения по `null` |
| Маркеры мока в `mockoon/docs/install.md` | `docs/install.md` | файла `mockoon/docs/install.md` нет |
| Мок «без состояния, заготовки по маркерам» | `PUT`, `DELETE`, отметка подачи с состоянием в глобальных переменных Mockoon | так сценарии из анализа проходят на устройстве |
| Q24 закрыть в PR A | Q24 не закрыт: отмечены решённые пункты (9), добавлены черновики (10) | Q24 — общий список черновиков дизайнеру, а не один вопрос |
| Q23 закрыть | ✅ в части «Мои подачи»; словарь статусов документа и дела — ⏳ к S3 | ответа на словарь для S3 нет |
| Галерея — в `patterns_section` | своя секция `SubmissionCardsSection` | не перегенерировать три снимка «Доменных паттернов» и не раздувать их холст |
| `SubmissionsTarget(caseId, turnId?)` | плюс `caseTitle` | у шапки `back` подзаголовок обязателен, а пока дело грузится, названия нет; оба входа название знают |
| `editSubmission(context, {…6 параметров})` | `editSubmission(context, SubmissionEditRequest)` | фатальное предупреждение метрик о числе параметров |
| — | `SectionLinkCard` в ките | строка входа нужна и на S3; геометрия из `#s8entry` |
| — | шиммер `PlanSkeleton` → `SkeletonShimmerLine` | общий для двух скелетов, снимок `PlanSkeleton` не изменился |

## Ключевые решения
- Контракт — без `contract_version` по D44, как D61 и D62. Анализ просил новую версию — это расходилось с D44.
- **Форма:**
  - `isSaving` закрывает форму и при сохранении, и при удалении: кнопка в загрузке, «назад» и ссылка «Удалить» не действуют;
  - подпись срока из трека показывается, только пока срок идёт (`waiting`/`check` — от вручения,
    `appeal` — от ответа) и пока поля, от которых он зависит, совпадают с открытыми. Вернул значение — подпись вернулась.
- **Выход «в плане»** открывает S9 со шагом, найденным в `plan.steps` по `exit_template_id`. Документ
  есть в плане, но не в шаге — S9 «Документ плана». Хода нет — S9 «из каталога».
- **Тост отметки на S9** берёт трек **последней** подачи дела: `addSubmission` дописывает в конец (D62).
  Клиентский `DeadlineResolver` из `DocumentBloc` убран.
- **Тихое обновление «Мои подачи»** (после формы и S9) ошибку сети не показывает — список остаётся.
  `404` дела показывает всегда.
- **Строка на S8:** «ждут ответа» = `waiting` + `check` + `in_transit`. Нет ни ждущих, ни срока — без подписи.

## Затронутые файлы
- `docs/api/openapi.yaml`, `docs/decisions.md` (D63, D14, D62), `docs/design-documentation.md`, `docs/design.md`,
  `docs/open-questions.md`, `docs/followups.md`, `docs/install.md`, `CLAUDE.md`
- `modules/alimony_core`: `models/submission.dart`, `domain/deadline_resolver.dart`
- `modules/case_data`: `submission_track*`, `submission_tab`, `submission_due`, `submission_tracks_summary`,
  `submission_gone_failure`, `case.dart`, `case_response.dart`, `case_mapper.dart`, `case_urls.dart`,
  `cases_remote_data_source.dart`, `case_repository*.dart`
- `modules/intake`: `presentation/submission_form/*`, `submission_due_caption.dart`, `shared/intake_dialogs.dart`,
  `shared/intake_error*.dart`, `{update,delete}_submission_use_case.dart`, `submission_form_di_module.dart`,
  `submission_form_router.dart`, `intake.dart`
- `modules/submissions` — новый модуль
- `modules/plan`: `submissions_entry.dart`, `plan_screen_data.dart`, `plan_grouping.dart`, `load_plan_use_case.dart`,
  `bloc/*`, `plan_view.dart`, `plan_router.dart`
- `modules/documents`: `document_target.dart`, `document_outcome.dart`, `load_document_use_case.dart`, `bloc/*`,
  `document_view.dart`, `document_router.dart`, `document_di_module.dart`
- `modules/ui_kit`: `cards/submission_card*.dart`, `cards/section_link_card.dart`, `cards/glass_panel.dart`,
  `cards/plan_skeleton.dart`, `feedback/skeleton_shimmer_line.dart`, `sheets/sticky_action_bar.dart`, галерея
- `modules/navigation`: `my_submissions_*`, `case_submission_document_picker_router_impl.dart`,
  `plan_router_impl.dart`, `document_router_impl.dart`, `submission_form_router_impl.dart`, врапперы,
  `app_router.dart` и `.gr.dart`
- `packages/common_base/lib/localization/app_ru.arb` и сгенерированные файлы
- `mockoon/alimentgo_mock.json`, корневой `pubspec.yaml`

## Проверка
- `fvm dart run melos run analyze` — чисто (analyze, `dart_code_linter`, l10n, кит). WARNING метрик
  не фатальные; среди них `PlanGrouping.build` — 7 параметров после `submissionsEntry`.
- `fvm dart run melos run test`:

  | Пакет | Тестов |
  |---|---|
  | core_contracts | 30 |
  | network | 75 |
  | alimony_core | 65 |
  | case_data | 114 |
  | reference | 34 |
  | common_base | 95 |
  | debug_service | 76 |
  | documents | 100 |
  | plan | 134 |
  | tokens | 35 |
  | navigation | 83 |
  | situation | 115 |
  | submissions | 61 |
  | turn | 120 |
  | intake | 478 |
  | приложение | 49 |

  Красные только известные дрейфующие goldens: `auth` −27, `ui_kit` −16. На чистом `staging`
  у `ui_kit` те же 16.
- Golden-снимки обновлены осознанно:
  - новые: `ui_kit` `submission_cards.png`, `submission_card_360.png`;
  - перегенерированы: `documents` `document_ready.png` (плашка без срока шага — «сохраним подачу в «Мои подачи»»),
    `document_submitted.png` (плашка «Мои подачи», «Скачать .docx» `secondary`).
- **На устройстве: не проверялось** — ни на симуляторе, ни на телефоне, ни в каком режиме. Для
  тестировщика это блокер. Сценарии на настоящем графе покрыты тестами `navigation`, мок проверен curl-ом.
- Харнесс: не нужен — модель, промпт и валидатор не тронуты.

## Ревьюверу смотреть особо
- **`MySubmissionsRouterImpl._outcomeOf`** — перевод итогов формы. `SubmissionAdded` и `SubmissionUpdated`
  оба становятся `SubmissionsCaseChanged`.
- **`SubmissionFormBloc._trackCaption`:** условия показа подписи из трека и сравнение
  `sameDeliveryAs` / `sameResponseAs` с исходной формой.
- **`LoadMySubmissionsUseCase`:**
  - ход грузится до первого успеха (`_isTurnLoaded`); дело из итога формы заменяет запомненное;
  - каталог запрашивается по `ensureIds` подач и выходов при каждой пересборке.
- **`DocumentBloc._onSubmissionsClosed`:** при изменениях S9 перечитывается целиком, со скелетом.
- **Assert правила 4 в `StickyActionBar`** теперь пропускает главное действие `secondary`, если
  companion тоже `secondary`. Это исключение, а не новая норма.
- **Мок:** большие шаблоны Handlebars с состоянием в `GET cases/{id}`, `POST/PUT/DELETE …/submissions`.
  Их генерировал скрипт, в репозитории его нет. Править вручную осторожно: `}}}` ломает парсер.

## Известные ограничения / TODO
- **Сроки и документы-выходы 🔒 не подтверждены клиентом** (Q53). Тексты карточек сделаны по таблице
  дизайнера. Бэкенд эндпоинты не подтвердил (Q54).
- **Черновики текстов (⏳ Q24 (10)):**
  - тост «Не удалось удалить подачу…»;
  - шапка формы «Подача · Мои подачи»;
  - тост «Этой подачи уже нет — список обновили»;
  - «Жалоба до D»;
  - у строки, где всё с ответом, подписи нет.
- **Отложено** (followups §18): баннер `stale` на S8, сведение сроков шагов S8 с треками, строка на S3,
  кэш офлайн, продление по 157 УК, `batch_id`, «Отметить» на S9 «из каталога», группа «Из плана» в S4.5a,
  перестройка плана по ответу, подсказка формы AG-0022 под пустой датой вручения.
- **Анкета не знает `id` от сервера.** Правка анкеты существующего дела присвоит подачам новые `id`,
  а правка с экрана по старому `id` даст `404` (тост и перечитать).
- **Ограничения мока:**
  - `id` подачам анкеты не ставит, у `POST cases` и `PATCH facts` треков нет;
  - сроки у изменённых подач приблизительные;
  - отмеченная подача одна на дело;
  - сброс — перезапуск Mockoon;
  - на устройстве `subs-sent` / `subs-none` включаются флажком «по умолчанию».
