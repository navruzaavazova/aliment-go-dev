# План реализации — AG-0054

План в двух частях. **Часть 1** — контракт, ядро, материалы, моки, домен S7/S8; от дизайна не зависит, идёт сейчас.
**Часть 2** — презентация S7/S8/S4.5b, «Мои подачи» и кит; детализирована 03.12 по `01b-design.md` (шаги 9–18).

## Подход

Ответы клиента 27.11 ложатся на существующие механизмы спецблоков (D74–D86). Нового три:
**вопросы «по кнопке шага»**, **якоря сроков из ответов блока** и **дата «жаловаться можно с»** у шага.

Решения, принятые на обсуждении плана (02.12):

1. **Две части плана** — часть 2 ждёт 01b; часть 1 даёт домен, который часть 2 только рисует.
2. **Смена ответа в опроснике стирает скрытое явно.** В ходе «по кнопке» клиент шлёт `null` за вопросы набора,
   скрытые `show_if`. Альтернатива — стирание на бэкенде по `show_if` — дублирует логику `show_if` в Python.
   Лимит хода блока (6 ответов) у «Ареста» занят ровно: `q12_7`, `q12_8`, `q12_5`, `q12_9`, `q12_3`, `q12_4`.
3. **`q12_3` и на входе в блок, и в опроснике — одним вопросом.** Новое правило `show_if`: целевой вопрос
   `on_demand`, которого нет в ходе и нет в `facts`, — условие не проверяется, вопрос виден. Вопросы, которые бывают
   только в опроснике (`q16_5`, `q16_6`, `q12_8`, `q12_5`, `q12_9`), — сами `on_demand`, на вход не попадают.
   Альтернатива — копии `q12_3`/`q12_4` с новыми id на те же поля — два id на одно поле и дубль текста клиента.
4. **«Получил определение» в Пути Б — тем же механизмом `ask`**, а не правкой старой подачи 5.35.1. Правка старой
   подачи не работает на текущем коде: «Пришёл ответ» берёт подачу не раньше дня плана (D62/D63), а план Пути Б
   создан после ответа — откроется S9 «Отметить» новой подачи; изменение старой подачи не попадёт в `blockAnswers`,
   ход блока не запустится. Вопрос `q15_3` `on_demand` с датой под «Да», срок `from: ruling_received`; история
   первой «отписки» в подачах сохраняется. Решение анализа «правка ответа» этим пересматривается — фиксируется в D89.
5. **Жалобы «Ареста» — отдельный `template_id` на уровень** (3 основания × 3 уровня = 9 карточек). Так работают ПОДАНО,
   ожидание по уровню и «Мои подачи», не мешает правило D54/D86 «последняя подача по шаблону». Что за тремя id
   один .docx клиента — дело рендера бэкенда.
6. **Подсказки о подаче:** текст клиента для раздела блока — в `notes` блока банка с кодом `submit_hint` (157 УК —
   ответ 6, «Арест» — ответ 9), заменяет общую подсказку ОСП в разделе; «Не возбуждено» — вариант строки ARB с
   «6 рабочих дней»; подсказка ОСП — только для линии ФССП (`osp`, `ufssp`, `fssp`, `unknown`/`null`), над
   прокуратурой, Минюстом, Росимуществом её нет; «до 30 дней» — в тексте шага и в `response_term` каталога.
7. **Правила — `rules/v3`**: копия v2 + слой «Ответы 27.11» (architecture §7.8: каждая правка клиента — новая
   версия; так же устроен банк). v2 — история. `PromptBuilder` (AG-0055 часть 3) стартует с v3.

Решения части 2 (03.12, после 01b):

8. **Правила вопросов блока — в `case_data`.** Панели «Вы отметили» на S8 нужны `askSet`, `show_if` и ответы из
   `facts` — та же логика, что в S7; `plan` от `turn` зависеть не может. Переезжают только правила «банк + факты»;
   черновик S7 (`AnswerChoice`) остаётся в `turn` — `visibleQuestions` получает выбор как значения. Альтернатива —
   правила в `reference` — заставила бы справочник знать о деле (`RawFacts`).
9. **Ошибки даты в S7 разведены:** «не дата» и «позже сегодня» — разные тексты; второй — как в анкете.
10. **Ответ без даты на шаге — без хвоста «— …»:** «Да, получил(а) — укажите дату» → «Да, получил(а)».
11. **Новый пакет дизайна — `docs/design/plan-ask/`;** прежние пакеты (`plan/`, `plan-step/`) не правим, слот `mark`
    описываем в `design.md`.

Ещё одно следствие из кода: S3 считает сроки без даты ответа (`case_hub_builder.dart:85`), а `cases` не может
импортировать `plan` (фича от фичи не зависит). Поэтому разбор якорей из сырых фактов переезжает из
`plan/PlanLastReply` в доменный `case_data`.

## Шаги

### Часть 1

**Порядок коммитов:** шаг 1 — отдельный коммит `[AG-0054] contract: v0.2 …` (перед ним rebase на `staging`; если
AG-0055 части 2–3 подняли версию — берём следующий номер, D-номер тоже); дальше — `[AG-0054] <что сделано>` по шагам.

1. **Контракт v0.2** (`contract/`).
   - `question.schema.json`:
     - `ask_when` — описание значения `on_demand`: вопрос задаёт только кнопка шага (`PlanStep.ask`); при входе
       в блок, в «Пройти заново» и в раунде модели `need_info` его нет. Разбирает клиент (как `on_reply`);
     - `show_if` — исключение из решения 3;
     - `QuestionBlock.notes` — описание: кроме кодов `PlanStep.warnings[]`, коды, которые читает только приложение:
       `submit_hint` (подсказка о подаче раздела), `not_expired_yet` (плашка `not_before`), `overdue_motion`
       (пояснение к прошедшему сроку иска); в `warnings[]` модель их не ставит.
   - `plan.schema.json`:
     - `PlanStep.ask: QuestionId[]` — шаг-отметка: кнопка открывает S7 блока шага с этими вопросами и зависимыми
       по `show_if`, отвеченные — заново; ответ — ход блока. Только `on_demand` из банка блока шага (`block_id`) —
       проверяет валидатор. Нет ключа — пусто;
     - `PlanStep.not_before: Deadline | null` — когда по закону можно жаловаться; жалоба доступна сразу, до даты —
       плашка `not_expired_yet` из банка;
     - `Deadline.kind` + `months`;
     - `Deadline.from` + `arrest_imposed` (`blocks.arrest_sale.arrest_imposed.date`), `appraisal_done`
       (`…appraisal_done.date`), `ruling_received` (`blocks.koap_5_35_1.ruling_received.date`) — все при
       `status: yes`, иначе срока нет; `submission_template_id` не используется;
     - `from: refusal` — описание: от `response_at` = дата получения копии взыскателем.
   - `facts.schema.json` (новое — `x-pii: false`):
     - `blocks.uk_157.outcome` — `refused | case_opened | sentenced | no_reply | unknown | null` (`q16_7`);
       `sentenced` удаляется (старое значение игнорируется); `punishment` + `unknown`; описания `q16_5`/`q16_6`;
     - `blocks.arrest_sale`: `arrest_imposed`, `appraisal_done` (`FollowUpAnswer` с `date`), `auction_transferred`
       (`YesNoUnknown`); `appraisal_agreed` — описание `on_demand`;
     - `blocks.koap_5_35_1.ruling_received` (`FollowUpAnswer` с `date`, `q15_3`);
     - `submissions[].response_at` — «дата получения ответа (копии) взыскателем».
   - `turn_request.schema.json` — описание хода блока: ход по кнопке шага спрашивает набор `ask` с зависимыми заново,
     в том числе отвеченные; вопросы набора, скрытые `show_if`, уходят `null` (стирание).
   - `vectors/deadlines.schema.json` — у `DeadlineVector.input` поля `arrest_imposed_at`, `appraisal_done_at`,
     `ruling_received_at` (как `last_reply_at`); формат данных — правится как схема (`contract/README.md`).
   - `VERSION` → `0.2`, `lib/config/contract_config.dart` — `appContractVersion`.
   - Модели `alimony_core` + генерация: `DeadlineKind.months`, `DeadlineFrom.arrestImposed` / `appraisalDone` /
     `rulingReceived`, `PlanStep.ask` (`List<String>`, по умолчанию пусто), `PlanStep.notBefore` (`Deadline?`).
     Ветку `facts.blocks` ядро по-прежнему не разбирает (D74).
   - `docs/decisions.md` — каркас D89 (контракт); дополняется в шаге 8.
   - Проверка: `tool/contract_test` (схемы, `$ref`, `version_test`), моки v0.1 ещё проходят — новые поля необязательные.

2. **Ядро `alimony_core`.**
   - `WorkingDayCalendar.addMonths(DateTime from, int months)` — по ст. 16 ФЗ-229 (⏳ Q103): то же число через N
     месяцев; такого числа нет — последний день месяца; день нерабочий — перенос на следующий рабочий; вне
     календаря — `null`.
   - `DeadlineAnchors` (`lib/domain/deadline_anchors.dart`) — `lastReply`, `arrestImposed`, `appraisalDone`,
     `rulingReceived` (`DateTime?`, value-класс).
   - `DeadlineResolver.resolve(deadline, facts, {DeadlineAnchors anchors = const DeadlineAnchors()})` вместо
     `lastReplyAt`; `_due` + `months`; `dueAfterDelivery` без изменений по смыслу (`months` от вручения тоже считает).
   - Векторы `contract/vectors/deadlines.json` (данные, без версии; ожидания — посчитаны вручную):
     - 3.2 чек-листа — `delivery` 16.11.2026, 13 рабочих → 03.12.2026;
     - 157 УК — 10 `calendar_days` от вручения;
     - КоАП — 10 `calendar_days` `from: refusal` от `response_at`;
     - `months` 1 от `arrest_imposed`: обычный; с 31-го (короткий месяц); конец месяца в выходной — перенос;
     - 20 рабочих от `appraisal_done`; 10 суток от `ruling_received`;
     - якоря нет / `status: no` — `null`; `months` за покрытые годы — `null`.
   - Тесты: `working_day_calendar_test` (`addMonths`), `deadline_resolver_test` (новые `from`, `kind`, якоря),
     тест векторов — читает новые поля `input`; JSON-тест `PlanStep` (`ask`, `not_before`, незнакомые `from`/`kind` →
     `unknown`).

3. **Якоря в `case_data`.**
   - `CaseDeadlineAnchors.of(RawFacts) → DeadlineAnchors` — перенос `modules/plan/lib/domain/plan_last_reply.dart`
     с четырьмя путями (дата только при `status: yes`, кривая дата — `null`, календарная дата без времени).
     `PlanLastReply` удаляется.
   - Вызовы: `plan/.../load_plan_use_case.dart` (сейчас `lastReplyAt: PlanLastReply.dateOf`),
     `cases/.../case_hub_builder.dart:85` (S3 — сейчас без якорей).
   - Тесты: `case_deadline_anchors_test`; `load_plan_use_case_test`, `case_hub_builder_test` — с якорем.

4. **Материалы клиента** (содержание — дословно из `../AG-0051/docs/ответы на вопросы 27.11.2026.docx`; нет текста
   у клиента — наш текст, в список ⏳ Q72).
   - `rules/v3/special_blocks.md` — копия v2 + слой «Ответы 27.11» по блокам, парами с нашими вопросами 24.11;
     старшинство 27.11 → 24.11 → 19.11 → 18.11 → 16.11 → К/З; ответ 27.11 перекрывает плашку 157 УК от 24.11.
     [ФОРМАТ]: `ask`, `on_demand`, `not_before`, `months`, новые `from`, ожидание прокуратуры/Минюста/Росимущества/
     уполномоченного — шаг `wait` без `deadline` («до 30 дней» в тексте), жалобы «Ареста» — id по уровням, коды
     `notes` только для приложения, ст. 117 СК в «Расчёте», банк v5. `rules/README.md` — v3 текущая, v2 — история.
   - `question_bank/v5.json` = v4 +
     - 157 УК: `q16_4` удаляется (id не переиспользуем); новый `q16_7` «Отметьте, что пришло» (`single`,
       `on_demand`, `blocks.uk_157.outcome`, пять вариантов); `q16_5` — `on_demand`, `show_if` `q16_7 = sentenced`,
       вариант «Не знаю» (`unknown`); `q16_6` — `on_demand`, `show_if` `q16_7 = sentenced`;
     - «Арест»: `q12_7` «Арест наложен?» (`on_demand`, `date` под «Да», `arrest_imposed`); `q12_8` «Оценка
       проведена?» (`on_demand`, `show_if` `q12_7 = yes`, `date`, `appraisal_done`); `q12_5` — `on_demand`,
       `show_if` `q12_8 = yes`; `q12_9` «Передано на торги?» (`on_demand`, `show_if` `q12_8 = yes`,
       `auction_transferred`); `q12_3` — остаётся `in_block`, `show_if` `q12_9 = yes`; `q12_4` — как есть;
     - 5.35.1: `q15_3` «Получили определение об отказе по КоАП?» (`on_demand`, `date` под «Да», `ruling_received`;
       наш текст по кнопке клиента «Получил определение — подать жалобу в райсуд»);
     - `notes`: `uk_157` — `submit_hint` (ответ 6 + способ подачи), `uk157_lawyer` (tone `lawyer`, ответ 5),
       «суд эффективнее», `uk157_unknown` («Запросите сведения в суде или у пристава…»); `arrest_sale` —
       `submit_hint` (ответ 9), `not_expired_yet` («Срок ещё не истёк, но подать жалобу можно»); `koap_5_35_1` —
       «Должник привлечён» (ответ 3); `admin_claim` — `overdue_motion` («Без ходатайства о восстановлении срока суд
       вернёт иск или оставит его без движения»), «законом не ограничен, но не затягивайте». Коды — наши
       `snake_case`.
   - `question_bank/README.md` — строка v5; `mockoon/alimentgo_mock.json` (`GET question-bank` → `v5.json`) и
     `mockoon/Dockerfile` (`COPY … v5.json`).
   - Каталог мока (`GET catalog`, версия +1), все новые — `has_template: false`:
     - `complaint_arrest_art{80,85,87}_{osp,ufssp,fssp}` — названия по ответу 8в + уровень (уровень — наш текст);
     - `complaint_uk_art124_prosecutor` (`prosecutor`), `complaint_uk_art125_court` (`court`),
       `complaint_uk_art144_prosecutor` (`prosecutor`) — названия по ответу 5;
     - адресаты: прокуратура — `prosecutor`, Минюст, Росимущество, уполномоченный — `other`; у них
       `response_term` «до 30 дней»; ходатайство УФСИН — существующее `pet_uk157_control_mock`.

5. **Моки ходов и демо-дел** (`mockoon/alimentgo_mock.json`, `docs/install.md`). Мок поведение не задаёт — показывает
   ветки; проходит `contract_test` v0.2.
   - **Сроки:** «Розыск», «Расчёт», «Контроль», `mock-not-opened-expired` — прокуратура и Минюст отдельным шагом:
     жалоба в УФССП → `wait` 13 р.д.; жалоба прокурору → `wait` без `deadline`, «до 30 дней» в тексте. «Расчёт» —
     ст. 117 СК в тексте перерасчёта. Треки подач прокуратуры в `GET cases/{id}` — без `due_at`.
   - **5.35.1:** `blk-koap-ruling` — шаг «или» Путь А / Путь Б, затем шаги Пути Б с условием: ОСП → 13 → УФССП →
     13 → ФССП России → 13 → адм. иск → «Получил определение — подать жалобу в райсуд» (`kind: check`,
     `ask: [q15_3]`). Ход по `q15_3 = yes` → жалоба в райсуд, `calendar_days 10, from: ruling_received`.
     Ветка «выполнено» (`blk-koap-works`): «Должник привлечён» (код `notes`) + шаг `go_to_block: uk_157` + шаг
     с условием «если назначены обязательные работы» и `go_to_block: punishment_control` (⏳ Q100). `need_info`
     по `q17_1` в блоке КоАП и ходы на нём (`-works-need-info`, `-works-unknown`, `-no-works`, `-works-reply`) —
     убираются или переводятся на новую ветку.
   - **157 УК:** `mock-block-uk157` — заявление → `wait` 10 `calendar_days` `from: delivery` → «Отметьте, что пришло»
     (`check`, `ask: [q16_7]`); кнопки «повторно при новых обстоятельствах» нет. Ходы по `q16_7`:
     `refused` — «или» ст. 124 / ст. 125 + плашка «суд эффективнее», условие «суд отказал» → `uk157_lawyer`;
     `no_reply` — жалоба по ст. 144–145 → `wait` без срока → условие «не помогла» → `uk157_lawyer`;
     `case_opened` — шаг «отметьте, когда придёт приговор» с той же кнопкой (⏳ Q103); `sentenced` — по `q16_5`,
     `q16_6`, `q16_2`: `-control` (УФСИН, К-32), `-cycle` (новое заявление), `-restart` (`go_to_block:
     koap_5_35_1`); `unknown` — плашка `uk157_unknown` и кнопка. Демо-дела `blk-uk157-*` — `outcome` вместо
     `sentenced`.
   - **«Арест»:** `mock-block-arrest` — три заявления → `wait` 13 р.д. от вручения → «Проверьте, что сделал пристав»
     (`check`, `ask: [q12_7]`). Ходы: `q12_7 = no` — жалобы ст. 80 по уровням с `not_before` 13 р.д. от
     вручения заявления об аресте; `q12_8 = no` — ст. 85 с `not_before` `months 1, from: arrest_imposed`;
     `q12_5 = no` — оспаривание оценки `working_days 10, from: appraisal_done` + предупреждение правила 4;
     `q12_9 = no` — ст. 87 с `not_before` 20 р.д. `from: appraisal_done`; `q12_9 = yes` — прежние ветки по `q12_3`
     (`-auction`, `-first-failed`, `-repeat`, `-consent`, `-keep-notice`). Правила мока на `q12_5` как `on_reply`
     переводятся на опросник. Новые демо-дела: «нет ареста» (срок не истёк — плашка), «нет оценки», «нет торгов».
   - Демо-дела: `GET cases` / `GET cases/{id}` / `GET …/plan` / лента — счётчики «К подаче», `digest`, «N шагов ·
     M документов» совпадают (урок ревью AG-0050).
   - `docs/install.md` — строки таблицы моков и демо-дел.

6. **`reference`, `turn`, навигация.**
   - `reference`: `Question.onDemand` (`ask_when == 'on_demand'`) — сущность, маппер, документация DTO; тест маппера.
   - `turn/domain/entities/questions_target.dart`: `BlockQuestionsTarget.ask` (`List<String>`, по умолчанию пусто;
     assert — не вместе с `isRestart` и `replyKey`); `draftKey` — `block-ask:$caseId:$blockId:${ask.join(',')}`.
   - `load_question_round_use_case.dart`, `_block`:
     - вход и «Пройти заново» — без `onDemand` (как `onReply`);
     - цель `ask` — вопросы `ask` + все вопросы блока, транзитивно зависящие от них по `show_if` (в том числе
       `in_block`, как `q12_3`, `q12_4`); нет в кэше — банк перезапрашивается; не нашлось ни одного —
       `QuestionsUnavailableFailure`; выбор — из `facts` (`choiceFromFacts`, как у «Пройти заново»), поверх —
       черновик; `answeredInFacts` пусто; `BlockAllAnswered` не бывает.
   - `block_question_rules.dart`, `visibleQuestions` — параметр `onDemandIds` и исключение из решения 3.
   - `submit_answers_use_case.dart` и `questions_bloc.dart` (сейчас «скрытые `show_if` не отвечаются», стр. 373) —
     у цели `ask` скрытые вопросы набора уходят `NullAnswerValue`.
   - Навигация: `BlockQuestionsScreenWrapper` + `ask`, `PlanRouter.openBlock(…, ask:)` и его реализация,
     регенерация роутов.
   - Тесты: `load_question_round_use_case_test` (вход без `on_demand`; `ask` с зависимыми и ответами из `facts`;
     `q12_3` на входе виден), `block_question_rules_test` (исключение; зависимый от неотвеченного `in_block` —
     по-прежнему скрыт), `submit_answers_use_case_test` (`null` за скрытые, у «Ареста» не больше 6), `questions_bloc_test`.

7. **Домен `plan`.**
   - `plan_grouping.dart`:
     - `build(anchors:)` вместо `lastReplyAt`;
     - `PlanStepItem.ask` — `step.ask`, если блок шага в банке; в архиве и в завершённом деле — пусто;
     - `not_before`: дата посчитана и сегодня не позже неё — `PlanStepItem` получает плашку `not_expired_yet` из
       `notes` блока шага (нет кода в банке — плашки нет); на бейджи, «ближайший срок», шапку и раскрытие раздела
       не влияет; в архиве — нет;
     - подсказки о подаче (`PlanSubmitHint` → закрытый набор значений): ОСП — только `osp`, `ufssp`, `fssp`,
       `unknown`/`null`; `prosecutor`, `other`, `fns` — без подсказки; раздел блока с `submit_hint` в банке — его
       текст вместо ОСП (суд — как был); основные шаги при `enforcementStatus == notOpened` — вариант ОСП «6 дней»;
     - иск: у шага с прошедшим сроком (`isOverdue`) — плашка `overdue_motion` из `notes` блока шага;
   - `plan_bloc.dart`, `plan_event.dart`, `plan_command.dart`: событие кнопки шага → `PlanOpenBlockCommand(blockId,
     ask: ids)` → `PlanRouter.openBlock(ask:)`; возврат — как у S7 блока сейчас (тихая перезагрузка).
   - Тесты: `plan_grouping_test`, `plan_sections_test`, `plan_step_details_test` (кнопка, плашка `not_before` до и
     после даты, без даты, подсказки по адресату и по блоку, «Не возбуждено», `overdue_motion`, якоря);
     `plan_bloc_test`; `plan_harness.dart` — `anchors`.
   - Проверить, что «Мои подачи» и `NowPicker` при треке без `due_at` не показывают «N из 13» и просрочку; не так —
     правка в части 2.

8. **Доки.**
   - `docs/decisions.md` — D89: решения 1–7 с причинами, контракт v0.2, правило месяца по ст. 16 (⏳ Q103),
     пересмотр «правки ответа» анализа (решение 4), список «Для бэкенда» (ниже).
   - `docs/open-questions.md`: Q85–Q95 → ✅ с ответами 27.11; новые Q99–Q103 (Q103 — «возбуждено / направлено в
     суд» и правило «1 месяц»); Q72 — новый наш текст (подписи, кнопки, `q15_3`, названия уровней жалоб).
   - `docs/architecture.md`: §6 (новые `from`, `months`, `not_before`), §7.4 (`on_demand`, `ask`, `null` за
     скрытые, исключение `show_if`), §7.6 (`PlanStep.ask`, `not_before`), таблица блоков (стр. ~453).
   - `CLAUDE.md` — строка AG-0054 во вводной части; упоминания `rules/v2` → `v3`, банка `v4` → `v5`.
   - `docs/backend/` не трогаем (владелец — AG-0055 часть 2).

### Часть 2 — экраны по 01b (детализирована 03.12)

Источник — `01b-design.md` и пакет `.workflow/design/project/tasks/AG-0054/` (`SPEC.md` v1 от 02.12, снимки —
`docs/design/*.png`). Домен части 1 уже даёт `PlanStep.ask`, `not_before`, якоря, подсказки и S7 «по кнопке»
(`BlockQuestionsTarget.ask`, `PlanStepAskTapped` → `PlanOpenBlockCommand(ask:)`). Часть 2 — презентация, кит и один
перенос доменной логики. Контракт и бэкенд не меняются; мок — одна подача (шаг 15).

9. **Правила вопросов блока — в `case_data`** (решение 03.12: панель «Вы отметили» на S8 нужна та же логика, что
   в S7, а `plan` от `turn` зависеть не может).
   - `modules/case_data/pubspec.yaml` — зависимость `reference` (path). Цикла нет: `reference` зависит только от
     `common_base`, `core_contracts`, `network`. `CLAUDE.md` уже описывает ребро «`case_data` → `alimony_core`,
     `reference`» — код его догоняет.
   - Переезжают из `turn/lib/domain/services/block_question_rules.dart` в `case_data/lib/domain/block_questions/`:
     `factValues`, `isAnsweredInFacts`, `answeredInFacts`, `visibleQuestions`, `askSet` и сущность `AnsweredFact`
     (`turn/lib/domain/entities/answered_fact.dart`). Экспорт — из `case_data.dart`.
   - `visibleQuestions` принимает выбор хода как `Map<String, Set<String>>` (id → отмеченные значения) вместо
     `Map<String, AnswerChoice>`. В `turn` — адаптер `{id: choice.isUnknown ? const {} : choice.values}` в вызовах
     (`load_question_round_use_case.dart`, `questions_state.dart`) и в тестах.
   - **Остаются в `turn`:** `AnswerChoice` (черновик S7, json в `SecureStorage`) и `choiceFromFacts` с его
     помощниками — S7-специфика: новый `turn/lib/domain/services/block_choice_from_facts.dart` или остаток
     `BlockQuestionRules` в `turn` под другим именем (без дубля имени с `case_data`).
   - Тесты правил переезжают в `case_data/test/domain/block_questions/` (банк v5 — тем же путем
     `../../question_bank/v5.json`); в `turn` остаются тесты `choiceFromFacts` и use case.
   - Поведение не меняется: `turn` 268 тестов зелёные без правки ожиданий. Отдельный коммит.
10. **Кит: `StepMark` и слот `mark` у `StepCard`** (SPEC §1, §8, кадр `#kit`).
    - `modules/ui_kit/lib/cards/step_mark.dart`: `answers` (список пар «вопрос — ответ», строки готовые), `label`,
      `icon`, `onTap` (без него кнопки нет), `caption` (капс «Вы отметили»). Три вида: только кнопка; панель + кнопка;
      панель без кнопки. Кнопка — `AppButton secondary sm46` во всю ширину; панель — `neutralTintFill`, радиус 14,
      контур `outlineVariant`, отступы 10/12/4, строки через волосяную линию: вопрос — `caption muted`, ответ —
      `rowTitle`. Значения — токенами `context.alg`, геометрия — SPEC §8.
    - `StepCard` — слот `mark` (`Widget?`) после `notes` и перед `goTo`, отступ сверху 12; порядок: … `guide` →
      `notes` → `mark` → `goTo` → `action`.
    - Галерея кита: `StepMark` в трёх видах, `StepCard` с `mark`. Golden + widget: три вида `StepMark`, `StepCard`
      с `mark` (с плашкой над кнопкой — кадр 157 УК «Не знаю»).
    - Иконки: `fact_check` («Отметить»), `edit` («Изменить отметку»), `hourglass_top` (плашка `not_before`) — в
      `AlgIcons`, если их там нет.
11. **Домен S8: ответы отметки и плашка с датой** (`modules/plan/lib/domain`).
    - `PlanStepAsk` += `answers: List<PlanAskAnswer>`. `PlanAskAnswer`: `question` (текст вопроса банка), `option`
      (подпись варианта), `dateLabel` (`follow_up.label`), `date` (`DateTime?`).
    - Строки — вопросы `askSet` блока шага, видимые по `visibleQuestions` (выбор хода пустой, `answeredInFacts` —
      по `Case.rawFacts`, `onDemand` — вопросы `on_demand` блока) и отвеченные в фактах; порядок — банка. Дата —
      из `facts` поля под `follow_up` (`{status, date}`).
    - Подпись варианта — без точки на конце. Вариант с `follow_up` типа `date`, когда даты нет, — без хвоста
      « — …» (решение 03.12: «Да, получил(а) — укажите дату» → «Да, получил(а)»). Обработка текста клиента в
      домене — формат, не содержание; русского форматирования дат здесь нет — дата `DateTime`.
    - `rawFacts` в `PlanGrouping.build` — новым параметром (рядом с `anchors`; `LoadPlanUseCase` уже держит
      `caseEntity.rawFacts`). Архивная версия — `ask` `null`, как сейчас; завершённое дело — `ask` с ответами,
      кнопку гасит вид.
    - Плашка `not_before`: `PlanStepNote` += `until` (`DateTime?`) и вид `PlanStepNoteKind.notExpiredYet`;
      `_fixedNote(notExpiredYetCode, …)` отдаёт дату из `_resolvedNotBefore`. Заголовок собирает вид.
    - Unit (`plan_step_ask_test.dart`, `plan_grouping_test.dart`): ответы «Ареста» с датой ареста и «Оценка — Нет»;
      скрытые `q12_5`/`q12_9` не попадают; 157 УК «Не знаю»; `q15_3` «Да» без даты → «Да, получил(а)»; ответов
      нет → `answers` пустой; архив → `null`; плашка с `until`.
12. **Вид S8** (`modules/plan/lib/presentation/plan_view.dart`).
    - Слот `mark`: `StepMark` по `step.ask`. Ответов нет — «Отметить»; есть — капс «Вы отметили», строки
      «{вопрос}» / «{вариант}» или «{dateLabel}: {дд.мм.гггг}», кнопка «Изменить отметку». `onTap` —
      `PlanStepAskTapped`; при `isReadOnly` (D70) — `null`, панель без кнопки, а без ответов слота нет
      (как `goToBlock` и `replyTarget`, `plan_view.dart:1015-1018`).
    - Плашка `not_before`: `StepNote` neutral, `hourglass_top`, заголовок «Срок по закону — до {дата}» (ARB),
      текст клиента.
    - Относительный срок (`_deadlineText`, SPEC §6): `refusal` → «{N} с вручения копии» (правка
      `planDeadlineFromRefusal`); новые `arrestImposed` → «с наложения ареста», `appraisalDone` → «с оценки»,
      `rulingReceived` → «с получения определения»; `months` → `planDeadlineMonths` с плюралом вместо `null`.
    - Пилюля `PlanDeadlineBadge.overdue`: «Срок подачи прошёл ({N} рабочих дней)», N — из `deadline` шага;
      `deadline` не в рабочих днях — прежний «Срок подачи прошёл». Число — в домен (`PlanStepItem`) или из шага,
      как удобнее разработчику; без нового расчёта.
    - Widget + golden: шаг-отметка до и после отметки, завершённое дело; плашка `not_before` до даты; относительные
      сроки (новые якоря, месяцы); пилюля с числом; шаг ожидания без срока — без бейджа (уже так — закрепить).
    - Тест `PlanBloc`: тап по кнопке → `PlanOpenBlockCommand(ask:)` (есть с части 1 — проверить, что вид шлёт то
      же событие).
13. **S7: ошибки даты разведены** (решение 03.12).
    - `turn/lib/domain/services/answer_choice_validator.dart`: `QuestionAnswerError.dateInvalid` — не дата
      (формат, 31.02, год < минимального); новый `dateInFuture` — дата позже сегодня. `parseDate` перестаёт
      смешивать оба случая (или рядом — отдельная проверка).
    - ARB: `questionsAnswerDateInvalid` — «Дата — дд.мм.гггг» (без «не позже сегодня»); новый
      `questionsAnswerDateInFuture` — «Дата не может быть позже сегодняшней» (тот же текст, что
      `intakeErrorDateInFuture`; ключ свой — префикс экрана).
    - `questions_view.dart` — ошибка по виду; ошибки — по «Продолжить» (D66), как сейчас.
    - Unit валидатора (оба случая, сегодня — можно) + golden кадра Б3 («Арест», дата оценки 12.12.2026).
    - Остальное в S7 по кадрам уже есть с части 1 (наборы, выбор из фактов, зависимые карточки, `null` за
      скрытые) — сверить с `#s7` на устройстве, кода не планирую.
14. **«Мои подачи»: трек без срока** (SPEC §4, кадр `#wait30`).
    - `submissions/lib/presentation/submission_card_mapper.dart`: трек без `due_at` — `note` «Срок ответа —
      {response_term}» из каталога (`CatalogItem.responseTerm`, у модуля каталог уже есть); нет `response_term` —
      подписи нет. Полосы и меты и так нет (`_progress` без срока) — закрепить тестом.
    - Порядок — `MySubmissionsBuilder._activeOrder` уже ставит `null` после сроков — тест на случай.
    - `cases`: тест, что подача без `due_at` не поднимает «Сейчас» и не делает дело «просроченным» (`NowPicker`,
      `CaseStateResolver` — по `next_action` / `nearestReply` сервера; на клиенте проверить, а не менять).
    - Golden карточки без срока.
15. **Мок: подача в прокуратуру без срока.** Ни в одном деле мока сейчас нет подачи `complaint_prosecutor_mock`
    (`response_term` «до 30 дней») с треком без `due_at` — кадр `#wait30` на устройстве не воспроизвести.
    Добавить подачу «Почтой» и трек (`due_at: null`, срок без вида) в дело по умолчанию `GET cases/{case_id}`
    («все состояния подач», AG-0023) — разовым скриптом, формат файла сохранить. Пересчитать счётчики этого дела
    (S2, S3 `digest`, S10), прогнать `docs/mock-check/live_check.py`, строка в `docs/install.md`.
16. **S4.5b** (SPEC §7, `modules/intake`).
    - ARB: `intakeSubmissionResponseAtLabel` → «Дата получения ответа (копии)»;
      `intakeSubmissionAppealDueCaption` → «… рабочих дней с вручения копии.»;
      `intakeSubmissionCourtAppealDueCaption` → «… суток с вручения копии.» (плюралы сохранить).
    - Golden формы с датой ответа — обновить осознанно (текст), отметить в заметках.
17. **ARB и «наш текст»** (SPEC §9, `#copy`) — `packages/common_base/lib/localization/app_ru.arb`, генерация
    локализации: «Отметить», «Изменить отметку», «Вы отметили», «{label}: {date}», «Срок по закону — до {date}»,
    «Срок ответа — {term}», подписи якорей, плюрал месяцев, пилюля с N, S4.5b, ошибка даты S7. Каждой строке —
    `@description` с ⏳ Q72. В `docs/open-questions.md` Q72 — список новых строк.
18. **Документы.**
    - Пакет дизайнера — побайтно в `docs/design/plan-ask/` (`SPEC.md`, `screens.html` ← `AG-0054 Экраны.dc.html`,
      `support.js`), строка в таблице `docs/design/README.md`: модули `plan`, `turn`, `submissions`, `intake`,
      `ui_kit`; «дополняет `plan-step/` слотом `mark`». Пакеты `plan/` и `plan-step/` руками не правим — вопреки
      пункту 01b «обновить `docs/design/plan/SPEC.md`» (правило README «Пакеты модулей»).
    - `docs/design-documentation.md` — S8 (шаг-отметка, `not_before`, ожидание без таймера, подписи сроков), S7 по
      кнопке, «Мои подачи» без срока, S4.5b.
    - `docs/design.md` — `StepMark`, слот `mark` и порядок слотов `StepCard`.
    - D89 — абзац «Экраны (часть 2)»: `StepMark`, правила в `case_data`, ответы на шаге, разведённые ошибки даты;
      architecture — модульная схема (ребро `case_data → reference`), если она там нарисована.
    - `CLAUDE.md` — строка AG-0054: «часть 1 (экраны — после 01b)» → состав части 2; `case_data` в структуре —
      правила вопросов блока.
    - `followups.md` — открытое из 01b: ответы в архивной версии (история ответов — бэкенд и контракт).

## Затрагиваемые модули и файлы
- `contract/`: `question.schema.json`, `plan.schema.json`, `facts.schema.json`, `turn_request.schema.json`,
  `vectors/deadlines.schema.json`, `vectors/deadlines.json`, `VERSION`; `lib/config/contract_config.dart`.
- `modules/alimony_core`: `models/enums/deadline_kind.dart`, `deadline_from.dart`, `models/plan/plan_step.dart`,
  `domain/working_day_calendar.dart`, `domain/deadline_resolver.dart`, новый `domain/deadline_anchors.dart`, тесты.
- `modules/case_data`: новый `CaseDeadlineAnchors`, экспорт, тест.
- `modules/reference`: `domain/entities/question.dart`, `data/mapper/question_bank_mapper.dart`, DTO, тест.
- `modules/turn`: `questions_target.dart`, `load_question_round_use_case.dart`, `block_question_rules.dart`,
  `submit_answers_use_case.dart`, `questions_bloc.dart`, тесты.
- `modules/navigation`: `block_questions_screen_wrapper.dart`, реализация `PlanRouter`, генерация.
- `modules/plan`: `plan_grouping.dart`, `entities/plan_screen_data.dart`, `entities/plan_block_section.dart`
  (`PlanSubmitHint`), `plan_last_reply.dart` (удаляется), `load_plan_use_case.dart`, `bloc/*`, `router/plan_router.dart`,
  тесты; `plan_view.dart` — часть 2.
- `modules/cases`: `domain/case_hub_builder.dart`, тест.
- Часть 2:
  - `modules/case_data`: `pubspec.yaml` (+ `reference`), `domain/block_questions/` (правила, `AnsweredFact`),
    экспорт, тесты;
  - `modules/turn`: `block_question_rules.dart` (остаток — выбор из фактов), `answered_fact.dart` (уезжает),
    `load_question_round_use_case.dart`, `questions_state.dart`, `answer_choice_validator.dart`,
    `questions_view.dart`, тесты;
  - `modules/ui_kit`: `cards/step_mark.dart` (новый), `cards/step_card.dart`, галерея, `AlgIcons`, goldens;
  - `modules/plan`: `entities/plan_screen_data.dart` (`PlanAskAnswer`, `PlanStepNote.until`), `plan_grouping.dart`,
    `load_plan_use_case.dart`, `plan_view.dart`, тесты и goldens;
  - `modules/submissions`: `submission_card_mapper.dart`, тесты; `modules/cases` — тест «Сейчас» без срока;
  - `modules/intake` (S4.5b), `packages/common_base/lib/localization/app_ru.arb` и генерация;
  - `mockoon/alimentgo_mock.json` (подача в прокуратуру), `docs/install.md`;
  - `docs/design/plan-ask/` (новый), `docs/design/README.md`, `docs/design-documentation.md`, `docs/design.md`,
    `docs/decisions.md` (D89), `docs/open-questions.md` (Q72), `docs/followups.md`, `CLAUDE.md`.
- `rules/v3/special_blocks.md`, `rules/README.md`, `question_bank/v5.json`, `question_bank/README.md`.
- `mockoon/alimentgo_mock.json`, `mockoon/Dockerfile`, `docs/install.md`.
- `docs/decisions.md`, `docs/open-questions.md`, `docs/architecture.md`, `CLAUDE.md`.

## Для бэкенда (в D89; код — в репозитории бэкенда, D87)
- **`Pseudonymizer`:** новые поля `blocks.uk_157.outcome`, `arrest_sale.arrest_imposed` / `appraisal_done` /
  `auction_transferred`, `koap_5_35_1.ruling_received` — `x-pii: false`; в модель — enum и даты, как `last_reply`
  (§7.3).
- **`TurnValidator`:** `ask` — только `on_demand` из банка блока шага; `not_before` и `deadline` — новые `from`
  и `months`; коды `submit_hint`, `not_expired_yet`, `overdue_motion` в `warnings[]` — отбрасываются; `q16_4` вне
  банка v5; ход блока — `null` за скрытые вопросы набора допустим; `show_if` — то же исключение, что у клиента.
- **`PromptBuilder`:** `rules/v3`, банк v5, каталог мока как образец.
- **Треки и `next_action`:** прокуратура, Минюст, Росимущество, уполномоченный — без `due_at`, «Сейчас» к жалобе не
  подталкивает; 157 УК — 10 суток календарных; райсуд по КоАП — от `response_at` (получение копии) и от
  `ruling_received`; «Арест» — `months`, якоря, `not_before`. Напоминание об опроснике через `next_action` — после
  ответа на Q102.
- **Харнесс:** кейсы по сценариям анализа (5.35.1 — А, Б, «выполнено»; 157 УК — пять исходов; «Арест» — три
  основания, оценка, торги; прокуратура без срока). Векторы сроков — общие, проходят обе стороны.

## Вне scope
- Финал и плашка «Контроля», кросс-правило 4.9 (⏳ Q99); ветка «отказ прокурора» в 157 УК (⏳ Q101); напоминание
  об опроснике (⏳ Q102).
- «Один должник = одно дело», образцы, сборки; «Не возбуждено» / «Окончено» сверх подсказки «6 дней».
- Заморожено клиентом: «Расчёт» (кроме ст. 117 и разведения прокуратуры), «Административный иск» (кроме ответов
  10–11), «Должник не указан», данные демо-дел, разделы 2–3 возражений.
- Шаблоны .docx и PDF — участок клиента; рендер — бэкенд.
- `docs/backend/` — AG-0055 часть 2.
- Часть 2: публикация холста 01b (нет доступа аккаунта); ответы на шаге в архивной версии плана (нужна история
  ответов — бэкенд и контракт, в `followups.md`); проверка даты «раньше подачи заявлений» в опроснике (решение 02.12 —
  только «не позже сегодня»); кадр S2 (менять нечего, если тест шага 14 пройдёт).

## Риски и запасные варианты
- **Параллельная смена версии контракта в AG-0055 (части 2–3).** Кто мержит позже — rebase и следующий номер
  `VERSION` и D; модели и `contract_test` — перепроверить после rebase.
- **Ответы на Q99–Q103 после плана.** Места изолированы: финал «Контроля», ветки 157 УК (`refused`, `case_opened`),
  опросник «Ареста» (плашка, даты), правило месяца — правка мока, банка и векторов, код домена не меняется.
- **Лимит 6 ответов хода блока занят «Арестом» ровно.** Ещё один вопрос в опроснике — правка контракта; тест
  на лимит ловит раньше.
- **Исключение `show_if` расходится у клиента и валидатора** → план с вопросом, который клиент не покажет. Правило —
  в описании схемы и в D89 дословно одно.
- **Подсказка ОСП исчезает у `other` и `fns`** (уведомление супруге, запросы в ФНС): там «13 дней» и так неверно;
  если 01b или клиент захотят текст — отдельная подсказка, домен готов к новым вариантам.
- **Старые кэши банка v4 на устройстве** — `ask` с id вне кэша: S7 перезапрашивает банк (существующее поведение);
  старые черновики S7 с `q16_4` отбрасывает `_validChoices`; дела с `blocks.uk_157.sentenced` — «план устарел» до
  следующего хода блока.
- **Чек-лист клиента расходится с ответами** (4.2–4.4, 4.8, 4.9, 5.4–5.5) — приёмка по этим пунктам провалится до
  ответов; в отчёте тестирования — «сделано / не сделано / почему» со ссылками на Q.
- **Размер мока** — регрессии счётчиков демо-дел; сверка S2 / S3 / S10 в шаге 5, проверка на устройстве.
- **Часть 2 — перенос правил ломает `turn` незаметно.** Перенос — отдельным коммитом до любых экранов, тесты `turn`
  без правки ожиданий; расхождение в поведении — откат коммита, а не подгонка тестов.
- **Часть 2 — новая подача в деле по умолчанию** меняет его счётчики (S2, S3, S10) и порядок «Моих подач» в
  существующих goldens/ручных сценариях AG-0023. Сверка `live_check.py`; если ломает сценарии — отдельное демо-дело
  вместо дела по умолчанию.
- **Часть 2 — goldens.** Меняются осознанно: `StepCard` (слот), S4.5b (подпись), S8 со сроками («с вручения копии»),
  S7 (текст ошибки даты). Каждое обновление — в заметках с причиной; падающие goldens `auth`/`ui_kit` до задачи
  не трогаем.
- **Часть 2 — «наш текст» не согласован (⏳ Q72).** Все строки в ARB, замена — правкой ARB без кода.

## Критерии готовности
- `fvm dart run melos run analyze` чист, `fvm dart run melos run test` зелёный (с `tool/contract_test` и векторами
  в `alimony_core`).
- Контракт v0.2 отдельным коммитом, `VERSION` = `appContractVersion`, D89 записан.
- Unit-тесты: `addMonths`, резолвер (новые `from`, `months`, якоря), `CaseDeadlineAnchors`, маппер `on_demand`,
  правила S7 (вход без `on_demand`, цель `ask`, исключение `show_if`, `null` за скрытые), `PlanGrouping` (кнопка,
  `not_before`, подсказки, `overdue_motion`), `PlanBloc`. Часть 2 — widget- и golden-тесты каждого нового состояния.
- На устройстве против Mockoon (часть 2) — чек-лист клиента: 0.1; 3.1–3.6 (13 р.д., «до 30 дней» без таймера,
  «6 дней» в «Не возбуждено», 3.2 — 03.12, КоАП «с вручения копии», 157 УК 10 суток с плашкой ответа 6);
  4.1–4.2, 4.5–4.8 (Путь А/Б, «Получил определение», «Должник привлечён» с двумя переходами, «Отметьте, что пришло»
  и ветки); 5.1–5.6 (опросник, обрыв по «Нет», жалобы по основаниям с плашкой, оценка, торги). Пункты, зависящие
  от Q99–Q102, — в отчёте с причиной.
- Доки: Q85–Q95 закрыты, Q99–Q103 заведены, `architecture.md`, `install.md`, README банка и правил, `CLAUDE.md`
  обновлены; расхождений кода и документов нет.
- **Часть 2:**
  - правила вопросов блока в `case_data`, `turn` на них без правки ожиданий тестов; `plan` не импортирует `turn`;
  - `StepMark` в ките и галерее, golden трёх видов и `StepCard` с `mark`;
  - S8: шаг-отметка до/после отметки и в завершённом деле, плашка «Срок по закону — до …», новые подписи сроков,
    пилюля с N — widget/golden на каждое состояние; unit на ответы отметки (дата, скрытые, без хвоста, архив);
  - S7: две разные ошибки даты — unit и golden;
  - «Мои подачи»: подача без срока с «Срок ответа — до 30 дней», в конце списка, «Сейчас» её не поднимает;
  - S4.5b: новая подпись и подсказки;
  - на устройстве (`FLAVOR=dev`, Mockoon): кадры 01b `#ask`, `#s7`, `#notbefore`, `#wait30`, `#koap`, `#terms` на
    демо-делах `blk-uk157*`, `blk-arrest*`, `blk-koap*`, `blk-search-wanted`, `blk-admin-claim*` и деле по умолчанию —
    и чек-лист клиента 4.x–5.x, который в части 1 был заблокирован кнопкой.
