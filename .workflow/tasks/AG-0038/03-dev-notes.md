# Заметки разработки — AG-0038

Ветка `feature/AG-0038` — **от `feature/AG-0037`**, а не от `staging`: AG-0037 ещё не влита, а `StepCard` с меткой блока и «Перейти к блоку» есть только в ней. После мержа AG-0037 — перебазировать на `staging`. Коммиты: `21ff71f` (кит), `d96f2d2` (plan, ARB), `12eb7d2` (docs), `94b09ef` (формат теста кита).

## Что сделано
- **Шаг 1 плана — `modules/ui_kit`:**
  - `SubmitBadge` — «ПОДАТЬ ДО»: тинт и граница primary, `accentText`, `edit_calendar` (П5, Д-143);
  - `StepNote` — плашка шага с тонами `lawyer` (жёлтый тинт, П7) и `neutral`: иконка, необязательный заголовок, текст, ссылка под текстом;
  - `StepChecklist` — чек-лист только для чтения: точки вместо чекбоксов, линия сверху;
  - `SiteButton` — «Открыть сайт», пилюля с `open_in_new`;
  - `StepAlternatives` — варианты «или»: тап раскрывает пояснение и документы варианта, повторный сворачивает; вариант без них не нажимается;
  - `CalmState` — «Действий не требуется»: круг `success`, `h1`, суть в `SummaryCard`.
  - У `StepCard` новые слоты `choice`, `links`, `notes`, `checklist`. Они стоят под документами в этом порядке: так совпадают все три кадра П7.
  - В `AlgIcons` добавлены `editCalendar` и `payments`.
  - Секция галереи `StepDetailsSection` (своя, чтобы снимок AG-0037 не рос).
- **Шаг 2 — `modules/plan`:**
  - `PlanStepItem.showsWaitBadge` заменён на `deadlineBadge: PlanDeadlineBadge {none, reply, submit}`. Вид считает `PlanGrouping.badgeOf(kind, dueDate)`.
  - Новые поля шага: `notes` (`PlanStepNote` с видом `lawyer` / `stateFee` / `other`), `checklist` (пункты клиента), `links` (без `unknown`), `alternatives` (`PlanAlternativeItem` со строками документов из каталога).
  - `PlanBlocks.checklistOf` ищет чек-лист сначала в блоке шага, потом во всём банке.
  - `PlanLinks`: интерфейс в `domain/services`, `PlanLinksImpl` в `data/service` (через `AppUrlLauncher`), регистрация в `PlanDiModule`. Экран получает сервис в `PlanView` из `PlanScreen`, как `DocumentView` получает `DocumentLinks`.
  - `PlanOutcome.PlanNoAction(data)` → `PlanScreenPhase.noAction` → `_NoActionContent`.
  - Шапка S8 вынесена в `_PlanHeader`, баннер завершённого дела — в `_CaseArchivedBanner`: их переиспользует новое состояние.
  - `LoadPlanUseCase`: в каталог (`ensureIds`) идут и документы вариантов «или».
- **Шаг 3 — ARB:** 12 строк. «Подать до {date}», «Нужна помощь юриста», «Что приложить», «или», подписи семи сайтов, «Действий не требуется». «Наш текст» помечен ⏳ Q72. «Как найти юриста» — существующий `planStopFindLawyer`.
- **Шаг 4 — документация:**
  - `design-documentation.md` (S8): шаг изнутри и «Действий не требуется»;
  - `design.md`: таблица бейджей, шесть компонентов, правило 1 про жёлтый с исключением, чек-лист экрана;
  - `decisions.md`: пункт про AG-0038 в D74;
  - `followups.md`: §27;
  - строка в `CLAUDE.md`.

## Отклонения от плана
| Пункт плана | Что сделано вместо | Почему |
|---|---|---|
| Госпошлина «нейтральным `InfoBanner`» | Новый `StepNote` с тоном `neutral` | У плашки шага по макету есть заголовок и ссылка под текстом; у `InfoBanner` — одна строка с действием справа, а тон `neutral` помечен в ките «не используется» |
| Плашка юриста (тон не указан) | Жёлтый **тинт** по макету П7; в `design.md` §7 правило 1 дополнено исключением | Правило «жёлтый только у срока» противоречило макету v3; плотный жёлтый остался только у срока — согласовано с пользователем |
| Анализ: «Подождите до {дата}» + «Осталось N из M» (П6) | Не делали, отложено в `followups.md` §27 | В шагах плана этого нет. Ожидание без блокировки уже работает (D73), а подмена заголовка модели и прогресс — новая логика. Согласовано |
| `PlanNoAction` — «суть модели и «Ситуация изменилась»» | `PlanNoAction(PlanScreenData)`, а не отдельный набор полей | Тот же `data` нужен для шапки, архива, «К текущему плану» и `_editSituation` в блоке — без второй ветки кода |

## Ключевые решения
- **«ПОДАТЬ ДО» — у любого шага не `wait` с посчитанной датой**, включая базовые и `StepKind.unknown`. Раньше такой шаг показывал строку «до {дата}» под телом — теперь бейдж. Так по D74; базовые планы тоже изменятся.
- **Плашки по `code`:**
  - `lawyer_required` — заголовок наш, текст модели, «Как найти юриста» (`PlanFindLawyerTapped`, как на S8-stop; работает и в режиме только чтения — это не ход);
  - `state_fee` — без заголовка: сумму знает только текст модели, а в макете она в заголовке;
  - незнакомый код — нейтральная справка `info`: текст модели не теряем (так в П7 выглядит «срок давности», а такого кода в контракте нет).
- **`no_action` ⇒ `PlanNoAction` только вместе с пустыми `steps`.** `no_action` с шагами нарушает контракт; валидатора нет, поэтому рисуем обычный план, чтобы шаги не потерялись.
- **«Действий не требуется» без плашки «план устарел»:** она дублирует единственную кнопку «Ситуация изменилась».
- **Документы вариантов «или» не входят в «Скачать все»** (`DownloadBundle` не трогали): путь не выбран — как у шагов-веток (D73).
- **Адреса `StepLink`** взяты из текста клиента в `rules/v1/special_blocks.md`; поиск ОСП — тот же адрес, что в `IntakeLinksImpl`. Для `rosim_regional` открывается общий `https://rosim.gov.ru`, пока нет ответа на Q72 (12).
- **Выбор «или» раскрывается только внутри кита** (`StatefulWidget`): выбор не сохраняется и в блок не попадает.
- **Прежняя версия:** вариантам «или» и шагу срок не считаем (бейджа нет), документы вариантов — со статусом `archived`, как у шага (D72).

## Затронутые файлы
- `modules/ui_kit/lib/`:
  - `badges/submit_badge.dart`, `buttons/site_button.dart`, `cards/step_note.dart`, `cards/step_checklist.dart`, `cards/step_alternatives.dart`, `feedback/calm_state.dart` — новые;
  - `cards/step_card.dart`, `theme/alg_icons.dart`, `ui_kit.dart`;
  - `gallery/sections/step_details_section.dart` — новый; `gallery/ui_kit_gallery_screen.dart`.
- `modules/ui_kit/test/patterns/`: `step_details_test.dart`, `step_details_golden_test.dart`, `goldens/step_details.png` — новые.
- `modules/plan/lib/`:
  - `domain/services/plan_links.dart`, `data/service/plan_links_impl.dart` — новые;
  - `domain/entities/plan_screen_data.dart`, `domain/entities/plan_outcome.dart`, `domain/plan_grouping.dart`, `domain/plan_blocks.dart`, `domain/usecases/load_plan_use_case.dart`;
  - `di/plan_di_module.dart`;
  - `presentation/plan_screen.dart`, `presentation/plan_view.dart`, `presentation/bloc/plan_bloc.dart`, `presentation/bloc/plan_state.dart`.
- `modules/plan/test/`:
  - `domain/plan_step_details_test.dart`, `data/plan_links_impl_test.dart`, `presentation/plan_step_details_view_test.dart` — новые;
  - `goldens/plan_step_details.png`, `goldens/plan_no_action.png` — новые;
  - правки: `domain/plan_grouping_test.dart` (переход на `deadlineBadge`), `domain/load_plan_use_case_test.dart`, `presentation/plan_bloc_test.dart`, `presentation/plan_golden_test.dart`;
  - фикстуры и обвязка: `support/plan_fixture.dart` (`withStepDetails`, `noAction`, чек-лист в `blockBank`), `support/plan_harness.dart` (`FakePlanLinks`, `PlanHarness.noAction`).
- `packages/common_base/lib/localization/app_ru.arb` и сгенерированные файлы.
- `docs/design-documentation.md`, `docs/design.md`, `docs/decisions.md` (D74), `docs/followups.md` (§27), `CLAUDE.md`.

## Проверка
- **analyze:** `fvm dart run melos run analyze` — exit 0: analyzer, dcl, bloc_lint, l10n, `check_ui_kit` (861 файл).
- **test:** `fvm dart run melos run test` — зелёные:

  | Пакет | Тестов |
  |---|---|
  | plan | 235 |
  | intake | 744 |
  | turn | 234 |
  | case_data | 230 |
  | cases | 228 |
  | alimony_core | 125 |
  | navigation | 122 |
  | situation | 122 |
  | documents | 119 |
  | common_base | 97 |
  | network | 83 |
  | debug_service | 76 |
  | submissions | 66 |
  | profile | 60 |
  | reference | 58 |
  | history | 54 |
  | tokens | 51 |
  | core_contracts | 30 |
  | app_update | 15 |

  Корень (`fvm flutter test`) — 49 зелёных.
- **Падают только старые golden-снимки:**
  - `auth`: +283 −27 — снимки S1.1–S1.5;
  - `ui_kit`: +412 −19 — снимки badges, blocks, buttons, feedback, lists, navigation, submission_card, theme и fonts_smoke.

  Это давний дрейф рендеринга (память проекта: не трогать, worktree не поднимать). Сверку с базовым коммитом не запускал. Затронутые и новые снимки (`special_blocks`, `plan_step_cards`, `step_details`, все снимки `plan`) проходят.
- **Golden-снимки обновлены осознанно**, только три новых: `ui_kit/.../step_details.png`, `plan/.../plan_step_details.png`, `plan/.../plan_no_action.png`. Старые не перезаписывались.
- **На устройстве: не прогонялось.** Ни Mockoon, ни шаги Э2 и Э3, ни `no_action` на устройстве не открывались. Для тестировщика это **блокер**. Что проверить против Mockoon (`FLAVOR=dev`):
  - Э2 «5.35.1 КоАП»: шаг 5 — «ПОДАТЬ ДО» от отказа; шаг 7 «Перейти к блоку»;
  - «157 УК»: «или» без документов;
  - «Арест и реализация»: два сайта;
  - «Расчёт задолженности»: «или» с документами, юрист, чек-лист `relocation_docs`, два сайта;
  - «Адм. иск»: юрист, госпошлина, чек-лист `admin_claim_docs`, «ПОДАТЬ ДО»;
  - `message` со словом `no_action` — «Действий не требуется»;
  - старый план без новых полей — без изменений.
- **Харнесс:** не нужен. Промпт, валидатор и контракт хода не тронуты: поля D74 уже были в контракте с AG-0036.

## Ревьюверу смотреть особо
- **Базовые планы:** шаг не `wait` с датой теперь показывает «ПОДАТЬ ДО» вместо строки «до {дата}» (`PlanGrouping.badgeOf`). Это поведение по D74, но меняется и для старых планов.
- **Жёлтый тинт у `StepNote.lawyer`** — исключение из правила кита (`design.md` §7, правило 1, и чек-лист экрана). Нужен ли отдельный токен — решать дизайну.
- **`_NoActionContent`:** центрирование через `LayoutBuilder` + `ConstrainedBox(minHeight)` внутри прокрутки. На 360 × 640 при шрифте 1.3 переполнения нет (тест есть).
- **`StepNote._Link`:** тач-зона 48 даёт заметный отступ под «Как найти юриста». В макете это гасится отрицательным `margin` — у нас отступ остался.
- **`PlanLinksImpl.urlOf`:** адреса — это контент, их стоит сверить с клиентом. «Калькулятор индексации» и «Калькулятор неустойки» — сторонние сайты (timbrica.com, dogovor-urist.ru), их назвал клиент.
- **`checklistOf`** ищет id по всему банку, а не только в блоке шага: чек-лист чужого блока тоже покажется. По D74 id чек-листа — из банка, без привязки к блоку.

## Известные ограничения / TODO
- П6: заголовок «Подождите до {дата}» и «Осталось N из M» — `followups.md` §27, ⏳ Q72 (1).
- Инструкция нумерованными строками (П7) — тело шага одним абзацем модели; §27.
- Сайты ТУ Росимущества по регионам — ⏳ Q72 (12), §27.
- Метрика «срок ответа» на S8-wait не различает «ОТВЕТ ДО» и «ПОДАТЬ ДО» — §27.
- Подписи сайтов, «Нужна помощь юриста», «Что приложить» — наш текст, на просмотр клиенту (⏳ Q72 (2)).
- Шаблонов документов блоков нет — строки «шаблон готовится» (D61), как и планировалось.

## Исправления по ревью/тестам (итерация 1)

Коммиты: `389baa3`, `4287d74`, `25bfe9b`, `f6e6581`, `e4a263a`.

- **[Важное] «ПОДАТЬ ДО» у поданного шага** (`plan_grouping.dart`, `plan_screen_data.dart`) — исправлено.
  - Новое поле `PlanStepItem.isSubmitted`: у шага есть документы, и все они `submitted`.
  - Такой шаг получает `PlanDeadlineBadge.none` и не входит в `nearestDeadline`.
  - Открытые вопросы ревьювера решены с пользователем: вместо бейджа — прежняя тихая строка «до {дата}»; из «ближайшего срока» шаг убран (своё взыскатель уже сделал).
  - Подана часть документов — бейдж остаётся. Шаг без документов (`wait`, `check`, `action`) — признака «подано» нет.
  - Тесты:
    - unit `plan_step_details_test.dart`, группа «Поданный шаг»: всё подано / часть / без документов;
    - widget `plan_step_details_view_test.dart`: «ПОДАНО» есть, `SubmitBadge` нет, есть «до 14 октября».
- **[Незначительное] Отступ «Действий не требуется»** (`plan_view.dart`) — исправлено.
  - Отступ прокрутки вынесен в `_NoActionContent._scrollPadding`.
  - `minHeight = max(0, maxHeight − _scrollPadding.vertical)`.
  - Тест: `maxScrollExtent == 0` на 402 × 874.
  - Снимок `plan_no_action.png` обновлён осознанно: блок сдвинулся на 6 px к центру.
- **[Незначительное] Адреса ФССП в двух местах** — исправлено.
  - Новый `FsspSites` в `alimony_core/lib/domain/fssp_sites.dart`: `wantedRegistry`, `ipDatabase`, `ospSearch`. Им пользуются `IntakeLinksImpl` (константы оттуда убраны) и `PlanLinksImpl`.
  - Unit-тест `fssp_sites_test.dart`.
  - `CLAUDE.md` (состав `alimony_core`) и D74 обновлены.
- **[Незначительное] Точка `StepChecklist` при крупном шрифте** — исправлено иначе, чем предлагал ревьювер.
  - `textScalerOf(...).scale(fontSize)` не помог: у стиля `row` нет `height`, реальная высота строки шрифтовая, и точка была на 3 px выше центра даже при масштабе 1.
  - Решение: точка стоит в `Stack` по центру невидимого ` ` того же стиля (`ExcludeSemantics`, ширина 5) — так высоту строки считает сам текст при любом масштабе.
  - Тест: центр точки совпадает с центром строки (< 1 px) при масштабе 1 и 1.3.
  - Снимки `ui_kit/.../step_details.png` и `plan/.../plan_step_details.png` обновлены осознанно: точки сдвинулись на 1–2 px.
- **[Незначительное] «ПОДАТЬ ДО» у шагов `check` / `action`** — код не менялся. Добавлен вопрос клиенту Q72 (14) в `docs/open-questions.md`, как предлагал ревьювер.
- **Вне scope из ревью** — записано в `docs/followups.md` §27, кода нет:
  - план `no_action` на S2 и S3;
  - скрытые у `no_action` `warnings` и `assumptions` — вопрос аналитику;
  - раскрытие `StepAlternatives` по индексу.

**Проверка:**
- `fvm dart run melos run analyze` — exit 0.
- Тесты:

  | Пакет | Результат |
  |---|---|
  | `modules/plan` | 240/240 |
  | `modules/intake` | 744/744 |
  | `modules/alimony_core` | 126/126 |
  | `modules/ui_kit/test/patterns` | зелёные, кроме `submission_card_golden_test` — давний дрейф рендеринга, вне задачи, отмечен и в ревью |

- Полный `melos run test` повторно не запускал. Остальные пакеты исправления не затрагивают.
- **На устройстве — по-прежнему не прогонялось**, для тестировщика это блокер. После исправления добавился сценарий: отметить подачу на S9 и проверить, что «ПОДАТЬ ДО» у поданного шага ушёл, а срок остался строкой.
