# Alimentgo — архитектура системы

Версия: 0.1 · 18 сентября 2026 · Статус: рабочий черновик для команды

Система целиком: принципы, компоненты, цикл хода, модель, рабочие дни, данные и контракт,
правила клиента для модели. Выделено из проектной документации v0.1 без правки содержания
(AG-0001). Это документ про **систему**, включая бэкенд и модель; устройство Flutter-кода
(слои, DI, навигация) — [code_rules/architecture.md](code_rules/architecture.md), не путать.

Статусы: ✅ решено и согласовано · ⏳ открыто, ждём решения (`Qn` — [open-questions.md](open-questions.md)) · 🔒 зона ответственности клиента: мы не меняем содержимое, только формат. «Критерий N» — критерии качества ответа модели, [product-spec.md](product-spec.md) §6.

## 1. Принципы ✅

1. **Приложение не обращается к модели.** Только к нашему бэкенду. Ключ, лимиты и расход — на бэкенде.
2. **Состояние вместо транскрипта.** В модель уходит компактный `facts` + ситуация, а не история диалога. Ответы на уточняющие вопросы мержатся в `facts`.
3. **Модель выбирает id, не пишет документы.** Свободный текст модели — только в пояснениях к шагам. Документы рендерятся детерминированно из шаблонов и `facts`.
4. **Псевдонимизация.** ФИО, адреса, номера, реквизиты в модель не уходят никогда. Модель работает со статусами, датами, суммами, регионом.
5. **Вопросы из банка.** Модель выбирает id вопросов из банка клиента, формулировки — клиента.
6. **Валидация — файрвол.** Всё, что вернула модель, проверяется на схему, ссылочную целостность и лимиты до того, как попадёт в приложение.
7. **Провенанс.** Каждый ход хранит версию правил, версию каталога, модель, токены, латентность.

## 2. Компоненты

```
┌──────────────────────┐        ┌──────────────────────────────────────────┐        ┌────────────────────┐
│  Приложение (Flutter)│  HTTPS │  Бэкенд                                  │  API   │  YandexGPT 5.1 Pro │
│                      │───────▶│  auth · cases · turns · plans            │───────▶│  (Yandex AI Studio)│
│  анкета · ситуация   │◀───────│  render .docx · files                    │◀───────│  structured output │
│  вопросы · план      │        │  orchestration: prompt · pseudonymize ·  │        └────────────────────┘
│  документы · история │        │  validate · limits · provenance          │
└──────────────────────┘        │  rules/vN · catalog/vN · templates/vN    │
                                │  production calendar                     │
                                └──────────────────────────────────────────┘
```

Бэкенд — Python, отдельный репозиторий (D87); поведение сервера по ресурсам — [backend/README.md](../spec/docs/backend/README.md). Пока бэкенда нет, приложение работает против Mockoon (D41).

## 3. Три слоя данных ✅

| Слой | Где живёт | В модель |
|---|---|---|
| Правила клиента + каталог (id, название, применимость, поля) | бэкенд, версионируется (`rules/vN.md`, `catalog/vN.json`) | да, system-промпт |
| Шаблоны .docx | бэкенд | **никогда** |
| Состояние дела `facts` | БД, сущность `Case` | да, псевдонимизированное, ~2k токенов |
| Транскрипт ходов | БД, для отладки и разбора претензий | **никогда** — схлопывается в `facts` |

## 4. Цикл хода ✅

```
S5  пользователь описал ситуацию → POST /cases/{id}/turns {message}
    message = текст поля (40–2000) + отмеченные чипсы нумерованным списком, ≤ 2200 (D49);
    ход с message начинает разбор; текст в facts не пишется — живёт в Turn.input.message
    до итога разбора (ready | stop) или TTL, потом null (D72); clarifications не трогает
    бэкенд: Turn(status=processing, stage=received), 202 → приложение поллит каждые 2 с (S6)
    у дела уже идёт ход → 409 turn_in_progress с turn_id — клиент поллит его

    job:
      1. facts → псевдонимизация → compact_facts; текст разбора и ответы text → маскирование (D93)
      2. промпт: system(rules vN + catalog vN + json schema) + user(compact_facts, message разбора, clarifications, elapsed_days, round)
      3. вызов модели, structured output
      4. валидация (§7.7); при провале — один повтор с фидбеком, затем failed
      5. Turn.result с gist (суть хода без имён, D72), status → need_info | ready | stop;
         gist не прошёл проверку на ПДн → null, модель повторно не зовём
    stage (только при processing): received → analyzing (ждём модель) → validating (валидатор) —
    по нему S6 меняет текст стадии; промежуточного вывода модели нет
    ход дольше дедлайна бэкенда → failed с failure.code: timeout (D72): смерть хода решает бэкенд, клиент поллинг не бросает;
    «дольше обычного» (45 с) — только показ на S6
    S6 «Отменить» → POST …/turns/{turn_id}/cancel → cancelled, результат в дело не пишется;
    ход уже закончился → 409 turn_not_cancellable, клиент ведёт на результат

S7  need_info → вопросы из банка по id → пользователь отвечает → POST /turns {answers}
    бэкенд: ответы мержатся в facts по field → job снова (лимит 3 раунда)
S8  ready → план рендерится из Turn.result
S9  документ → POST /documents/{template_id} → рендер из facts + шаблон, без модели
S10 журнал дела → GET /cases/{id}/events: разборы (TurnDigest с gist и уточнениями), версии
    плана, подачи, ответы; прежняя версия → GET /cases/{id}/plans/{version} — S8 в архиве (D72)
```

Асинхронный ход — намеренно: 5–20 секунд синхронного запроса с мобильной сети = таймауты.

## 5. Модель: YandexGPT 5.1 Pro ✅

- Доступ: Yandex Cloud AI Studio, авторизация парой `folder_id` + API-ключ.
- Structured output по JSON-схеме (`response_format: {json_schema}`) — контракт ложится напрямую.
- API совместим с OpenAI — харнесс и адаптер пишем на стандартном клиенте с `base_url`; смена провайдера — одна строка.
- Стоимость на момент запуска — 0,40 ₽ / 1000 токенов. Оценка хода: system ~12–15k + `facts` ~2k + ответ ~2k ≈ 17k ≈ 7 ₽. Дело с тремя раундами ≈ 20 ₽. Оценка — до спецблоков и устарела в разы: исходники `system` сейчас ~245 тыс. символов, 50–80 тыс. токенов, а окно YandexGPT Pro 5.1 — 32 768 токенов (Q8); как делить промпт — ⏳ Q121 ([backend/orchestration.md](../spec/docs/backend/orchestration.md) §3).
- Кэширование префикса не заявлено → компактность `facts` критична. Окно контекста — проверить при первом прогоне ⏳ Q8.
- Температура низкая (0.1–0.2), фиксируется в конфиге харнесса.

## 6. Сроки и рабочие дни ✅

Правило клиента: 10 + 3 = 13 рабочих дней на ответ по ходатайствам, заявлениям и жалобам по линии ФССП (10 на рассмотрение + 3 на пересылку; замечание 24.11, D86 — прежнее «10 + 3 + 3 = 16» отменено; заявления и запросы — допущение до ответа ⏳ Q85); 10 рабочих дней на административный иск с момента отказа; 10 суток на жалобу в райсуд по гл. 30 КоАП. 157 УК — по УПК (⏳ Q90): до ответа шаг ожидания без срока, 13 — только в общей подсказке о подаче.

Модель дней не считает. Приложение/бэкенд считает `elapsed_working_days` по каждой подаче из `submissions[]` по производственному календарю РФ (`contract/calendar/ru/<год>.json`: ст. 112 ТК РФ и постановление о переносе выходных, обновление раз в год, D88) и передаёт модели готовое число. Отсчёт — с даты регистрации в ОСП (штамп) или вручения (почта): поле `submissions[].delivered_at`.

**Дата срока на S8 (AG-0015, D54).** Шаг ссылается на подачу через `deadline.submission_template_id`; дату считает клиент — `DeadlineResolver` и `WorkingDayCalendar` в `alimony_core`, календарь — копия `contract/calendar/` в ядре на покрытые годы (2026–2027, D88); тот же расчёт делает бэкенд, общие эталонные векторы — `contract/vectors/deadlines.json` (D87). Правило до ответа клиента (⏳ Q41):
- день вручения — день 0; `working_days` — N-й рабочий день после него, `calendar_days` — N суток после него, без переноса с выходного;
- `from: delivery` — от `delivered_at` подачи; `from: refusal` — от `response_at`, если `response: refusal`, иначе даты нет; `response_at` — дата получения ответа (копии) взыскателем, а не дата документа: «10 суток со дня вручения копии» по 5.35.1 КоАП (AG-0054, D89);
- несколько подач с одним `template_id` — берётся самая свежая по `submitted_at`, при равных — последняя в списке `facts.submissions`; у выбранной нет нужной даты (письмо не вручено, ответ не отказ) — срока нет, к более старой подаче не откатываемся (векторы `dl_latest_*`, AG-0055);
- подачи нет, нет нужной даты или путь выходит за покрытые календарём годы — даты нет, на экране срок относительный («13 раб. дней с вручения»).
- дата раньше сегодняшней — на S8 как непосчитанная: без бейджа и не «ближайший срок» (⏳ Q42).
- `from: last_reply`, `arrest_imposed`, `appraisal_done`, `ruling_received` — от даты из ответов спецблока (`facts.blocks.admin_claim.last_reply`, `.arrest_sale.arrest_imposed`, `.arrest_sale.appraisal_done`, `.koap_5_35_1.ruling_received` — `FollowUpAnswer` с датой при `status: yes`, D83, D89; оценка — только при аресте «Да»); ветку `blocks` ядро не разбирает — даты передаёт вызывающий (`DeadlineAnchors`, на клиенте — `CaseDeadlineAnchors` из сырых фактов, S8 и S3). Нет даты — срока нет.
- `kind: months` — «1 месяц» (ст. 85 ФЗ-229): то же число через N месяцев, такого числа нет — последний день месяца, день нерабочий — следующий рабочий (ст. 16 ФЗ-229, ⏳ Q103, D89).
- **Сроки по ответам клиента 27.11** (D89): по линии ФССП — 13 рабочих дней; возбуждение ИП — 6 рабочих; жалоба в райсуд по 5.35.1 КоАП — 10 суток; административный иск — 10 рабочих; 157 УК — ожидание 10 суток от вручения заявления (`calendar_days`); прокуратура, Росимущество, Минюст, уполномоченный — без таймера, «до 30 дней» текстом шага.
- `PlanStep.not_before` — когда по закону можно жаловаться (жалобы «Ареста» по ст. 80, 85, 87): дата по тем же правилам; пока она не прошла — плашка «Срок ещё не истёк, но подать жалобу можно» из банка, жалоба доступна; срок шага и бейдж не меняет (D89, ⏳ Q102).
- `from: writ_received` — срок возбуждения производства: от `enforcement.writ_received_at` (получение листа ОСП) при `enforcement.writ_sent: true`, `submission_template_id` не нужен (AG-0034, D73). Лист не направлен — срока нет, даже если дата в деле осталась: правка готового дела скрытое не стирает (D84); так же считает срок возбуждения в compact (вектор `dl_writ_received_not_sent`, ревью AG-0055). Правило клиента — 6 рабочих дней (вкладка «Не возбуждено» документа 30.10.2026); день получения — день 0, как у подач.

## 7. Данные и контракт v0

Контракт — единственная точка стыковки фронта, бэкенда и модели. Любое изменение
контракта — новая версия `contract_version` и запись в [decisions.md](decisions.md) (D15).
Машиночитаемая форма: HTTP API — [api/openapi.yaml](../spec/docs/api/openapi.yaml) (эндпоинты — §7.9, согласуются
по задачам фич: `draft` → `proposed` → `confirmed`, сейчас все — `proposed`, D36); схемы данных дела и хода — JSON Schema
в `contract/` ([contract/README.md](../spec/contract/README.md), D88), в `openapi.yaml` на их месте — алиасы `$ref`;
`turn_result` в `contract/` — форма ответа модели (§7.5).
Этот раздел, схемы и API меняются вместе.

### 7.1. Сущности

```
User        id, created_at
Case        id, user_id, title (авто), custom_title (своё, x-pii | null),
            status (draft|active|archived), archived_at (| null),
            facts (JSON), facts_schema_version, active_turn_id (ход в processing | null),
            created_at, updated_at
Turn        id, case_id, index, input {message?, answers?},
            status (processing|need_info|ready|stop|failed|cancelled), stage (received|analyzing|validating),
            result (Questions | Plan), rules_version, catalog_version, model, tokens_in, tokens_out,
            latency_ms, created_at
Plan        id, case_id, turn_id, version, algorithm, summary, assumptions[], warnings[], steps[], documents[]
Document    id, case_id, plan_id, template_id, status (missing_fields|ready), missing_fields[], file_url, generated_at
Template    id, title, category, addressee, applicable_when, not_applicable_when, required_fields[],
            file, version                                          ← каталог, версионируется
Rules       version, system_prompt_md                              ← редактирует клиент
QuestionBank version, questions[]                                  ← из Уровня 2 клиента
```

`Plan` не перезаписывается — каждый ход создаёт новую версию. `PATCH facts` после генерации помечает текущий план устаревшим, кроме дозаполнения с S9: все пути правки — поля шаблонов документов текущего плана, пустые на момент выхода этой версии, кроме реквизитов взыскателя (D90 п. 20). Подачи — по своим правилам (D62, D63).

AG-0031 (D70): название на экранах — `custom_title ?? title`; `title` обновляется с версией плана, `custom_title` — только человеком (`updateCase`) и в модель не уходит. `archived` — дело завершено: только чтение, `409 case_archived` на правку фактов, подачи, ход и своё название; `submission_tracks` и `digest` считаются на `archived_at`. Удаление (`deleteCase`) — без восстановления; срок уничтожения данных — ⏳ Q66.

### 7.2. Схема `facts` v1

Основана на Уровне 1 анкеты клиента. Поля, помеченные `# PII`, никогда не уходят в модель — только
в рендер. `null` — «неизвестно» (в том числе не заполнено на пройденном шаге анкеты или не применимо —
D44, D47), и это сигнал модели, что здесь можно спросить; **отсутствие ключа** — «не заполняли»,
такое поле merge-patch не трогает (D44).

Поля с пометкой `AG-0024` — проект D64 до ответов клиента (⏳ Q55): в контракт и код войдут задачей
разработки, имена и варианты могут измениться. Поля S4.4 (`enforcement.region`, `in_fssp_database`,
`debt.period`, `calc_date`, `calc_requested`) уже в контракте и коде (AG-0024). Поля шага S4.6
(`works_served: not_assigned`, `employment: official_and_pension`, `has_property`, `spouse_property`,
`spouse_property_kinds`) — в контракте и коде с AG-0025. Поля вопросов группы 2 на S7
(`pension_kind`, `sick_leave`, `tax_deductions`, `rents_out`, `property_other_region`,
`license_exceptions`) — в контракте с AG-0027 (D66). Поля веток «Не возбуждено» и «Окончено»
(`writ_sent`, `writ_channel`, `writ_received_at`, `closed_reason`, `writ_lost`, `closing_order_on_hand`) —
в контракте с AG-0034 (D73). AG-0048 (D84): `writ_sent` спрашивает шаг 1 и задаёт маршрут «Не возбуждено»
(«Да» — способ и дата, «Нет» — стороны, ИД, ОСП и `debtor_profile.known_info`), долг в этой ветке анкета
не пишет; `works_served` — без `partial` и `not_assigned`.

```jsonc
{
  "schema_version": 1,

  "creditor": {
    "full_name": "…",              // PII
    "address": "…",                // PII
    "phone": "…",                  // PII
    "email": "…",                  // PII
    "passport": "…",               // PII, только req_open_enforcement
    "snils": "…",                  // PII, только req_open_enforcement
    "inn": "…",                    // PII, только req_open_enforcement
    "bank": { "name": "…", "account": "…", "bik": "…" }  // PII, только req_open_enforcement
  },

  "debtor": {
    "full_name": "…",              // PII
    "birth_date": "1988-04-02",    // PII
    "address_registration": "…",   // PII
    "address_actual": null,        // PII
    "employer": { "name": null, "address": null },  // PII → в модель уходит employer_known: bool
    "inn": null, "snils": null,    // PII
    "contacts": null,              // PII
    "known_addresses": [           // PII → в модель уходит count
      { "kind": "mother|partner|rental|other", "address": "…" }
    ]
  },

  "children": [
    { "full_name": "…", "birth_date": "2018-03-02" }   // PII → в модель: count, ages, all_minors
  ],

  "writ": {
    "type": "court_decision|court_order",
    "issued_by": "…",              // PII (шапка)
    "issued_at": "2024-03-12",
    "number": "…"                  // PII
  },

  "alimony": {
    "kind": "share|fixed|mixed",
    "share": "1/4|null",            // строка, не enum: суд назначает любую долю (AG-0009)
    "fixed_amount": null,
    "fixed_since": null,            // с какой даты взыскивается твёрдая сумма (AG-0009)
    "mixed_variant": "a|b|null"     // a: доли, но не ниже ПМ; b: доли + ТДС; ⏳ Q29
  },

  "enforcement": {
    "status": "not_opened|active|closed|unknown",
    "number": null,                // PII
    "opened_at": null,
    "closed_at": null,
    "region": "77",                // код региона — уходит в модель; S4.4, список субъектов, обязателен (✅ Q44, D67); на шаги не влияет (ответ 3.1)
    "osp": { "name": null, "address": null },          // PII
    "ufssp": { "name": null, "address": null },        // PII; ГУФССП региона — жалоба 2-го уровня и служебная проверка (AG-0026, D65); оба вводит взыскатель на S9 (D67)
    "bailiff_name": null,          // PII
    "osp_head_name": null,         // PII
    "ufssp_head_name": null,       // PII
    "in_fssp_database": "yes|no|unknown",  // S4.4 «Проверяли на сайте ФССП?», при not_opened — null
    // AG-0034 (D73): «Подача листа» — только при not_opened
    "writ_sent": true,                     // «Вы уже направляли исполнительный лист в ОСП?» — шаг 1, маршрут анкеты (AG-0048, D84)
    "writ_channel": "in_person|post",      // канцелярия под штамп | почта заказным; только при writ_sent
    "writ_received_at": "2026-10-20",      // получение листа ОСП, не позже сегодня; только при writ_sent
    // AG-0034 (D73): вопросы окончания — только при closed
    "closed_reason": "actual_execution|sent_to_employer|impossible|unknown",
    "writ_lost": "bailiffs|creditor|no",
    "closing_order_on_hand": "yes|no|unknown"
  },

  "debt": {
    "amount": 320000,
    "approximate": false,
    "period": null,                 // S4.4, { "from", "to" | null — по сегодня } ⏳ Q55 (13)
    "has_calc_order": "yes|no|unknown",
    "calc_date": null,              // S4.4 при has_calc_order = yes
    "calc_requested": "yes|no|null" // S4.4 при has_calc_order ≠ yes (группа 1, №6)
  },

  "liability": {
    "administrative": { "status": "yes|no|unknown", "date": null, "works_served": "yes|no|unknown" },  // S4.6 и q17_2; partial и not_assigned убраны (К-36 б, AG-0048)
    "criminal": { "status": "yes|no|unknown", "date": null, "punishment": null },
    "penalty_claimed": { "status": "yes|no|unknown", "period": { "from_month": "2023-03", "to_month": null } }  // q14_2, MonthPeriod (AG-0036, D74)
  },

  "property": [
    {
      "kind": "car|apartment|house|land|llc_share|other",
      "description": "легковой автомобиль, 2019",   // модель получает без марки и госномера
      "details": "Toyota Camry А123БВ77",           // PII
      "address": null,                              // PII
      "owner": "debtor|spouse|unknown",
      "arrested": "yes|no|unknown", "arrest_date": null,
      "valuation": null
    }
  ],

  "debtor_profile": {
    "known_info": null,            // PII; «Что известно о работе и имуществе», ≤ 500, только not_opened + writ_sent: false (К-34, AG-0048); в модель не уходит (Q22)
    "employment": "official|unofficial|pension|official_and_pension|disabled|unemployed|hidden_income|unknown",  // S4.6; official_and_pension — «работает и пенсионер» (правило 12, AG-0025); disabled анкета не предлагает
    "has_property": "movable|real|both|no|unknown",          // S4.6, группа 1 №12 (AG-0025)
    "spouse_property": "yes|no|unknown",                     // S4.6 при new_marriage = yes (AG-0025)
    "spouse_property_kinds": ["car|apartment|house|land|dacha"],  // S4.6 при spouse_property = yes, необязательно; null — не отмечено (AG-0025)
    "pension_kind": "old_age|disability|military|null",      // S7 q5_8 (ответ 5); «не знаю» — null ⏳ Q59 К5
    "sick_leave": { "status": "yes|no|unknown", "period": { "from_year": 2022, "to_year": 2024 } },  // S7 q5_9; period только при yes и необязателен; to_year null — по сегодня, = from_year — один год (✅ Q59 К3, D67)
    "tax_deductions": { "status": "yes|no|unknown", "period": null },  // S7 q5_10, как sick_leave
    "rents_out": "yes|no|unknown",                           // S7 q5_11; реквизиты договора — поля S9 (ответ 8)
    "property_other_region": "yes|no|unknown",               // S7 q5_12; адрес — поле S9, PII
    "license_exceptions": ["poor_transport_access|driving_main_income|disabled_debtor|disabled_dependent"],  // S7 q5_13, правило 10 (ответ 6); [] — «ничего из этого», null — «не знаю»; «долг < 10 тыс.» и «не управляет ТС» не спрашиваем (✅ Q59 К2, D67)
    "is_entrepreneur": "ip|llc_director|no|unknown",
    "declared_income": "mrot|below_mrot|minimal|unknown",
    "has_llc_share": "yes|no|unknown",
    "drives_car": "yes|no|unknown",
    "new_marriage": "yes|no|unknown",
    "new_children": "yes|no|unknown",
    "abroad": "no|lives|works|residence_permit|unknown",
    "wanted": "yes|no|unknown",
    "hiding_signs": "bailiff_says_missing|self_hiding|not_appearing|no|unknown"   // not_appearing — вариант блока «Розыск» (AG-0036)
  },

  "payments": {
    "pays": "direct|via_bailiff|no|irregular|unknown",
    "details": null
  },

  "bailiff_work": {
    "last_actions": null,
    "problems": ["inaction|formal_replies|unlawful_orders|no_response|other"],
    "documents_on_hand": ["opening_order|debt_calc|refusals|complaints_and_replies|other"],
    "refusals": [ { "about": "template_id", "kind": "unmotivated|motivated", "date": "…" } ],
    "unfulfilled": ["template_id", "…"]
  },

  "submissions": [
    {
      "template_id": "pet_debt_calc",
      "submitted_at": "2024-06-01",
      "delivered_at": "2024-06-01",
      "channel": "in_person|post",
      "response": "none|refusal|formal_reply|certificate|notice|fulfilled",  // справка и уведомление — как отписка (D67); reply удалён
      "response_at": null,
      "refusal_kind": "unmotivated|motivated|null",
      "tracking_number": null,         // AG-0026, PII: почтовый идентификатор, 14 цифр; при channel = post обязателен (D67)
      "response_doc_kind": "ruling|other|null",  // AG-0026: вид документа ответа при formal_reply / refusal, в модель (ответ 10, D67)
      "response_number": null,         // AG-0026, PII: номер документа ответа при formal_reply / refusal / notice / fulfilled, ≤ 50; у справки нет (D67)
      "response_essence": "refuse_debt_calc|refuse_account_arrest|refuse_special_right_limit|refuse_accounting_check|refuse_address_visit|refuse_search|refuse_admin_liability|other|null",  // AG-0026: суть ответа из списка клиента при formal_reply / refusal, в модель (ответ 10)
      "response_essence_text": null    // AG-0026, PII: суть своими словами при response_essence = other и у certificate / notice, ≤ 300 (Q22, D67)
    }
  ],

  "blocks": {                         // ответы вопросов спецблоков (AG-0036, D74); пишет ход, анкета не трогает
    "koap_5_35_1": { "unpaid_3_months": "yes|no|unknown", "liable_last_year": "yes|no|unknown",   // без даты с банка v3 (AG-0043, D75)
                     "ruling_received": { "status": "yes", "date": "2026-12-01" } },               // q15_3 «Получил определение» (AG-0054, D89)
    "uk_157": { "within_year": "yes|no", "unpaid_after": "yes|no", "outcome": "refused|case_opened|sentenced|no_reply|unknown",   // q16_7 вместо sentenced (D89)
                "punishment": "forced_labor|correctional_labor|other|unknown", "unpaid_after_sentence": "yes|no" },
    "arrest_sale": { "arrest_imposed": { "status": "yes", "date": "2026-10-15" }, "appraisal_done": { "status": "no", "date": null },   // опросник q12_7, q12_8 (D89)
                     "auction_transferred": "yes|no|unknown", "…": "q12_1…q12_6" },
    "admin_claim": { "violation": "bailiff_inaction", "appeal_levels": "osp_only", "last_reply": { "status": "yes", "date": "2026-11-02" } },
    "debt_calc": { "agreement": "wrong|correct|unknown", "errors": { "values": ["fixed_not_indexed", "other"], "text": null }, "moved_region": "yes|no" },
    "…": "ветка на каждый блок — contract/facts.schema.json, Facts.blocks"
  },

  "situation": {
    // text убран (D72): исходный текст не храним — он в Turn.input.message до итога разбора или TTL
    "clarifications": [ { "question_id": "q5_1", "answer": "unemployed" } ]
  }
}
```

`submissions[].refusal_kind` — вид отказа у документов по 5.35.1 КоАП и 157 УК (`CatalogItem.category`), только при `response = refusal`, иначе `null`. `bailiff_work.refusals[]` пишет вопрос q8_1 через ход, анкета его не трогает (D59).

AG-0026 (D65, ⏳ Q55): реквизиты ответа (`tracking_number`, `response_*`) — для строки жалобы «Постановление № … от … — отказ в …»; в модель уходят только `response`, `response_doc_kind` и `response_essence` — enum без ПДн; номер, идентификатор и текст «иное» `Pseudonymizer.compact()` исключает. Скрытое формой уходит `null` (D64): без ответа — вид, номер, суть, текст; «выполнено» — вид, суть, текст; справка — номер, вид, суть списком; уведомление — вид, суть списком; суть ≠ «иное» у отписки и отказа — текст; лично — идентификатор (D67). Новые обстоятельства о должнике и сведения об имуществе для жалобы в `facts` не пишутся — поля S9 `transient` с `notice: document_only`, только в `transient_facts` рендера (D61). `enforcement.ufssp` — название и адрес ГУФССП региона, оба вводит взыскатель (бэкенд по `region` не подставляет, D67); руководитель — `ufssp_head_name`; все три — поля S9 жалобы 2-го уровня и заявления о служебной проверке с `notice: ufssp_instruction`, в анкете не спрашиваются (ответ 18). Шаг анкеты S4.6 «О должнике» (AG-0025) заполняет `debtor_profile.wanted`, `hiding_signs`, `employment`, `has_property`, `new_marriage`, `spouse_property`, `spouse_property_kinds`, `drives_car`, `liability.administrative` (`status`, `date`, `works_served`), `liability.criminal.status`, `bailiff_work.documents_on_hand`; остальные ключи этих веток пишет ход, патч анкеты их не трогает. У ответов шага три состояния: значение, `unknown` — «не знаю» (модель не спрашивает), `null` — ответа нет или вопрос скрыт ветвлением (модель уточнит). `documents_on_hand`: `null` — ответа нет, `[]` — «Ничего нет». `criminal.status` при `administrative.status` ≠ `yes` — `null`, `no` не подставляется. Снимок анкеты шлёт `null` по каждому пустому полю пройденного шага — ответ, данный на S7, следующая правка анкеты сотрёт (Q56: для бэкенда закрыт D90, остаток — задача приложения, followups §36).

**AG-0036 (D74) — ответы спецблоков.** Вопросы блоков пишут в `facts.blocks.<block_id>.*` (ветка
на блок, схема — `contract/facts.schema.json`, `Facts.blocks`). Ветку пишет ход по `field` вопроса; анкета её не трогает,
модель ядра `Facts` её не разбирает (правило `Facts` — только поля анкеты). Вопрос блока, совпавший с уже
существующим по тексту и вариантам, пишет в прежнее поле: Розыск — `debtor_profile.wanted` и `hiding_signs`
(новый вариант `not_appearing`), 157 УК В1 — `liability.administrative.status` (с банка v3 без даты, строкой
в `status`: строка в объект `liability.administrative` стёрла бы `works_served`; до v3 — `{status, date}` в объект,
AG-0043, D75), Контроль В2 — `liability.administrative.works_served`, Неустойка В2 —
`liability.penalty_claimed` (форма сменилась на `FollowUpAnswer` с `MonthPeriod`: прежний набросок никто
не писал). Похожие, но не такие же — новые поля: 5.35.1 В2 «за **последний год**» — не
`liability.administrative.status`. Значения enum — наши, подписи — клиента 🔒. ПДн в ветке — только
текст «Другое» в `debt_calc.errors` (`x-pii: true`, в модель не уходит — D93).

### 7.3. Псевдонимизация ✅

Что уходит в модель и что нет — правило, а не список исключений:

| Уходит | Не уходит |
|---|---|
| все enum и статусы | ФИО любых лиц |
| даты (кроме дат рождения → возраст), суммы, периоды | адреса, контакты |
| код региона | паспорт, СНИЛС, ИНН, банковские реквизиты |
| количество детей, возраст, все ли несовершеннолетние | номер ИП, номер дела, название суда |
| `employer_known: bool`, `known_addresses_count: int` | название ОСП, ФИО пристава и начальников |
| — | `debtor_profile.known_info` — свободный текст о работе и имуществе (AG-0048, Q22) |
| `sick_leave`, `tax_deductions` целиком (статус и годы) | название и адрес работодателя (`debtor.employer`) |
| `clarifications[]`, ответ `fields` — без значения | значение ответа `fields` (AG-0027) |
| вид имущества и год | марка, госномер, адрес имущества |
| `submissions[]` с `template_id`, `elapsed_working_days`, `response`, `refusal_kind` | — |
| `facts.blocks.*` — enum и даты; `debt_calc.errors.values` (AG-0036) | текст «Другое» (`debt_calc.errors.text`, ответ `MultiFollowUpAnswer.text`) — и в `clarifications` |
| поля веток `enforcement` (`writ_sent`, `writ_channel`, `writ_received_at`, `closed_reason`, `writ_lost`, `closing_order_on_hand`) и вычисляемые `writ_initiation_due_at`, `writ_initiation_expired` (AG-0034) | — |

**Срок возбуждения в compact (AG-0034, D73).** При `writ_sent: true` и дате `writ_received_at` бэкенд добавляет в `enforcement` компактных фактов `writ_initiation_due_at` — 6-й рабочий день после получения листа — и `writ_initiation_expired` — сегодня позже этой даты. Дни считает код (D13), эталон — `WritInitiationDeadline` в `alimony_core`; модель выбирает по признаку «срок истёк» между ожиданием и жалобой. Листа не направляли или даты нет — обоих ключей нет.

Реализация: `Pseudonymizer.compact(facts) → CompactFacts`, обратного преобразования нет — модель никогда не возвращает персональных данных, она возвращает id. Свободный текст пользователя (текст разбора, ответы `text`) уходит маскированным: метки вместо ФИО, адресов и номеров дела и шаблонов (D93). Устройство — [backend/orchestration.md](../spec/docs/backend/orchestration.md) §2.

### 7.4. Банк вопросов (Уровень 2) 🔒

Источник — раздел 5 заполненного брифа клиента. Структура записи:

```jsonc
{
  "id": "q5_1",
  "block": "debtor",
  "text": "Что из себя представляет должник?",
  "type": "single|multi|text|number|date|period|region|fields",
  "options": [ { "value": "official", "label": "Работает официально", "exclusive": false }, … ],
  "fields": [ { "key": "name", "label": "Название", "required": true }, … ],   // только у type: fields (AG-0027)
  "follow_up": { "on_value": "yes", "type": "year_period" },                  // раскрытие под вариантом single, иначе null (AG-0027)
  "field": "debtor_profile.employment",   // куда ложится ответ
  "ask_when": "always|if:enforcement.status==active|…"   // подсказка, решает модель
}
```

Блоки и вопросы (id соответствуют нумерации клиента):

| Блок | id | Поле `facts` |
|---|---|---|
| 1. Ситуация | q1_1 дело действующее / окончено / не возбуждено; q1_2 проверяли сайт ФССП / Госуслуги | `enforcement.status`, `enforcement.in_fssp_database` |
| 2. Дети | q2_1 все несовершеннолетние; q2_2 количество | производные от `children[]` — задаются, только если `children` пуст |
| 3. Задолженность | q3_1 сумма; q3_2 дата возбуждения; q3_3 регион; q3_4 расчёт запрашивали; q3_5 период; q3_6 форма алиментов | `debt.*`, `enforcement.opened_at`, `enforcement.region`, `alimony.kind` |
| 4. Розыск | q4_1 в официальном розыске; q4_2 признаки, что скрывается | `debtor_profile.wanted`, `debtor_profile.hiding_signs` |
| 5. Должник | q5_1 занятость; q5_2 что известно (multi); q5_3 имущество; q5_4 новый брак; q5_5 дети в новом браке; q5_6 управляет авто | `debtor_profile.*`, `property[]` |
| 6. История взыскания | q6_1 неустойка; q6_2 административная; q6_3 отработал; q6_4 уголовная; q6_5 платит ли; q6_6 суммы и периоды | `liability.*`, `payments.*` |
| 7. Работа пристава | q7_1 последние действия; q7_2 трудности (multi); q7_3 документы на руках (multi) | `bailiff_work.*` |
| 8. Обжалование | q8_1 какие отказы получены (multi); q8_2 что не выполнено (multi) | `bailiff_work.refusals[]`, `bailiff_work.unfulfilled[]` |
| 9. ИП / директор | q9_1 ИП или директор; q9_2 какой доход показывает; q9_3 доля в УК | `debtor_profile.is_entrepreneur`, `declared_income`, `has_llc_share` |
| 10. За границей | q10_1 выехал ли | `debtor_profile.abroad` → при «да» модель возвращает `stop` |

**AG-0024, AG-0025 (D64, ⏳ Q55) — уровни клиента (ответы 14, 20).** Группа 1 «задавать всегда»
задаётся в анкете (S4.4 — AG-0024, шаг S4.6 — AG-0025; клиент согласовал перенос ответом 1 от
11.10.2026): вопросы q1_2, q3_3–q3_5, q4_1–q4_2, q5_1, q5_3–q5_4, q5_6, q6_2–q6_4,
q7_3 остаются в банке, но их поля приходят из анкеты заполненными — модель их не задаёт (правило ниже),
а пустые после анкеты уточняет. Новые записи банка — группа 2, id выдаются по нумерации клиента
после ответа, тексты 🔒. AG-0027 (D66): id q5_7…q5_13 (✅ Q59 К1, AG-0028), формулировки без
текста клиента — черновики (⏳ Q59 К6):

| id | Вопрос | `ask_when` | Тип | Поле `facts` |
|---|---|---|---|---|
| q5_7 | работодатель: название, адрес | `debtor_profile.employment` — `official` или `official_and_pension` | `fields`: `name` (обязательно), `address` | `debtor.employer` (PII) |
| q5_8 | вид пенсии | `employment` — `pension` или `official_and_pension` | `single` | `debtor_profile.pension_kind` |
| q5_9 | больничные → период | `employment` — `official` или `official_and_pension` | `single` + `follow_up: {on_value: yes, type: year_period}` | `debtor_profile.sick_leave` |
| q5_10 | налоговые вычеты → период | `employment` — `official` или `official_and_pension`, или `is_entrepreneur == ip` | `single` + `follow_up` | `debtor_profile.tax_deductions` |
| q5_11 | сдаёт ли имущество в аренду | `has_property != no` | `single` | `debtor_profile.rents_out` |
| q5_12 | имущество в другом регионе | `has_property != no` | `single` | `debtor_profile.property_other_region` |
| q5_13 | исключения ограничения прав | `drives_car == yes` | `multi` + `exclusive` «Ничего из этого» | `debtor_profile.license_exceptions` |

Формы ответов новых видов: `fields` — `{name, address}`, пустое поле — `null`, «Не знаю» — `null`
целиком; `follow_up` — `{status, period}`, `period` только при `yes`, «Не знаю» —
`{status: unknown, period: null}` (значимо: по правилу клиента ИИ включает ходатайство о проверке,
ответ 7); `multi` с исключающим вариантом — массив без него, «Ничего из этого» — `[]`, «Не знаю» —
`null`. Неизвестный `type` или `follow_up.type` клиент показывает карточкой без ввода с единственным
«Не знаю» (ответ `null`) — разбор не падает.

`official_and_pension` — «работает официально и получает пенсию» (правило клиента 12, AG-0025):
значение в поле одно, поэтому условие каждой записи перечисляет его явно — и там, где спрашивают
про работу, и там, где про пенсию. Иначе работающему пенсионеру не зададут ни того, ни другого.

Имущество на супругу (группа 1, №14) — поля `debtor_profile.spouse_property` и
`spouse_property_kinds` (виды — список клиента, ответ 4 от 11.10.2026), задаются в S4.6. Вопроса
в банке у них нет: пустое после анкеты модель уточнить не может (как и `has_property` вне q5_3).
Группа 3 закрывается подачами S4.5 и реквизитами ответа в S4.5b, группа 4 — ⏳ Q55 (14).

Правило для модели: не задавать вопрос, чьё поле уже не `null`. Правило для валидатора: отбрасывать такие вопросы, если модель всё же их вернула. Объект `{status, period}` заполнен, когда `status` не `null`; `[]` — заполненное поле (Q57 — ✅ D90). Вопрос, на который в деле уже ответили (`question_id` есть в `situation.clarifications`), не задаётся повторно, даже если поле осталось `null` после «Не знаю» (AG-0027, D66).

**Спецблоки (AG-0036, D74).** Банк держит справочник `blocks[]` — `{id, title, hint, order, closed_reasons[{code, text}],
checklists[{id, items[]}]}`: список «Что ещё можно сделать» на S8, шапка S7 «{title} · вопросы», текст причины закрытия
и пункты чек-листов — тексты клиента 🔒 (`title` и `hint` — наш текст по макету, ⏳ Q72). Версия и кэш — общие с банком
(`question_bank/v5.json`, AG-0054, D89; v3 — AG-0043, D75), отдельного эндпоинта нет. Вопрос блока — `Question.block` = id блока,
`ask_when: in_block` (задаётся в ходе блока или когда модель включает блок), `on_reply` — вопрос по ответу ведомства
(`q12_6` «Что ответило Росимущество?»): при входе в блок и «Пройти заново» S7 его не задаёт, задаёт модель `need_info`
с `block_id`, когда пришёл ответ (D75), или `on_demand` — вопрос «по кнопке шага» (D89): его задаёт только шаг-отметка
`PlanStep.ask` — S7 блока с вопросами `ask` и зависимыми по `show_if`, отвеченные — заново, скрытые уходят `null`
(стирают прежний ответ); при входе, в «Пройти заново» и в `need_info` модели его нет. Отметки: «Отметьте, что пришло»
(157 УК, `q16_7`), «Проверьте, что сделал пристав» («Арест», `q12_7` → `q12_8` → `q12_5`, `q12_9` → `q12_3`), «Получил
определение» (5.35.1, `q15_3`). `show_if` по вопросу `on_demand`, которого нет в ходе и в `facts`, не проверяется,
если не скрыт сам целевой по своей цепочке `show_if` (`q12_3` на входе в «Арест» виден до опросника и скрыт после
«Арест — Нет»); ответы на `on_demand` из `facts` в `show_if` учитываются и при входе, и в «Пройти заново» (ревью
AG-0054). Остальные значения `ask_when` клиент не разбирает. Новое в записи вопроса:

- `show_if: {question_id, values[]}` — «(Показывать, если …)» клиента: вопрос виден, когда ответ на `question_id` —
  один из `values` (у `multi` — среди отмеченных); скрытый вопрос не отвечается. Решает клиент; модели — подсказка.
- `follow_up.type` — плюс `date` («Да (укажите дату)»), `text` («Другое», до `max_length`, по умолчанию 300) и
  `month_period` (месяц и год, `MonthPeriod {from_month, to_month}`, ключи не совпадают с `Period` и `YearPeriod` — урок
  D66); `follow_up.label` — подпись поля. Раскрытие `text` бывает и у `multi` — ответ `MultiFollowUpAnswer {values, text}`.
- Формы ответов: `{status, date}`, `{status, text}`, `{status, period: MonthPeriod}` — `FollowUpAnswer`; `{values, text}` — `multi` с «Другое».

**Нумерация.** Блоки по порядку документа клиента: Возбуждение — 1 (ветки анкеты, не блок), Розыск — 2, Арест и
реализация — 3, … Административный иск — 13; ссылки клиента «Блок 4», «Блок 6», «Блок 7» с этим порядком сходятся.
Номера 1–10 заняты группами базового банка, поэтому id — `q<9 + номер блока>_<номер вопроса>`: Арест — `q12_*`, …
Административный иск — `q22_*` (отход от D18 — D74, ⏳ Q72 (8)). Розыск — та же группа 4 (`q4_1`, `q4_2`), `q11_*` не выдан.

| Блок (`id`) | Вопросы | Закрытие (`closed_reasons`) | Чек-листы |
|---|---|---|---|
| Розыск должника (`search`) | q4_1, q4_2 (при q4_1 = `no`) | `not_hiding` | — |
| Арест и реализация (`arrest_sale`) | q12_1 (`multi`), q12_2, q12_3 (на входе — всегда, с «Не знаю»; в опроснике — при q12_9 = `yes`), q12_4 (`date` — дата уведомления; при q12_3 = `repeat_failed`), опросник `on_demand`: q12_7 (`date` — арест), q12_8 (`date` — оценка; при q12_7 = `yes`), q12_5 и q12_9 (при q12_8 = `yes`); q12_6 (`on_reply`) | — | — |
| Расчёт задолженности (`debt_calc`) | q13_1, q13_2 (`multi` + «Другое»), q13_3 (при q13_2 ∋ `fixed_not_indexed`) | `calc_correct` | `relocation_docs` |
| Неустойка (`penalty`) | q14_1, q14_2 (`month_period`) | — | — |
| 5.35.1 КоАП (`koap_5_35_1`) | q15_1, q15_2 (без даты); q15_3 (`on_demand`, `date` — новое определение) | `no_grounds` | — |
| 157 УК (`uk_157`) | q16_1 (без даты, `liability.administrative.status`), q16_2, q16_3; отметка `on_demand`: q16_7, q16_5 (с «Не знаю») и q16_6 (при q16_7 = `sentenced`); q16_4 убран (v5, D89) | `no_grounds` | — |
| Контроль адм. наказания (`punishment_control`) | q17_1, q17_2 (при q17_1 = `yes`), q17_3 (при q17_2 ∈ `no`, `unknown`) | `works_not_assigned`, `punishment_served`, `punishment_executed` | — |
| Изменение формы на ТДС (`tds_change`) | q18_1…q18_3 | — | `tds_evidence` |
| Выдел доли (`spouse_share`) | q19_1…q19_4, q19_5 (при q19_4 = `yes`) | `not_joint_property` | — |
| Оспаривание сделки (`deal_challenge`) | q20_1…q20_4, q20_5 (при q20_4 = `yes`) | `limitation_expired` | `deal_evidence` |
| Земельный участок (`land_plot`) | q21_1…q21_3, q21_4 (при q21_3 = `yes`) | — | — |
| Административный иск (`admin_claim`) | q22_1, q22_2, q22_3 (`date` — дата получения последнего ответа) | — | `admin_claim_docs` |

**«Не знаю» у вопросов блока** — только вариантом `unknown`, где его дала клиент (q15_2, q16_5, q16_7 — есть; q16_1…q16_3,
q4_1 — нет). Ссылки «Не знаю» на S7 у вопросов блока нет: `value: null` из приложения не уходит, поле `null` значит
«не отвечен» (D75).

**Когда вопрос блока отвечен (ревью AG-0036, D74).** Вопросы блоков делят поля с анкетой (Розыск — `wanted`,
`hiding_signs`; 157 УК — `liability.administrative.status`; Контроль — `works_served`), а наборы вариантов у них разные:
в S4.6 у `wanted` есть «Не знаю», у q4_1 — нет; у `works_served` до AG-0048 был `partial`, у q17_2 — нет. Поэтому для
вопросов блока правило «поле не `null`» не годится — действуют три правила:

1. **Отвечен — только значением из своих вариантов.** Вопрос блока отвечен в `facts`, если значение его поля
   входит в `options[].value` этого вопроса: у `FollowUpAnswer` (и объекта вроде `liability.administrative`)
   смотрим `status`, у `multi` и `MultiFollowUpAnswer.values` — каждый элемент; `[]` — ответ, только если у
   вопроса есть исключающий вариант (`exclusive`). Иначе вопрос задаётся, и ответ блока перезаписывает поле
   (`wanted: unknown` из S4.6 → q4_1 задаётся; `works_served: partial` старых дел → q17_2 задаётся, ⏳ Q72 (13);
   с AG-0048 наборы `works_served` у S4.6 и q17_2 совпадают — `yes | no | unknown`).
2. **`show_if` — по ответу этого хода, иначе по `facts`.** Целевой вопрос задан в этом ходе — условие по его
   ответу; отброшен как отвеченный по правилу 1 — по значению его поля в `facts`. Целевой вопрос сам скрыт —
   зависимый скрыт тоже.
3. **Валидатор и модель — по тому же определению** (§7.7): вопрос блока, неотвеченный по правилу 1, не
   отбрасывается, даже если поле не `null`.

На клиенте правила 1–2 и набор шага-отметки — `BlockQuestionRules` в `case_data`: их читают S7 (`turn`, какие
вопросы задать) и S8 (`plan`, ответы «Вы отметили» на шаге-отметке, D89, AG-0054 часть 2).

Для вопросов базового банка правило прежнее (абзац выше). Анкета обратно этим не защищена: S4.6 не знает
варианта `not_appearing` и при пересохранении шага стирает ответ блока «Розыск» (Q56: для бэкенда закрыт D90,
остаток — задача приложения, followups §36).

Правила блоков для модели — `rules/v3/special_blocks.md` (§7.8; v1 и v2 — история).

### 7.5. `TurnRequest` / `TurnResult`

```jsonc
// POST /cases/{id}/turns
{ "message": "Должник в марте сменил работу…" }
// или
{ "answers": [ { "question_id": "q5_1", "value": "unemployed" }, { "question_id": "q7_2", "value": ["inaction","formal_replies"] } ] }
// или — ход спецблока (AG-0036, D74): 0–6 ответов на неотвеченные вопросы блока
{ "block_id": "koap_5_35_1", "answers": [ { "question_id": "q15_1", "value": "yes" }, { "question_id": "q15_2", "value": { "status": "no", "date": null } } ] }
```

Ход блока — новый разбор без текста ситуации (ответ на `need_info` своего блока продолжает разбор — D90 п. 12):
пользователь выбрал блок на S8, клиент взял вопросы блока из банка
(`show_if` — на клиенте), отбросил отвеченные в `facts` и отправил остальные. «Пройти заново», «Повторить» и ход
«по кнопке шага» шлют и отвеченные вопросы: сервер отвеченность при приёме не проверяет, ответ блока перезаписывает
поле (правило 1 ниже, [backend/domain/turns.md](../spec/docs/backend/domain/turns.md) §4). `answers: []` — всё отвечено:
модель строит шаги блока или возвращает `need_info` с тем же `block_id` (только вопросы блока, ≤ 6); ответ на
такой `need_info` — снова ход с `block_id`. Итог — новая версия плана дела: шаги блока вливаются в общий список.

```jsonc
// TurnResult — ровно один из трёх вариантов
// gist во всех трёх ветках: суть хода без имён, ≤ 80, null — суть не прошла проверку (D72)
{ "status": "need_info",
  "gist": "Нужно понять занятость должника",
  "round": 1,
  "questions": ["q5_1", "q7_2", "q8_1"],          // id из банка, ≤ 4
  "reason": "нужно понять занятость должника и что уже отказано",
  "block_id": null }                                // id блока — S7 «{Блок} · вопросы», ответ ходом с block_id (AG-0036)

{ "status": "ready",
  "gist": "Пристав бездействует, нужны базовые ходатайства",
  "plan": { … см. §7.6 … } }

{ "status": "stop",
  "gist": "Должник уехал работать за границу",
  "reason_code": "abroad|out_of_scope|appeal_cassation",
  "message": "Эта ситуация выходит за рамки моих алгоритмов. Рекомендую обратиться к юристу, специализирующемуся на международном взыскании." }
```

### 7.6. Схема `Plan`

```jsonc
{
  "algorithm": "base|not_opened|closed_with_debt|hidden_income|search|reopen|no_action",   // no_action ⇔ steps: [] (AG-0036)
  "summary": "Производство идёт, пристав бездействует. Запускаем базовый комплекс ходатайств параллельно, через 13 рабочих дней — жалобы по тем, где нет ответа.",
  "assumptions": [
    "Полагаем, что должник не работает официально — обращение взыскания на доход не выдаём."
  ],
  "warnings": [
    { "code": "no_gosuslugi", "text": "Подавайте лично под штамп или почтой с уведомлением и описью. Через Госуслуги — только отписки." },
    { "code": "lawyer_recommended", "text": "Перед подачей любого иска в суд проконсультируйтесь с юристом." }
  ],
  "steps": [
    {
      "n": 1,
      "kind": "action|document|wait|check",
      "title": "Проверьте должника на сайте ФССП в сервисе «Розыск»",
      "body": "…",
      "documents": [],
      "phase": "now|later|if",              // группа на S8 (⏳ Q37); `if` ⇔ condition не null
      "condition": null,
      "deadline": null,
      "howto_id": null                      // зарезервировано: методичка «Как подать» (основной проект)
    },
    {
      "n": 2,
      "kind": "document",
      "title": "Подайте базовые ходатайства — все сразу, параллельно",
      "body": "…",
      "documents": ["req_ip_status_info", "pet_debt_calc", "pet_property_financial_check", "pet_arrest_accounts_property", "pet_travel_ban"],
      "phase": "now",
      "condition": null,
      "deadline": { "kind": "working_days", "value": 13, "from": "delivery", "submission_template_id": null },
      "howto_id": null
    },
    {
      "n": 3,
      "kind": "document",
      "title": "Если по какому-то ходатайству нет ответа или отписка — жалоба начальнику ОСП",
      "body": "…",
      "documents": ["complaint_osp_head"],
      "phase": "if",
      "condition": { "text": "прошло 13 рабочих дней без ответа или получена отписка", "depends_on_step": 2 },
      "deadline": { "kind": "working_days", "value": 13, "from": "delivery", "submission_template_id": null },
      "howto_id": null
    }
  ],
  "documents": [
    { "template_id": "req_ip_status_info", "required": true,  "condition": null },
    { "template_id": "pet_income_withholding", "required": false, "condition": "если должник работает официально" },
    { "template_id": "complaint_osp_head", "required": false, "condition": "если отписка или нет ответа" }
  ]
}
```

**Спецблоки (AG-0036, D74).** План держит `blocks[] {block_id, state: in_plan | closed, reason_code}` — блоки, которых
коснулся план; блока банка нет в списке — «не начат». У шага новые необязательные поля (старые версии плана их не
имеют): `block_id` — метка блока; `warnings[]` — `PlanWarning` с кодами `lawyer_required` (плашка «Нужна помощь
юриста» у искового шага) и `state_fee` (госпошлина); `checklist_id` — чек-лист блока из банка; `links[]` — сайты
`StepLink` (≤ 2, только id, адреса — у приложения, `PlanLinks`); `go_to_block` — «Перейти к блоку …»; `alternatives[]` —
выбор пути «или», ровно два `{title, body, documents}`. Вид срока выводится из вида шага: у `wait` — срок ответа
пристава («ОТВЕТ ДО»), у шага другого вида — срок взыскателя («ПОДАТЬ ДО»); нового поля нет. «Действий не требуется» —
`algorithm: no_action` с пустыми `steps`, суть — в `summary`; это не `stop` и обычная версия плана.
AG-0047 (D83): у блока — `warnings[]` (предупреждение вверху раздела, код из `notes` банка), у шага —
`overdue_documents[]` (документы, которые S8 показывает только при прошедшем сроке шага), срок `from: last_reply`
(от `facts.blocks.admin_claim.last_reply.date`) и ссылка `admin_claim_guide` (PDF клиента, `GET /guides/{id}`).
AG-0054 (D89): у шага — `ask[]` (шаг-отметка «по кнопке»: вопросы `on_demand` блока шага) и `not_before` (`Deadline` —
когда по закону можно жаловаться, плашка до этой даты), у `Deadline` — `kind: months` и `from: arrest_imposed`,
`appraisal_done`, `ruling_received`.

```jsonc
{ "n": 5, "kind": "document", "phase": "if", "title": "Обратитесь в суд", "body": "…", "documents": [],
  "condition": { "text": "Если жалоба не помогла", "depends_on_step": 3 }, "deadline": null,
  "block_id": "debt_calc", "warnings": [ { "code": "lawyer_required", "text": "…" } ],
  "checklist_id": null, "links": [], "go_to_block": null,
  "alternatives": [ { "title": "Административный иск об оспаривании расчёта", "body": "…", "documents": ["…"] },
                    { "title": "Иск об определении задолженности в твёрдой сумме", "body": "…", "documents": ["claim_tds_debt"] } ] }
```

`documents[]` — дедуплицированный список для экрана документов; `steps[].documents` — привязка к шагам. `missing_fields` по каждому документу вычисляет бэкенд после валидации, не модель.

`steps[].phase` — группа шага на S8 («СЕЙЧАС», «ПОТОМ», «ЕСЛИ»), ставит модель по правилам клиента (⏳ Q37). `deadline.submission_template_id` — подача из `facts.submissions[]`, от которой идёт отсчёт; `null` — подачи ещё нет. Дату по ней считает клиент (§6), модель дат не видит (D13). Оба поля — AG-0015, D54.

### 7.7. Валидация ответа модели ✅

Выполняется на каждый вызов, до записи в `Turn`:

1. **Схема.** Валидный JSON по схеме `TurnResult`, ровно один вариант статуса. Structured output не отменяет проверку.
2. **Ссылочная целостность.** Каждый `template_id` ∈ каталог текущей версии. Каждый `question_id` ∈ банк, его поле сейчас `null` (объект `{status, period}` — `status` `null`) **и** его нет в `situation.clarifications` дела — «Не знаю» не спрашивается повторно (AG-0027, D66). `algorithm`, `kind`, `phase`, `code`, `reason_code` — из перечней. `phase: if` ⇔ `condition` не `null`. `deadline.submission_template_id`, если не `null`, ∈ каталог (AG-0015, D54). `documents` = объединение `steps[].documents`, `steps[].alternatives[].documents` и `steps[].overdue_documents` без дублей — иначе провал с фидбеком (D90 п. 21, Q43). Спецблоки (AG-0036, D74): `block_id`
шагов, `need_info` и `blocks[]`, `go_to_block` — из `QuestionBank.blocks`; `checklist_id` — из чек-листов блока шага;
`reason_code` — из `closed_reasons` своего блока, только при `closed`; `links[]` — из перечня `StepLink`; вопросы
`need_info` с `block_id` — только этого блока, кроме одного случая (D76): в ходе `koap_5_35_1` по ответу
«Требование выполнено» на заявление по 5.35.1 — `q17_1` блока «Контроль адм. наказания», если его поле не отвечено;
другие вопросы чужих блоков отбрасываются; «поле уже заполнено» для вопроса блока — по правилу §7.4 «Когда
вопрос блока отвечен»: значение не из вариантов вопроса (`wanted: unknown`, `works_served: partial` старых дел) — вопрос
не отбрасывается. Смена статуса с S8 (AG-0048, D84): `steps[].switch_status` — только `not_opened` и только при
`facts.enforcement.status: closed`, иначе `null`. `state: in_plan` ⇔ у блока есть шаги; `closed` — шагов блока нет;
блок в `blocks[]` не больше одного раза. `no_action` ⇔ `steps: []`. `alternatives` — пусто или ровно два.
Тексты клиента по id (AG-0047, D82): `howto_id` — из `instructions` банка (блок шага, затем весь банк), иначе
`null`; `steps[].warnings[].code` из `notes` банка — плашка с текстом из банка, `text` модели у такого кода
отбрасывается (пустая строка); `links[]` — без повторов.
Административный иск (AG-0047, D83): `blocks[].warnings[].code` — только из `notes` своего блока, `text: ""`,
только при `in_plan`; `pretrial_not_passed` — только у `admin_claim` при `appeal_levels` ∈ `none` | `osp_only`
(правило 1, К-10); `steps[].overdue_documents` ⊆ каталог и только у шага с `deadline`; `deadline.from:
last_reply` — только у шага блока `admin_claim` и только при `last_reply.status: yes`, при `no` — `deadline: null`.
Вопросы «по кнопке» (AG-0054, D89): `steps[].ask` — только вопросы `on_demand` банка блока шага; вопрос `on_demand`
в `need_info` отбрасывается — его задают только по кнопке шага (на этом держится граница разбора, D90 п. 12); коды `notes`, которые
читает только приложение (`submit_hint`, `not_expired_yet`, `overdue_motion`), в `warnings[]` отбрасываются; `q16_4` —
вне банка v5; `show_if` по вопросу `on_demand` вне хода и `facts` не проверяется, если не скрыт сам целевой по своей
цепочке (так же, как у клиента).
3. **Достаточность для рендера.** По каждому документу — обязательные поля шаблона против `facts` → `missing_fields[]`. Это разметка, не отказ.
4. **Лимиты.** Вопросов ≤ 4 за раунд, раундов ≤ 3; `need_info` с `block_id` — вопросов ≤ 6 (вопросов в блоке до пяти), ход блока — ответов ≤ 6 (AG-0036); раундов блока — тоже ≤ 3, продолжение разбора — D90 п. 12; `links` ≤ 2. Третий раунд вернул `need_info` → повторный вызов с требованием `ready` и явными `assumptions`. Вызовов модели в ходе — не больше двух: если первый вызов третьего раунда не прошёл валидацию, повтор с фидбеком несёт и требование `ready` (D90 п. 14).
5. **Гигиена.** Свободный текст — только в `summary`, `steps[].title`, `steps[].body`, `steps[].alternatives[].title` и `.body`, `assumptions[]`, `warnings[].text`, `steps[].warnings[].text` и `gist` (AG-0036 добавил только варианты «или» и предупреждения шага; причины закрытия, чек-листы и адреса сайтов модель не пишет — id); длина `body` ≤ 600 символов, `gist` ≤ 80. Паттерны ФИО/адресов в свободном тексте → флаг «модель выдумала персону». `gist` с ПДн не отбрасывает ход: бэкенд пишет `null`, повторно модель не зовёт (D72); что считается ПДн в `gist` — D90 п. 16.
6. **Правила клиента, проверяемые кодом** (дублируют промпт, ловят его сбои): `pet_income_withholding` при `employment ∈ {unemployed, unofficial}`; `claim_change_to_fixed` при накапливающемся долге ⏳ Q2 (ждём ответ клиента по кейсу 3); документ из `submissions[]` с `response = fulfilled` (критерий 6; `reply` удалён, D67). Нарушение — провал с фидбеком, а не удаление документа из шага (D94 п. 3).

Провал 1–2 и 6, пустой `need_info` после отбрасывания вопросов → один повтор с фидбеком («`template_id` X отсутствует в каталоге, выбери из перечня»), затем `failed` (D94 п. 3). Метки маскирования (D93) в свободном тексте ответа — заменяются словом роли без повтора (D94 п. 1). Реакции по видам проверок — [backend/orchestration.md](../spec/docs/backend/orchestration.md) §5.

### 7.8. Состав промпта

Сборка, версии и бюджет — [backend/orchestration.md](../spec/docs/backend/orchestration.md) §3.

```
system (одинаков для всех дел, версионируется):
  [ПРАВИЛА] — базовые правила клиента без редактуры содержания, rules/vN: раздел 4 ответа на бриф и два docx
             «Правила для ИИ» к блокам жалоб и ходатайств, слоями со старшинством — backend/orchestration.md §3
  [СПЕЦБЛОКИ] — rules/v3/special_blocks.md: правила блоков и веток «Не возбуждено» / «Окончено» (AG-0036, D74; v2 — AG-0043, D75; v3 — AG-0054, D89; прежние версии — история, модели не отдаются)
  [КАТАЛОГ] — catalog/vN.json: id, название, адресат, когда применим, когда НЕ применим, обязательные поля
  [БАНК ВОПРОСОВ] — id, поле, короткое описание (без вариантов ответов — они в приложении);
             блоки — id, название, вопросы, коды closed_reasons, checklists, instructions
             и notes (без текстов, D82)
  [ФОРМАТ] — JSON-схема TurnResult; правила: не задавать вопрос по заполненному полю;
             не выдавать документ, который уже подан и получил ответ; не писать текст документов;
             при abroad=да → stop; при сомнении — assumptions, а не вопрос;
             gist — суть хода одной фразой до 80 символов, без имён, адресов и номеров (D72);
             шаги — в хронологическом порядке по n; ожидание ответа — отдельный шаг kind: wait
             с deadline; ветка «если пришёл ответ» — отдельный шаг с condition и depends_on_step
             (n шага, на документ которого пришёл ответ); срок возбуждения при not_opened —
             from: writ_received (AG-0034, D73);
             спецблоки (AG-0036, D74): шаги блока — с block_id, блок в blocks[] — in_plan или closed
             с reason_code из банка; «перенаправляет в блок» — шаг с go_to_block; «с пометкой
             «обратитесь к юристу»» — steps[].warnings code lawyer_required, госпошлина — state_fee;
             чек-лист — checklist_id, сайты — links из перечня, не адресом; «ИЛИ» — alternatives
             из двух; «Действий не требуется» — algorithm no_action и steps [];
             инструкция клиента — howto_id из instructions банка, фиксированная плашка —
             warnings code из notes банка с text "" (AG-0047, D82); административный иск —
             предупреждение блока blocks[].warnings pretrial_not_passed, срок from: last_reply,
             ходатайство о восстановлении срока — overdue_documents, PDF — links admin_claim_guide (D83);
             вопрос блока отвечен, только если значение поля — из его вариантов (§7.4);
             «направление в раздел «Не возбуждено»» при утере листа приставами — шаг без документа
             с switch_status: not_opened (К-35 в, AG-0048, D84);
             вопросы «по кнопке» (on_demand) не задаются — их задаёт шаг-отметка kind check с ask;
             «жаловаться можно с» — not_before; прокуратура и ведомства — wait без deadline (AG-0054, D89);
             метки маскирования ([ДОЛЖНИК], [ФИО] и другие) — не имена: в тексте называй роль словами,
             [ФИО] — «человек» (D93, D94 п. 1)

user (уникально для дела):
  ДЕЛО: <compact_facts>
  СИТУАЦИЯ: <Turn.input.message разбора, маскированный (D93) — в facts не хранится, D72>
  УТОЧНЕНИЯ: [{q, a}] — ответы text маскированы (D93)
  ПОДАЧИ: [{template_id, elapsed_working_days, response}]
  РАУНД: 2 из 3
  ХОД БЛОКА: <block_id | нет>                    // AG-0036, D74
  ЗАДАЧА: данных достаточно — верни plan; нет — до 4 question_id (в ходе блока — до 6 вопросов блока)
```

### 7.9. Эндпоинты основного проекта

Эндпоинты — 32 операции [api/openapi.yaml](../spec/docs/api/openapi.yaml) (все `proposed`); список с эпиками бэкенда и решениями —
[backend/confirmation.md](../spec/docs/backend/confirmation.md) §3, поведение сервера — [backend/domain/](../spec/docs/backend/README.md).
Прежний набросок v0 из этого раздела убран (ревью AG-0055, часть 2): он расходился с API — архива документов на
сервере нет («Скачать все» собирается на устройстве, D56), вход — D41, ход блока — с `block_id` (D74), дозаполнение
план не устаревает (D90 п. 20).

Файл документа отдаётся подписанной ссылкой с ограниченным сроком (`getDocumentFile`): клиент скачивает файл сразу,
ссылку не хранит, после срока просит новую (D61); файл с реквизитами после срока удалён — `404`, S9 собирает
документ заново (D90 п. 25). До бэкенда `Remote`-реализации приложения ходят в Mockoon (D41).

## 8. Правила клиента для модели 🔒

`rules/vN.md` — раздел 4 брифа клиента без редактуры содержания. Мы добавляем только блок [ФОРМАТ]. Каждая правка клиента — новая версия; `Turn.rules_version` хранит, по какой версии сгенерирован план.

Известные дефекты v1, ждём правку клиента ⏳: дублированный абзац «По 157 УК» в 4.3 правил клиента (Q5); противоречие кейс 3 ↔ критерий 15 по иску о ТДС (Q2).

## 9. Flutter-приложение и тесты

Устройство Flutter-кода (слои, структура модуля, DI, навигация, кодстайл) —
[code_rulebook.md](code_rulebook.md) и [code_rules/architecture.md](code_rules/architecture.md).
Экраны и состояния — [design-documentation.md](design-documentation.md). Golden-кейсы модели,
харнесс и метрики живой модели — [testing.md](testing.md).
