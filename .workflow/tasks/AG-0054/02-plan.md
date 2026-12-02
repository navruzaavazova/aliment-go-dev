# План реализации — AG-0054

План в двух частях. **Часть 1** — контракт, ядро, материалы, моки, домен S7/S8; от дизайна не зависит, идёт сейчас.
**Часть 2** — презентация S7/S8/S4.5b; детализируется после `01b-design.md` (стадия 01b не пройдена).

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

### Часть 2 — после 01b

9. **S8:** кнопка шага `ask` (заголовок — по 01b), плашка «Срок ещё не истёк», подсказки о подаче (новые варианты),
   пилюля «Срок подачи прошёл ({N})» с пояснением, ожидание без таймера, «Должник привлечён» с двумя переходами,
   «{N} с вручения копии» вместо `planDeadlineFromRefusal`.
10. **S7 «по кнопке»:** шапка и подписи по 01b; дата под «Да» — `QuestionDateField`. Проверка «раньше подачи
    заявлений» — решить в 01b; в части 1 проверяется только «не позже сегодня».
11. **S4.5b:** «Дата получения ответа (копии)».
12. ARB (наш текст — ⏳ Q72), компоненты кита — если 01b их вводит (отдельные шаги), widget- и golden-тесты новых
    состояний (светлая тема, D48), `docs/design-documentation.md`.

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
- `modules/intake` (S4.5b), `packages/common_base/lib/localization/app_ru.arb` — часть 2.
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
