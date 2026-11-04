# Заметки разработки — AG-0036

Ветка `feature/AG-0036`, пять коммитов: `contract:` (только `openapi.yaml`), `alimony_core`, материалы, `mockoon`, `docs`.

## Что сделано
- **Шаги 1–6, контракт** (`docs/api/openapi.yaml`, отдельный коммит `contract:`, без `contract_version` — D44, прецедент D73):
  - `QuestionBank.blocks[]` — `QuestionBlock {id, title, hint, order, closed_reasons[{code, text}], checklists[{id, items[]}]}`, `BlockId`;
  - `Question.show_if` — `QuestionShowIf {question_id, values[]}`;
  - `QuestionFollowUp.type` + `date`, `text`, `month_period`, поля `label`, `max_length`; `follow_up` у `multi` — только `text`;
  - формы ответа: `FollowUpAnswer` — `oneOf` из `{status, period}` (`YearPeriod` | `MonthPeriod`), `{status, date}`, `{status, text}`; новые `MultiFollowUpAnswer {values, text}` и `MonthPeriod {from_month, to_month}`;
  - `TurnRequest` — третий вариант `{block_id, answers: 0..6}`; `NeedInfoResult.block_id`, `questions` ≤ 6 (≤ 4 без блока);
  - `PlanContent.algorithm` + `no_action`, `PlanContent.blocks[]` (`PlanBlock {block_id, state: in_plan | closed, reason_code}`);
  - `PlanStep` + `block_id`, `warnings[]` (`PlanWarning`, коды `lawyer_required`, `state_fee`), `checklist_id`, `links[]` (`StepLink`, ≤ 2), `go_to_block`, `alternatives[]` (`StepAlternative`, ≤ 2);
  - `facts`: `hiding_signs` + `not_appearing`, `liability.penalty_claimed` → `FollowUpAnswer` с `MonthPeriod`, новая ветка `facts.blocks.<block_id>.*` с `x-pii` у каждого поля, `BailiffReaction`;
  - `createTurn` и `getQuestionBank` остались `proposed`, пометка AG-0036 в `x-status`.
- **Шаг 7, `modules/alimony_core`:** `BlockState`, `StepLink` (enum с `unknown`), `PlanBlock`, `StepAlternative`, новые поля `PlanStep` (все необязательные), `Plan.blocks`, `PlanAlgorithm.noAction`, `HidingSigns.notAppearing`, `MonthPeriod` + `YearMonth` + конвертеры `YearMonthJson`. Тесты: `plan_test.dart` (старый план без новых полей, шаг блока, `blocks`, `no_action`, `unknown` у `BlockState` и `StepLink`, round trip), `month_period_test.dart` (в том числе «`MonthPeriod` не разбирается как `Period` / `YearPeriod` и наоборот»), `enums_test.dart`.
- **Шаг 8, материалы:**
  - `question_bank/v2.json` — 17 прежних вопросов мока `mock-3` (наши заглушки) + 38 вопросов 12 блоков дословно из docx клиента + `blocks`;
  - `rules/v1/special_blocks.md` — текст клиента дословно (срезы docx), сверху наш формат: правила работы модели с блоками, по каждому блоку таблица «В-номер → `question_id` → поле → условие показа» и коды; ссылки «Блок 4/6/7» помечены `(→ block_id)`;
  - `rules/README.md` (источники, адреса `StepLink` для AG-0038), `question_bank/README.md` (источники, нумерация).
- **Шаг 9, Mockoon:**
  - `GET /question-bank` — файлом `../question_bank/v2.json`;
  - `POST …/turns` по `block_id`: `koap_5_35_1` + `answers: []` → `mock-block-need-info`; `koap_5_35_1` → `mock-block-koap` (Э2); `uk_157` → `mock-block-uk157` (Э2, «или»); `arrest_sale` → `mock-block-arrest` (Э3); `debt_calc` → `mock-block-debt-calc` (чек-лист, сайты, «или», юрист); `admin_claim` → `mock-block-admin-claim` (`state_fee`); `search` → `mock-block-search-closed` (закрыт); остальные 6 блоков → `mock-block-any-{block_id}` (заглушка); вне банка → 422; `message` с `no_action` → `mock-no-action`;
  - `Plan.blocks` в трёх состояниях: `mock-block-koap` — 5.35.1 `in_plan`, Розыск `closed`, остальные не начаты;
  - Docker — контекст из корня репозитория (`render.yaml`, `mockoon/Dockerfile`, новый `.dockerignore`), `buildFilter` + `question_bank/**`.
- **Шаг 10, документы:** D74 в `docs/decisions.md`; `docs/architecture.md` §7.2 (`facts.blocks`, совпавшие поля), §7.3 (что уходит в модель), §7.4 (справочник, `show_if`, раскрытия, нумерация, таблица блоков), §7.5 (ход блока), §7.6 (`Plan.blocks`, поля шага, `no_action`), §7.7 (проверки валидатора), §7.8 ([СПЕЦБЛОКИ], [ФОРМАТ], «ХОД БЛОКА»); Q72 (8)–(12), Q69 (бэкенду); таблица моков в `docs/install.md`; `CLAUDE.md` — строка состояния, запрет 3, диапазоны D74 / Q72.

## Отклонения от плана
| Пункт плана | Что сделано вместо | Почему |
|---|---|---|
| Шаг 7: модели банка и ответов — в `alimony_core` | В ядре — только план, `MonthPeriod`, `HidingSigns`; банк (`reference`) и ход (`case_data`) меняются только в схеме | так устроен код: `Question` / `QuestionBank` живут в `modules/reference`, `TurnInput` / ответы — в `modules/case_data`; их код по плану AG-0037 (шаги 2–3). Согласовано |
| Шаг 6: ветки `facts` — и модели в ядре | Ветка `facts.blocks` только в схеме, в `Facts` ядра её нет | правило `Facts`: в модели только поля анкеты, ответы блоков пишет ход; проверка «отвечено в `facts`» в AG-0037 — по пути в ответе сервера. Согласовано |
| Шаг 2: `show_if {question_id, value}` | `show_if {question_id, values[]}` | Контроль В3 — «если на В2 ответили «Нет» или «Не знаю»» |
| Шаг 2–3: раскрытие `text` у `single` | `follow_up: text` и у `multi` → `MultiFollowUpAnswer {values, text}` | «Другое (свободный текст)» в Расчёте В2 — вариант вопроса с несколькими ответами (макет: поле до 300 под вариантом) |
| `question_id` «по нумерации клиента» (D18) | `q<9 + номер блока>_<номер>` (`q12_*`…`q22_*`), Розыск — `q4_1`, `q4_2` | номера 1–10 заняты группами базового банка; ⏳ Q72 (8). Согласовано |
| Шаг 8: «Mockoon отдаёт файл, Dockerfile его копирует» | Плюс контекст Docker сменён на корень, `.dockerignore` | при контексте `./mockoon` файл из `question_bank/` в образ не попадает. Согласовано |
| Шаг 9: моки Э1, Э2, Э3 | Э1 (ветки «Не возбуждено») не добавлял; добавлены расчёт, адм. иск, закрытый Розыск, заглушка остальных, 422 | Э1 — ветка анкеты, не блок, моки `mock-not-opened-*` уже есть (AG-0034); Э1 по веткам — AG-0039. Согласовано |
| — | `question_bank/README.md`, тест `reference/test/data/dto/question_bank_v2_test.dart`, правка `docs/install.md` | источники банка рядом с файлом; совместимость v2 с текущим клиентом и связность `show_if` / `follow_up` проверяются тестом |
| — | `PlanAlgorithm.noAction \|\| unknown => null` в `modules/plan/lib/presentation/plan_view.dart` | новое значение ломало исчерпывающий `switch`; подпись и состояние S8 — AG-0038 |

## Ключевые решения
- **`Plan.blocks` — в `PlanContent`, а не в полях бэкенда:** состояние и причину закрытия ставит модель по правилам, валидатор проверяет. Правило: `in_plan` ⇔ у блока есть шаги с `block_id`; `closed` — шагов нет, `reason_code` из `closed_reasons` блока. Перенос состояний нетронутых блоков из прошлой версии — бэкенду, ⏳ Q69.
- **Тексты, которые не пишет модель, — id:** причины закрытия и чек-листы — коды из банка (тексты клиента), сайты — `StepLink` (адреса у приложения, AG-0038). Свободного текста прибавилось только в `alternatives[].title/body` и `steps[].warnings[].text`.
- **Совпавшие с анкетой вопросы пишут в прежние поля** (только при совпадении текста и вариантов): `debtor_profile.wanted`, `hiding_signs`, `liability.administrative` (q16_1 — `{status, date}` merge-patch'ем, `works_served` остаётся), `liability.administrative.works_served`, `liability.penalty_claimed`. 5.35.1 В2 «за последний год» — новое поле, не `administrative.status`.
- **`MonthPeriod` в ядре** — по образцу `YearPeriod`; `YearMonth` — свой тип (`ГГГГ-ММ`), нечитаемое `from_month` — `FormatException`, `to_month` — `null`.
- **`ask_when: in_block`** у вопросов блоков — новое значение подсказки модели (описано в §7.4).
- **Заглушка остальных блоков в моке** — роут `turns/mock-block-any-:block_id`, `block_id` берётся из `turn_id` (POST подставляет `{{body 'block_id'}}`); проверено на `mockoon-cli` 9.9.0.
- `title` блоков — короткие названия макета («5.35.1 КоАП», «Контроль адм. наказания»), `hint` — пояснения макета («наш текст»); тексты причин закрытия — клиента без «Блок закрыт».

## Затронутые файлы
- `docs/api/openapi.yaml`
- `modules/alimony_core/lib/`: `alimony_core.dart`, `models/enums/{block_state,step_link}.dart` (новые), `models/enums/{plan_algorithm,hiding_signs}.dart`, `models/plan/{plan_block,step_alternative}.dart` (новые), `models/plan/{plan,plan_step}.dart`, `models/{month_period,year_month}.dart`, `json/year_month_json.dart` (новые), `.g.dart`
- `modules/alimony_core/test/models/{plan_test,month_period_test,enums_test}.dart`
- `modules/plan/lib/presentation/plan_view.dart`
- `modules/reference/test/data/dto/question_bank_v2_test.dart` (новый)
- `question_bank/{v2.json,README.md}`, `rules/{README.md,v1/special_blocks.md}` (новые)
- `mockoon/alimentgo_mock.json`, `mockoon/Dockerfile`, `render.yaml`, `.dockerignore` (новый)
- `docs/decisions.md`, `docs/architecture.md`, `docs/open-questions.md`, `docs/install.md`, `CLAUDE.md`

## Проверка
- `fvm dart run melos run analyze` → 0 issues (dart analyze, dart_code_linter, l10n, ui-кит).
- `fvm dart run melos run test` → зелёные: core_contracts 30, network 83, alimony_core 125, app_update 15, common_base 97, history 52, case_data 214, debug_service 76, documents 119, reference 52, cases 228, profile 60, situation 122, tokens 51, plan 169, submissions 66, navigation 122, turn 177, intake 744. Красные: **auth +283 −27, ui_kit +393 −19** — все 46 падений — golden-снимки с дрейфом 0,01–0,14 % пикселей; `modules/auth` и `modules/ui_kit` задачей не тронуты (`git diff staging -- modules/auth modules/ui_kit` пуст), известный дрейф рендеринга — не чинил.
- Mockoon: локально `mockoon-cli` 9.9.0 на `mockoon/alimentgo_mock.json` — `GET /question-bank` отдаёт v2 (55 вопросов, 12 блоков); все POST по `block_id`, 422 вне банка, `no_action`, обычный `message`; поллинг каждого нового хода до итога (4-й запрос). Планы всех новых моков разобраны `Plan.fromJson` ядра (временный тест, удалён).
- Docker-образ **не собирал** — демон Docker не запущен. Сборка с контекстом из корня и `.dockerignore` проверится первым деплоем на Render — для тестировщика блокер по QA-стенду.
- На устройстве: не запускалось — экранов в задаче нет; текущее приложение с банком v2 проверено только тестом DTO.
- Харнесс: не запускался — живой модели и ключа нет (Q1); правила валидатора и [ФОРМАТ] только описаны, кода `TurnValidator` / `PromptBuilder` нет (вне scope).

## Ревьюверу смотреть особо
- `openapi.yaml`: `oneOf` форм `AnswerValue` — `FollowUpAnswer` (три формы), `MultiFollowUpAnswer`, `fields`, `Period` не должны пересекаться (ключи и `additionalProperties: false`); `Plan.blocks` в `PlanContent`.
- `question_bank/v2.json`: сверка вопросов и вариантов с docx (опечатки клиента — «Расчет верный», «Арифметические ошибки .» — оставлены дословно); выбор `single` / `multi` (Арест В1 — `multi`), `show_if`, поля `facts`.
- Повторное использование полей анкеты (q4_2 → `hiding_signs`, q16_1 → `liability.administrative`, q17_2 → `works_served`) — по смыслу ли совпадают.
- `rules/v1/special_blocks.md` — что текст клиента не изменён: только пометки `(→ block_id)` и наши разделы над ним.
- Мок `mock-block-arrest`: сроки «10 дней» и «5 дней» — `calendar_days` без подачи (относительные): единицы не подтверждены, ⏳ Q72 (5), (6).

## Известные ограничения / TODO
- **S4.6 стирает ответ блока «Розыск» `not_appearing`:** анкета этого варианта не предлагает, повторное сохранение S4.6 шлёт `null` — существующая ⏳ Q56, не чинилось.
- До AG-0037 текущее приложение показывает новые раскрытия (`date`, `month_period`, `text`) карточкой «Не знаю» — `QuestionFollowUpKind.unknown`, как задумано контрактом.
- Подписи «наш текст» (`title`, `hint`, `follow_up.label`, пояснения «Розыска» и «5.35.1») и нумерация id — на подтверждение клиенту (Q72 (2), (8), (11)); противоречия docx — Q72 (9), (10), адрес Росимущества — Q72 (12).
- Бэкенду (Q69): ход блока, счёт раундов, перенос `Plan.blocks` между версиями, ветка `facts.blocks`, merge-patch q16_1.
- Шаблонов документов блоков нет (Q72 (4)) — моки ссылаются на мок-позиции каталога.

## Исправления по ревью/тестам (итерация 1)
Коммиты: `f06d496` (ядро), `69810c0` (`contract:`), `995f9e2` (docs), `0091661` (render).

- **Важное 1 — вопросы блоков в общих полях анкеты с разными вариантами (вариант «б»).** В `docs/architecture.md` §7.4 записано правило «Когда вопрос блока отвечен»:
  1. вопрос блока отвечен, только если значение поля входит в `options[].value` этого вопроса: у `FollowUpAnswer` и объекта `liability.administrative` — `status`, у `multi` и `MultiFollowUpAnswer.values` — каждый элемент; `[]` — ответ, только если у вопроса есть `exclusive`. Иначе вопрос задаётся, ответ перезаписывает поле;
  2. `show_if` — по ответу этого хода; если целевой вопрос отброшен как отвеченный — по значению его поля в `facts`; целевой скрыт — зависимый тоже;
  3. валидатор и модель — по тому же определению.

  Отражено в §7.7 (проверка вопросов `need_info` блока), §7.8 ([ФОРМАТ]), D74 («совпадение» — по смыслу, не по вариантам; отвергнуты отдельные поля блока), описании хода блока в `openapi.yaml` (отдельный коммит `contract:`, только описание) и в разделе формата `rules/v1/special_blocks.md` (текст клиента не тронут). Пример `[]`, отвечающего только при `exclusive`, — моё уточнение к правилу ревью: без него пустой массив `multi` без «Ничего из этого» считался бы ответом.
- **Важное 2 — `partial` в q17_2.** Q72 (13) клиенту: ответ блока перезапишет «частично» из S4.6 — устраивает ли, или нужен свой путь. Вариант и `show_if` не добавлены (запрет 9).
- **Важное 3 — `not_appearing` стирается S4.6.** В Q56 записано: `hiding_signs` общее с q4_2, S4.6 варианта не предлагает, пересохранение шага шлёт `null`; то же для `wanted`, `liability.administrative`, `works_served`. Решение Q56 (анкета читает факты) этого не закрывает без показа `not_appearing` в S4.6.
- **Незначительное — нечитаемый `to_month`.** `YearMonthNullableJson` бросает `FormatException` (через общий `YearMonthJson.parse`), как `from_month` и как `YearPeriod`; тест `month_period_test.dart` переписан на исключение.
- **Вне scope ревью, сделано по согласованию:** `render.yaml` → `buildFilter` + `.dockerignore`.

Проверка: `fvm dart run melos run analyze` → 0 issues (линтер, l10n, ui-кит); `fvm dart test` в `modules/alimony_core` → +125 зелёные. Остальные правки — документы, тесты не затрагивают; полный `melos run test` повторно не гонял. Docker-образ по-прежнему не собирался (демон не запущен) — проверка деплоя на Render остаётся за тестировщиком.
