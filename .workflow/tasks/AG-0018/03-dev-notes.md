# Заметки разработки — AG-0018

## Что сделано
- **Шаг 1 · домен `situation`** (`dbf7d4b`). `appendAssumptionCorrection(text, assumption)` и константа
  `assumptionCorrectionPrefix = 'Неверно: '` в `domain/situation_message.dart`. Хвост текста срезается,
  дописываются пустая строка и «Неверно: {допущение}». Если строка уже есть, текст не меняется.
  Пустое поле → только строка, пустое допущение → текст как был. Unit-тесты — в `situation_message_test.dart`.
- **Шаг 2 · S5** (`30a7bf5`). В `SituationArgs.existing` появился `disputedAssumption`.
  `SituationBloc._onStarted` выбирает основу так: ввод пользователя → черновик (текст и чипсы) →
  `previousText` без чипсов. Для «Это не так» к основе дописывается строка, затем `SituationSetTextCommand`
  (view ставит курсор в конец). Удалены `SituationPreviousInsertedEvent`, `SituationState.previousText` /
  `showsPrevious`, кнопка во view и ключ ARB `situationPrevious` (l10n перегенерирован). Тесты блока
  (группа «Вход с S8») и view; golden `situation_previous.png` удалён, добавлен `situation_correction.png`.
- **Шаг 3 · `plan`, домен** (`83a3889`). `PlanScreenData.situationText` берётся из `facts.situation?.text`
  в `PlanGrouping.build`, тест — в `plan_grouping_test.dart`.
- **Шаги 4–5 · S8 и навигация** (`d27edee`).
  - Новые события `PlanSituationChangedTapped` и `PlanAssumptionWrongTapped(assumption)`;
    `PlanEditAnswerTapped` остался. Все три ведут в `_editSituation`: дело и прошлый текст берутся из
    плана или стопа, команда `PlanEditSituationCommand` получила поле `disputedAssumption`.
  - `PlanStubTapped` и `PlanStubAction` удалены.
  - `PlanRouter.editSituation` принимает `disputedAssumption`, а `PlanRouterImpl` открывает S5 через
    `root.push`, а не `replaceAll`.
  - Тесты: bloc, view, `plan_flow_test` (три входа плюс полный круг до S8 v2).
- **Шаг 6 · Mockoon** (`2ae9c86`). Добавлен роут `GET …/turns/mock-ready-v2`: три `processing`, затем
  `ready`, план `version: 2`, другое резюме, допущения нет. В `POST …/turns` правило «`message` содержит
  `Неверно:`» → `mock-ready-v2` стоит перед «Ход принят». `docs/install.md` обновлён.
- **Шаг 7 · доки** (`33a3924`). Добавлены D58, Q45, Q46 и followups §14; Q30 закрыт (✅ D58).
  Обновлены строки S5 и S8 в `design-documentation.md` и `CLAUDE.md` (прогресс, D1–D58, Q1–Q46).
- **Шаг 8 · проверка** — см. «Проверка».

## Отклонения от плана
| Пункт плана | Что сделано вместо | Почему |
|---|---|---|
| Шаги 4 и 5 отдельными коммитами | один коммит `plan, navigation` | после шага 4 `PlanRouterImpl` не компилируется (сигнатура `editSituation`): отдельный коммит оставил бы в истории красную сборку |
| Шаг 1: «текст уже содержит эту строку» | сравнение построчно, без пробелов по краям | подстрока ложно сработала бы на «Неверно: X» внутри «Неверно: X и Y»; согласовано с пользователем |
| Шаг 5: «S5 → Разобрать → `[Cases, Turn]` — не дублировать, если покрыто» | в `plan_flow_test` добавлен полный круг «Это не так» → S5 → S6 → S8 v2 → «назад» → S3 | в `situation_flow_test` S5 открывается со списка дел, а не поверх S8. Нужно было проверить, что S8 снимается со стека вместе со своим DI-скоупом и что `message` доходит до сервера со строкой «Неверно» |

## Ключевые решения
- **Предзаполнение не взводит `_isDraftDirty`.** Блок эмитит состояние напрямую, минуя `_onInput`, поэтому
  черновик появляется только после ввода. Если уйти «назад» без ввода, текст соберётся заново и строки
  «Неверно» по разным допущениям не накапливаются.
- **Ввод важнее черновика.** Если пока читался черновик пользователь уже начал печатать
  (`state.text.isNotEmpty`), ничего не подставляется, как и раньше.
- **Чипсы при предзаполнении** восстанавливаются только из черновика. Прошлый текст подставляется
  без отметок: его строки уже лежат в тексте (Q31).
- **Префикс `Неверно: ` — константа в домене, не ARB**: прецедент D49, `message` не зависит от локали.
  Формулировка остаётся открытой — ⏳ Q45.
- **`_editSituation` молча ничего не делает, если нет ни плана, ни стопа.** На скелете и на ошибке кнопок
  нет, так что такое нажатие возможно только в гонке.

## Затронутые файлы
- `modules/situation`: `lib/domain/situation_message.dart`, `lib/domain/entities/situation_limits.dart`
  (комментарий), `lib/presentation/situation_args.dart`, `lib/presentation/bloc/situation_{bloc,event,state,command}.dart`,
  `lib/presentation/situation_view.dart`; тесты `test/domain/situation_message_test.dart`,
  `test/presentation/bloc/situation_bloc_test.dart`, `test/presentation/situation_view_test.dart`,
  `test/presentation/situation_golden_test.dart`, `test/support/situation_harness.dart`;
  golden `situation_correction.png` (новый), `situation_previous.png` (удалён).
- `modules/plan`: `lib/domain/entities/plan_screen_data.dart`, `lib/domain/plan_grouping.dart`,
  `lib/presentation/bloc/plan_{bloc,event,command}.dart`, `lib/presentation/plan_view.dart`,
  `lib/router/plan_router.dart`; тесты `plan_grouping_test.dart`, `plan_bloc_test.dart`, `plan_view_test.dart`,
  `support/plan_harness.dart`, `support/download_fixture.dart`.
- `modules/navigation`: `lib/router_impls/plan_router_impl.dart`, `test/routes/plan_flow_test.dart`.
- `packages/common_base`: `lib/localization/app_ru.arb` и сгенерированные `app_localizations*.dart`.
- `mockoon/alimentgo_mock.json`.
- `docs/decisions.md`, `docs/open-questions.md`, `docs/design-documentation.md`, `docs/followups.md`,
  `docs/install.md`, `CLAUDE.md`.

## Проверка
- `fvm dart run melos run analyze` → exit 0: analyzer, `dart_code_linter`, `bloc_lint`, l10n, `check_ui_kit` чистые.
- `fvm dart run melos run test`:
  - `situation` +115, `plan` +112, `navigation` +72, `intake` +295, `turn` +120, `case_data` +74,
    `common_base` +88, `debug_service` +76, `network` +75, `alimony_core` +46, `tokens` +35, `core_contracts` +30,
    `reference` +25 — всё зелёное;
  - `auth` (−27) и `ui_kit` (−16) падают на golden с расхождением 0,01%. Это давний дрейф рендеринга:
    `ui_kit` падает так же (−16) на базовом `a66a55e`, пакеты задача не трогала;
  - корневое приложение скрипт пропускает, потому что `&&` обрывается на упавших пакетах. Отдельно
    `fvm flutter test` → +49, зелёные.
- Golden обновлены осознанно: удалён `situation_previous.png`, сгенерирован `situation_correction.png`
  (прошлый текст, пустая строка, «Неверно: …»; снимок просмотрен глазами). Остальные снимки S5 и S8 не менялись.
- **На устройстве не прогонялось — блокер для тестировщика.** Сценарий на Mockoon (`FLAVOR=dev`):
  1. S8 → «Ситуация изменилась» → S5 с прошлым текстом мок-дела, курсор в конце → «назад» → та же S8;
  2. то же на S8-wait (текст с `wait`) и на S8-stop («Изменить ответ»);
  3. «Это не так» → в поле строка «Неверно: Исходим из того…» → «Разобрать» → S6 со стадиями → S8, в резюме
     «Должник работает официально…», допущения нет → «назад» → S3;
  4. повторное «Это не так» после ввода и «назад» строку не дублирует.

  В тексте не должно быть слов сценариев (`wait`, `stop`, `slow`…): они перехватывают правило `Неверно:`.
- **Харнесс не запускался.** `PromptBuilder` и харнесса ещё нет, ключа модели тоже (⏳ Q1). Понимает ли
  модель «Неверно:» как опровержение, не проверено — followups §14.

## Ревьюверу смотреть особо
- `SituationBloc._onStarted`: порядок «ввод → черновик → прошлый текст», чипсы только из черновика,
  предзаполнение идёт мимо `_onInput`.
- `appendAssumptionCorrection`: дубль ищется построчно с `trim()`. Если пользователь дописал текст
  в ту же строку после «Неверно: X», это уже не дубль, и при следующем входе допишется вторая строка. Принято.
- `PlanRouterImpl.editSituation` → `push`: под S5 живёт S8 вместе с блоком и DI-скоупом `PlanDiModule`.
  Снимаются они при `replaceAll` на S6; покрыто тестом полного круга в `plan_flow_test`.
- `plan_flow_test`: `SituationDraftRepositoryImpl.resetQueue()` вызывается внутри тела теста, а не в `setUp`.
  В `setUp` очередь живёт вне fake-зоны `testWidgets`, и чтение черновика зависает (поле пустое).
- Правило Mockoon `Неверно:` стоит после сценариев по ключевым словам: слова сценариев в тексте важнее.

## Известные ограничения / TODO
- Формулировка «Неверно: » — ⏳ Q45; строка [ФОРМАТ] и golden-кейс харнесса — followups §14.
- Сравнения версий плана на S8 нет — ⏳ Q46; истории версий S10 нет (`listTurns` — `draft`).
- Вход «Ситуация изменилась» с S3 и пометка «план устарел» — задача S3 (followups §13).
- Текст растёт от хода к ходу и упирается в 2000, а старые строки «Неверно» остаются в `situation.text`
  навсегда — followups §14.
- В мок-деле `situation.text` статичный: на устройстве второй вход снова подставит исходный текст мока.
