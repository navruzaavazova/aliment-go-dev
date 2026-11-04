# rules/ — правила клиента для модели 🔒

Содержание — клиента (запрет 5): не правим, только формат. Противоречие — ⏳ в `docs/open-questions.md`.
Версии — папками `vN`; промпт собирает `PromptBuilder` (architecture §7.8), ручного текста промпта в коде нет.

| Файл | Что | Источник |
|---|---|---|
| `v1/special_blocks.md` | спецблоки (12) и ветки «Не возбуждено» / «Окончено»: вопросы → `question_id`, коды, правила | «30.10.2026 вопросы ВСЕ спец блоки» — `.workflow/tasks/AG-0035/docs/` (AG-0036, D74) |

Базовых правил (`docs/architecture.md` §8, бриф клиента в `docs/client/`) здесь пока нет — их перенос в `v1/` отдельной задачей.

## Сайты `StepLink`

Модель выбирает id, адреса — у приложения (`PlanLinks`, AG-0038). Адреса — из текста клиента:

| id | Адрес клиента |
|---|---|
| `fssp_osp_search` | «Найдите ОСП по месту жительства должника на сайте ФССП» — адреса в тексте нет, берём из `IntakeLinks` / `DocumentLinks` |
| `fssp_ip_database` | https://fssp.gov.ru/iss/ip |
| `rosim_regional` | «https://***rosim.gov.ru» — региональные сайты ТУ Росимущества, точного адреса нет (⏳ Q72 (12)) |
| `torgi_gov_lots` | https://torgi.gov.ru/new/public/lots/reg |
| `alimony_indexation_calc` | https://timbrica.com/ru/alimony-indexation# |
| `rosstat_salaries` | https://rosstat.gov.ru/labor_market_employment_salaries |
| `penalty_calc` | https://dogovor-urist.ru/calculator/peni_alimenty/ |
