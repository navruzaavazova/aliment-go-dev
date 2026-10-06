# Заметки разработки — AG-0019

Ветка `feature/AG-0019`, 6 коммитов поверх `03de1b2`.

## Что сделано
- **Коммит 1 `contract:` (шаги 1–4), `0348168`.**
  - В `openapi.yaml` у `Facts.submissions[]` новое поле `refusal_kind`: `unmotivated | motivated | null`, `x-pii: false`.
  - В `alimony_core`: enum `RefusalKind` с `unknown` и поле `Submission.refusalKind`.
  - Решение D59 в `decisions.md`, правка `architecture.md` §7.2–7.3.
  - `schema_version` остаётся `1`, как требует D44.
- **Коммит 2 `reference`, шаги 5–6, `66bec52`.** У документа каталога появилось поле `category` (nullable) — в DTO, сущности и маппере. Кэш, записанный до этой задачи, читается и не стирается.
- **Коммит 3 — домен анкеты, шаги 7–11, `bf72b68`.**
  - `IntakeDraft.submissions` — подачи в черновике анкеты.
  - `SaveSubmissionsUseCase`: только записывает черновик на устройство — без отправки и без отметки шага пройденным.
  - `SubmissionRules`: какие документы делят отказ на два вида и как меняется ответ при смене документа.
  - `FactsPatchMapper` отдаёт `submissions` целиком, если шаг 5 пройден.
- **Коммит 4а — форма, выбор документа и навигация (шаги 12–14, 17–20), `940539e`.**
  - Форма подачи S4.5b: `SubmissionForm`, `SubmissionFormBloc`, вид и диалог удаления.
  - Временный выбор документа: `DocumentPickerBloc` и плоский список каталога.
  - Роутеры `SubmissionFormRouter` и `DocumentPickerRouter`.
  - В навигации: две обёртки экранов, три реализации роутеров, роуты `/intake/submission/document` и `/intake/submission` без гарда.
  - Тексты в ARB.
- **Коммит 4б — список S4.5 (шаги 12, 15, 16), `fb6bbf9`.**
  - В `IntakeFlowRouter` добавлены `addSubmission` и `editSubmission`.
  - `SubmissionsBloc`: подачи из черновика, названия из каталога, запись итога формы в черновик, тост при ошибке записи.
  - Вид «список» со статусами ответа (пилюлями).
  - Подпись главной кнопки зависит от того, есть ли подачи.
- **Коммит 5, шаги 21–22.**
  - `bfac2c6` — в каталоге Mockoon документы 53–56 с категориями `koap_5_35_1` и `uk_157`, версия каталога `v2`.
  - `1ebba73` — документация: `design-documentation.md` (S4.5, S4.5a, S4.5b), `open-questions.md` (Q47, Q48, Q24 (7)), `followups.md` §15, `CLAUDE.md`.

## Отклонения от плана
| Пункт плана | Что сделано вместо | Почему |
|---|---|---|
| Шаг 12: отдельный `SubmissionsRouter` или расширение `IntakeFlowRouter` | Расширен `IntakeFlowRouter`; `IntakeFlowView` передаёт роутер в `SubmissionsScreen` | Роутер у оболочки анкеты уже есть. Отдельный роутер пришлось бы так же передавать через оболочку |
| Шаг 12: у выбора документа `openForm` и `finish`, у формы `changeDocument` и `finish` | У выбора документа один метод `pick` и две реализации в навигации: для новой подачи (открывает форму и закрывается с её итогом) и для «Изменить» (возвращает документ). У формы добавлены `confirmDelete` и `close` | Экран выбора не знает, откуда его открыли. Каждый экран закрывает только себя, поэтому запасной вариант с вложенным стеком не понадобился |
| Шаги 13, 15: блоки вызывают `CatalogRepository.get()` | Блоки ходят через `LoadCatalogUseCase` | По правилам проекта фичи обращаются к репозиторию через use case (как `LoadPlanUseCase`) |
| Шаг 17: зарегистрировать `CatalogRepository` в DI анкеты | Регистрация не нужна: `getIt<CatalogRepository>()` берётся из корня (`ReferenceDiModule`) | Справочники уже зарегистрированы в корне |
| Шаг 15: `SubmissionsBloc` открывает форму командами | Вид сам вызывает роутер и передаёт итог формы событием `SubmissionsFormFinishedEvent` | Команды шага (`IntakeStepCommand`) — закрытый тип, общий для всех шагов; новые команды пришлось бы обрабатывать во всех шагах |
| Шаг 14: «Удалить подачу» под кнопкой цвета `error` | Подпись-ссылка в `StickyActionBar` (`caption` и `captionLink`), цвет `accentText` | Ссылки цвета `error` в ките нет. Вопрос дизайнеру — Q24 (7) |
| Шаг 14: карточка документа с группой каталога | Название и «Изменить», без строки группы | В каталоге есть только коды категорий, названий групп нет. Q24 (7) |
| Шаг 13: шапка выбора документа — `ScreenHeader back` без подзаголовка | «Какой документ» · «Подача» | Шапка кита с «назад» требует подзаголовок (assert) |
| Шаг 15: строка подачи | Приватный `_SubmissionRow` в экране S4.5, а не компонент кита | Так в плане; подходящей строки в ките нет. По правилам проекта доменные шаблоны живут в ките — перенос записан в `followups.md` §15 |
| Шаг 21: поднять версию каталога, «чтобы кэш перечитался» | Версия поднята до `v2`, но кэш она сама не сбрасывает | `CatalogRepositoryImpl` перечитывает кэш, только если он старше суток или в нём нет нужного id. На устройстве с уже скачанным каталогом нужно очистить данные приложения |

## Ключевые решения
- **`SaveSubmissionsUseCase` берёт указатель анкеты из хранилища.** В `IntakeSession.draft` поле `step` не обновляется — его в хранилище двигает `SaveIntakeStepUseCase`. Иначе запись подачи вернула бы анкету на старый шаг. Тот же приём, что у режима `editBlock`.
- **Форма ничего не сохраняет.** На вход — `SubmissionFormArgs.create(item)` или `.edit(submission, item)`, на выход — `SubmissionSaved` или `SubmissionDeleted`. Записывает только `SubmissionsBloc`. Форму можно переиспользовать в S9.
- **Даты формы хранятся строками и проверяются только по «Сохранить»**, как в анкете (`IntakeInput`).
  - «Дата подачи» лично и «Дата отправки» почтой — одно поле `submittedAt`. Поэтому при переключении «почтой → лично» дата отправки остаётся датой подачи.
  - Лично `delivered_at` = `submitted_at`.
  - Скрытые поля не проверяются: дата вручения у подачи лично и дата ответа без ответа.
- **Порядок дат:** вручение не раньше отправки; ответ не раньше вручения, а лично — не раньше подачи. Даты, совпадающие день в день, допустимы.
- **Правка подачи с `reply` или `unknown`:** ответ в форме не выбран, при сохранении — ошибка `responseMissing`. Форма такие значения не пишет, путь практически недостижим.
- **Ответ с видом отказа** — запись Dart `SubmissionAnswer = (response, refusalKind)`. Варианты ответа (`answers`) строятся по `category` документа.
- **Каталог на S4.5 не загрузился** — строки остаются с id и пометкой «документа нет в каталоге». После записи, если какого-то названия нет, каталог запрашивается снова.

## Затронутые файлы
- **Контракт и docs:** `docs/api/openapi.yaml`, `docs/decisions.md` (D59), `docs/architecture.md`, `docs/design-documentation.md`, `docs/open-questions.md`, `docs/followups.md`, `CLAUDE.md`.
- **`modules/alimony_core`:** `models/enums/refusal_kind.dart` (новый), `models/submission.dart`, `alimony_core.dart`, тесты `enums_test`, `facts_test`.
- **`modules/reference`:**
  - код: `data/dto/catalog_response.dart`, `data/mapper/catalog_mapper.dart`, `domain/entities/catalog.dart`;
  - тесты: `catalog_repository_impl_test`, `catalog_remote_data_source_test`, фикстура.
- **`modules/intake`:**
  - домен и данные: `domain/entities/intake_draft.dart`, `domain/submission_rules.dart` (новый), `domain/usecases/save_submissions_use_case.dart` и `load_catalog_use_case.dart` (новые), `data/mapper/facts_patch_mapper.dart`;
  - экраны: `presentation/submission_form/*` (новый), `presentation/document_picker/*` (новый), `presentation/submissions/*`, `presentation/flow/intake_flow_view.dart`;
  - общее: `presentation/shared/intake_error*.dart`, `presentation/shared/intake_dialogs.dart`;
  - роутеры, DI и прочее: `router/*`, `di/intake_di_module.dart`, `intake.dart`, `pubspec.yaml` (+`reference`);
  - тесты и тестовая обвязка `test/support/*`.
- **`modules/navigation`:**
  - обёртки: `screen_wrappers/submission_form_screen_wrapper.dart`, `submission_document_picker_screen_wrapper.dart`;
  - роутеры: `router_impls/submission_form_router_impl.dart`, `new_submission_document_picker_router_impl.dart`, `change_document_picker_router_impl.dart`, `intake_flow_router_impl.dart`;
  - граф: `routes/app_router.dart` и сгенерированный `.gr.dart`;
  - `pubspec.yaml`: `reference` перенесён в обычные зависимости, `alimony_core` добавлен в тестовые;
  - тесты: `routes/submission_flow_test.dart` (новый), `intake_flow_test.dart`, `app_router_test.dart`, `support/fake_catalog.dart` (новый).
- **`packages/common_base`:** `app_ru.arb` и сгенерированная локализация.
- **`mockoon/alimentgo_mock.json`.**

## Проверка
- `fvm dart run melos run analyze` — весь workspace чистый: dart, dcl, bloc, l10n и правило кита.
- Тесты:
  - `alimony_core` — 47;
  - `reference` — 27;
  - `plan` — 112;
  - `intake` — 379;
  - `navigation` — 77;
  - приложение (`fvm flutter test`) — 49.
- Полный `fvm dart run melos run test` целиком не запускался — прогоняла затронутые пакеты по отдельности.
- **Golden-снимки, только новые и осознанные (D48, светлая тема):**
  - `intake/test/presentation/submission_form/goldens/` — 5 снимков: лично, почтой с правкой, КоАП с мотивированным определением, ошибка даты, подтверждение удаления;
  - `intake/test/presentation/document_picker/goldens/` — список, ошибка;
  - `intake/test/presentation/submissions/goldens/submissions_list.png` — все виды ответа.

  Существующие снимки не переснимались. Все новые сверены глазами с кадрами `docs/AG-0019 Экраны.dc.html`.
- **На устройстве — не прогонялось. Для тестировщика это блокер.** Не проверено против Mockoon:
  - S4.5 → выбор документа → форма → S4.5 → S5;
  - документы КоАП и УК;
  - правка и удаление;
  - подачи после перезапуска;
  - офлайн с кэшем каталога и без него.

  Перед прогоном очистить данные приложения — иначе кэш каталога `v1` не покажет документы 53–56 (см. отклонения).
- **Харнесс:** не запускался. Промпт, `TurnValidator` и `Pseudonymizer` в коде ещё не существуют, ключа модели нет (⏳ Q1).

## Ревьюверу смотреть особо
- **`NewSubmissionDocumentPickerRouterImpl.pick`.** Выбор документа ждёт итог формы и закрывает себя через `router.maybePop(result)`. `context` берётся до `await` — проверить, что после закрытия формы роутер тот же. Покрыто `submission_flow_test`.
- **`SubmissionsBloc._onFormFinished`.**
  - Ветка `(SubmissionDeleted(), null)` молча выходит.
  - После неудачной записи название подгружается по старому списку — так и задумано.
- **`SubmissionFormBloc` и `IntakeDiModule`** открываются из роутов поверх анкеты. Скоупы считают ссылки, и `SubmissionFormBloc` из скоупа берёт только `Clock`, но если открыть форму без анкеты под ней (из S9), поднимется весь `IntakeDiModule`.
- **`SubmissionForm.toSubmission`** бросает `StateError`, если форма не проверена. Вызывается только после `validate`.
- **Новые ошибки в `IntakeError`** (общий enum анкеты): `submittedAtMissing`, `deliveredAtMissing`, `deliveredBeforeSent`, `responseBeforeDelivered`, `responseAtMissing`, `responseMissing`, `refusalKindMissing`.
- **S4.5 теперь при открытии ходит за каталогом.** Из-за этого в `intake_flow_test` пришлось подменить каталог (`useFakeCatalog`): фейковый сервер не отвечает на `get`.

## Известные ограничения / TODO
- **Два вида отказа работают только на моке.** В каталоге клиента v1 нет `category` (⏳ Q47 (3)).
- **Выбор документа временный** — плоский список без групп и поиска, до AG-0020.
- **Подача без шаблона (S4.5b-free)** — ⏳ Q48. **«По существу» и «частично»** — ⏳ Q47 (1).
- **Отправка подач на сервер.** Подачи, изменённые после S5, уходят только со следующей «К описанию ситуации» или фоновой отправкой при входе в анкету (`followups.md` §15).
- **Черновые тексты в ARB (⏳ Q24 (7)):** пустая «Дата ответа», не выбран ответ, не выбран вид отказа, «нет в каталоге», заголовок ошибки каталога. Подписи статусов ОТКАЗ, ОПРЕДЕЛЕНИЕ, ВЫПОЛНЕНО — ⏳ Q23.
- **Диалог удаления:** иконка `error` и кнопка `primaryGlow` из кита вместо `delete` и `primary` из макета — вопрос дизайнеру, кит не трогали.
- **Правка шага из S3 (`editBlock`)** вне задачи.

## Исправления по ревью/тестам (итерация 1)

Коммит `f41828e`.

- **Важное — вид отказа терялся при правке без категории документа.** Исправлено в `SubmissionForm`:
  - новое поле `isSplitWithoutCategory`. Ставится в `fromArgs` по самой подаче: `refusalKind != null`;
  - `isRefusalSplit` берёт категорию документа, а если её нет — это поле. Без категории — значит, документа нет в каталоге или кэш каталога записан до AG-0019;
  - решение принимается при открытии формы и дальше не меняется: выбор другого ответа не переставляет варианты;
  - `withDocument` с документом из каталога решает по его категории, как раньше.

  Дополнительно S4.5 не открывает правку, пока идёт первая загрузка каталога (следующий пункт).
  Тесты в `submission_form_test` (группа «Ревью, итерация 1»):
  - документа нет в каталоге — «Мотивированное определение» отмечено и сохраняется как есть;
  - документ без `category` — вид отказа сохраняется;
  - смена ответа не меняет состав вариантов;
  - подача без вида отказа и без категории — отказ один.
- **Незначительное 1 — мигание «нет в каталоге».** Исправлено:
  - в `SubmissionsState` добавлен флаг `isLoadingCatalog`. Он стоит, пока идёт первая загрузка каталога на входе в шаг, и только если подачи есть;
  - пока флаг стоит, S4.5 показывает `Spinner` вместо строк, поэтому строку не тапнуть до загрузки названий;
  - когда загрузка закончилась, удачно или нет, флаг снимается. Без каталога строки показывают id с пометкой «нет в каталоге», правка работает благодаря первому пункту;
  - повторные подгрузки после записи подачи спиннер не показывают.

  Тесты: `submissions_bloc_test` (каталог грузится, каталог не загрузился, подач нет) и `submissions_view_test` (спиннер до каталога, затем строки).
- **Незначительное 2 — при неудачной записи подачи введённое теряется.** Осознанно не исправляла, чекбокс не отмечен. Так ведут себя все шаги анкеты: сбой записи в `SecureStorage` редкий, а человек видит тост «Не удалось сохранить черновик». Чтобы введённое не терялось, форму пришлось бы держать открытой до записи: она ждала бы черновик и перестала бы быть независимым компонентом для S9. Если понадобится — отдельной задачей.
- **Незначительное 3 — полный прогон тестов.** `fvm dart run melos run test` завершается с exit 1:
  - падают только golden-снимки `ui_kit` (+301 −16) и `auth` (+271 −27), все с дрейфом рендера шрифтов 0,01–0,02 %. Задача эти модули не трогала — это не регрессия (`followups.md` §9, «Красные снимки»);
  - остальные 13 пакетов зелёные: `core_contracts` 30, `alimony_core` 47, `network` 75, `reference` 27, `case_data` 74, `common_base` 88, `plan` 112, `debug_service` 76, `tokens` 35, `situation` 115, `turn` 120, `navigation` 77, `intake` 387;
  - тесты приложения в корне melos не запустил из-за этого падения; отдельный `fvm flutter test` — 49, зелёные.

  `fvm dart run melos run analyze` — exit 0.
- **На устройстве** по-прежнему не прогонялось — блокер для тестировщика, как в разделе «Проверка».
