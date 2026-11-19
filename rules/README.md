# rules/ — правила клиента для модели 🔒

Содержание — клиента (запрет 5): не правим, только формат. Противоречие — ⏳ в `docs/open-questions.md`.
Версии — папками `vN`; промпт собирает `PromptBuilder` (architecture §7.8), ручного текста промпта в коде нет.

| Файл | Что | Источник |
|---|---|---|
| `v2/special_blocks.md` | спецблоки (12) и ветки «Не возбуждено» / «Окончено» слоями: текст клиента, ответы на наши вопросы парами, выдержки замечаний; [ФОРМАТ], цепочка жалоб, сроки; банк — `question_bank/v3.json` | «коррекция» и «замечания» 09.11, «ответы по спец блокам» 16.11 — `docs/client/`; уточнение 18.11 по срокам — `.workflow/tasks/AG-0041/docs/ответы_16.11.2026.md` (AG-0043, D75) |
| `v1/special_blocks.md` | история, модели не отдаётся: спецблоки (12) и ветки по документу 30.10 | «30.10.2026 вопросы ВСЕ спец блоки» — `.workflow/tasks/AG-0035/docs/` (AG-0036, D74) |

Базовых правил (`docs/architecture.md` §8, бриф клиента в `docs/client/`) здесь пока нет — их перенос отдельной задачей.

**Старшинство в `v2`:** уточнение 18.11 старше ответов 16.11, ответы — старше текста «коррекции» и «замечаний» (D75).

## Сайты `StepLink`

Модель выбирает id, адреса — у приложения (`PlanLinks`, AG-0038). Адреса — из текста клиента:

| id | Адрес клиента |
|---|---|
| `fssp_osp_search` | «Найдите ОСП по месту жительства должника на сайте ФССП» — адреса в тексте нет, берём из `IntakeLinks` / `DocumentLinks` |
| `fssp_ip_database` | https://fssp.gov.ru/iss/ip |
| `rosim_regional` | «https://***rosim.gov.ru» — региональные сайты ТУ Росимущества, точного адреса нет (⏳ Q76 (4)) |
| `torgi_gov_lots` | https://torgi.gov.ru/new/public/lots/reg |
| `alimony_indexation_calc` | https://timbrica.com/ru/alimony-indexation# |
| `rosstat_salaries` | https://rosstat.gov.ru/labor_market_employment_salaries |
| `penalty_calc` | https://dogovor-urist.ru/calculator/peni_alimenty/ |
