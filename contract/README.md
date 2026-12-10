# contract/ — общий договор приложения и бэкенда

Схемы данных дела и хода, общие данные для расчёта сроков. Источник истины для обеих сторон:
модели приложения пишутся по ним, модели бэкенда на Python генерируются из них (D15, D36, D87).
HTTP API — [docs/api/openapi.yaml](../docs/api/openapi.yaml): ссылается сюда через `$ref`.
Раскладка и правила — D88.

## Состав

| Файл | Корень | Что |
|---|---|---|
| `facts.schema.json` | `Facts` | Состояние дела (D5); пометка `x-pii` на каждом листовом поле и массиве |
| `turn_request.schema.json` | `TurnRequest` | Ход: текст ситуации, ответы, ход блока |
| `turn_result.schema.json` | `ModelTurnResult` | Итог хода **в форме модели** — `response_format` и `TurnValidator`; у `ready` (`ModelReadyResult`) — `PlanContent`. HTTP-форма с сохранённым `Plan` — `TurnResult` / `ReadyResult` в `openapi.yaml`; имена разные, чтобы генерация моделей не столкнула их |
| `plan.schema.json` | `PlanContent` | Содержимое плана: шаги, сроки, блоки |
| `catalog_item.schema.json` | `CatalogItem` | Документ каталога; `Catalog` с группами, `TemplateId` |
| `question.schema.json` | `Question` | Вопрос банка; `QuestionBank` с блоками, `QuestionId`, `BlockId`, `StepLink` |
| `VERSION` | — | Версия контракта: `appContractVersion` приложения, заголовок `X-Contract-Version` (D70) |
| `calendar/` | — | Производственный календарь РФ по годам и его схема |
| `vectors/` | — | Эталонные векторы сроков и их схема |

## Правила

- **JSON Schema 2020-12, файлы — JSON**, не YAML: в YAML 1.1 (PyYAML) `yes` и `no` читаются как булевы,
  а это значения `YesNoUnknown`. Комментарий — ключ `$comment`.
- **Ссылки между файлами — относительные** (`question.schema.json#/$defs/BlockId`). Общий тип живёт у владельца;
  зависимости файлов без циклов: `catalog_item`, `question` ← `facts`, `plan` ← `turn_request`, `turn_result`.
- **`openapi.yaml` ссылается алиасами** с теми же именами компонентов (`Facts: {$ref: …}`): имена для генерации
  моделей не меняются.
- **Изменение схемы** — новая версия в `VERSION` и `appContractVersion`, запись в `docs/decisions.md`, отдельный
  коммит `[AG-XXXX] contract: vX.Y …` (D28), зелёный `contract_test`, правка моделей `alimony_core`.
- **`VERSION` покрывает только схемы.** Календарь и векторы — данные: новый год или новый вектор версию не
  поднимают. Меняется формат файла данных (`calendar.schema.json`, `deadlines.schema.json`) — как схема.

## Календарь и векторы

- `calendar/ru/<год>.json` — по `calendar/calendar.schema.json`. Источник — ст. 112 ТК РФ и постановление
  Правительства РФ о переносе выходных дней на год. Обновление — раз в год, когда выходит постановление
  (обычно сентябрь–октябрь): файл года, его копия в `modules/alimony_core/lib/calendar/`, векторы на новую
  границу года. Копию с JSON сверяет `calendar_json_sync_test` (D88, Q12).
- `vectors/deadlines.json` — по `vectors/deadlines.schema.json`: даты на S8 считает приложение, сроки подач
  и `next_action` — бэкенд (D87); векторы проходят обе реализации. Ожидания считаются независимо от кода.

## Проверки

- `tool/contract_test` — схемы компилируются, все `$ref` здесь и в `openapi.yaml` разрешаются, календарь
  и векторы проходят свои схемы (`fvm dart run melos run test`).
- `modules/alimony_core` — векторы сроков и синхронизация календаря.
- `tool/contract_test/test/version_test.dart` — `appContractVersion` приложения совпадает с `VERSION`.

Переезд в отдельный репозиторий спеки, общий для приложения и бэкенда, — [docs/backend/spec-repo.md](../docs/backend/spec-repo.md)
(D87, Q96), сам переезд — эпик роадмапа бэкенда.
