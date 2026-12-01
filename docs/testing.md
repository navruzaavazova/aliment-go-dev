# Тестирование

Тесты в проекте двух видов, и «golden» в них означает разное — не путать:

- **golden-снимки** — эталонные картинки вёрстки (`matchesGoldenFile`), часть `melos run test`;
- **golden-кейсы** — кейсы клиента с ожидаемым результатом модели; их гоняет харнесс бэкенда против
  живой модели (D87), в этом репозитории они не запускаются.

## Обязательный минимум

- `modules/alimony_core` — unit на всё ядро клиента. Обязательные: `WorkingDayCalendar` — праздники и переносы,
  совпадение с `contract/calendar/` день за днём; эталонные векторы сроков `contract/vectors/deadlines.json` —
  общие с бэкендом (D87, D88); `DeadlineResolver` и другие расчёты для экранов.
- Бэкенд (D87): `Pseudonymizer` — на фикстурах каждого кейса выход не содержит ФИО, адресов, номеров ИП,
  паспортов; `TurnValidator` — каждый пункт [architecture.md](architecture.md) §7.7 отдельным тестом;
  `DocxRenderer` — повторяющиеся блоки, условные абзацы, отсутствие `{{` в результате. Здесь — как требование
  к спецификации, код и тесты — в репозитории бэкенда.
- Приложение: widget-тесты на каждое состояние StepCard, DocumentCard, QuestionCard (по типам),
  S6, S8, S9. Состояния — из [design-documentation.md](design-documentation.md).
- `contract_test` (`tool/contract_test`, D88): схемы `contract/` компилируются как JSON Schema 2020-12, каждый
  `$ref` в `contract/` и `docs/api/openapi.yaml` разрешается, календарь и векторы проходят свои схемы. Ответы
  Mockoon против договора — эпик роадмапа бэкенда.
- Golden-кейсы против живой модели — только через харнесс бэкенда.

Сверх минимума тестами покрываются экраны, переиспользуемые виджеты, блоки и вспомогательные
утилиты presentation-слоя. Моки — [mocktail](https://pub.dev/packages/mocktail), без кодогенерации.

## Запуск

```
fvm dart run melos run test        # весь репозиторий: чистые Dart-пакеты, Flutter-пакеты, приложение
fvm dart test                      # один чистый Dart-пакет, из его папки (alimony_core, core_contracts, network, tool/contract_test)
fvm flutter test                   # один Flutter-пакет или приложение, из его папки
fvm flutter test test/<группа>     # одна группа
```

Харнесса в этом репозитории нет: он — на Python рядом с оркестрацией в репозитории бэкенда (D87); ему нужен
ключ модели, а каждый прогон — расход клиента на токены.

## Раскладка

Тесты — обычные файлы `*_test.dart` с `main()`, зеркалят `lib/` своего пакета: их находят
`dart test` / `flutter test` и скрипты melos. Тесты приложения — в `test/` корня, тесты пакетов
и модулей — в их собственных `test/`. Фикстуры кейсов для ядра и `contract_test` — обезличенные:
реальных ФИО, адресов и номеров в репозитории нет.

## Unit- и bloc-тесты

Как писать — [code_rules/unit_tests.md](code_rules/unit_tests.md): моки на `mocktail`, новый
инстанс тестируемого класса на каждый тест, `blocTest` с `build` / `seed` / `act` / `expect`
для блоков. Состояние DI сбрасывается перед каждым тестом ([code_rules/di.md](code_rules/di.md#di-и-тестирование)).

## Golden-снимки

Как снимать и обновлять — [code_rules/golden_tests.md](code_rules/golden_tests.md): штатный
`matchesGoldenFile`, 100 % совпадение без погрешности, обновление по одной группе и с осмотром
каждого снимка. Провал кладёт рядом `*_testImage.png` и `*_masterImage.png` — сравнивать глазами.

## Golden-кейсы модели ✅

Гоняет харнесс бэкенда (D24, D87); его спецификация — `docs/backend/` (AG-0055, часть 3), туда же переедут
формат кейса и метрики ниже. Кейсы клиента → тесты. Один файл на кейс:

```yaml
id: case_01_bailiff_inactive
facts: { … facts из кейса 1 … }
situation: "Я получаю алименты на дочь по решению суда…"
expected:
  algorithm: base
  documents_required:
    - req_ip_status_info
    - pet_debt_calc
    - pet_property_financial_check
    - pet_arrest_accounts_property
    - pet_travel_ban
  documents_conditional:
    - pet_income_withholding
    - req_check_known_addresses
    - req_administrative_5_35_1
    - complaint_osp_head
  must_not_contain:
    - claim_change_to_fixed          # долг растёт
  questions_may_include: [q5_1, q7_2, q8_1, q8_2]
  questions_must_not_include: [q3_2, q3_6]   # уже в facts
  stop: false
```

Критерии прохождения: `documents_required` ⊆ выдано; выдано ⊆ `required ∪ conditional` (допуск ±1 условный — критерий 1, [product-spec.md](product-spec.md) §6); `must_not_contain` ∩ выдано = ∅; `questions_must_not_include` ∩ заданные = ∅.

Харнесс (Python, репозиторий бэкенда — D25, D87) прогоняет все кейсы на текущей версии правил, N повторов, печатает диф. Запускается на каждую правку `rules/` и `catalog/`.

## Метрики живой модели ✅

| Метрика | Как | Порог |
|---|---|---|
| Стабильность | одно дело × 10 прогонов → набор `template_id` | одинаковый набор ≥ 8 из 10 |
| Раунды | среднее число `need_info` на дело | ≤ 2 |
| Латентность | p50 / p95 хода | фиксируем, порога нет |
| Стоимость | токены × тариф, на ход и на дело | фиксируем |
| Валидация | доля ответов, отброшенных валидатором | ≤ 10 % |
