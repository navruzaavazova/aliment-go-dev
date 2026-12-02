# Проверка моков AG-0054 (разово, не в CI)

`tool/contract_test` моки не проверяет (D88: 375 из 495 ответов — шаблоны Handlebars). Для AG-0054 моки
проверены живым Mockoon тем же CLI, что в `mockoon/Dockerfile`.

1. Поднять мок: `npx --yes @mockoon/cli@9.9.0 start --data mockoon/alimentgo_mock.json --port 5099`
   (список из 13 дел — с `MOCKOON_BLK_CASES=yes`).
2. `python3 -I live_check.py http://localhost:5099 <папка для ответов>` — дела, планы, ленты и ходы демо-дел `blk-*`
   AG-0054, счётчики (план ↔ `digest` ↔ лента), выбор ходов правилами `POST turns` по телам отметок; в конце `BAD: []`.
3. Ответы — по схемам контракта: `schema_check_test.dart.txt` положить в `tool/contract_test/test/` как
   `*_test.dart` и запустить `AG0054_LIVE=<папка> fvm dart test test/<файл>` — банк v5, каталог мока, факты дел,
   шаги планов и ходов (`PlanStep`, `PlanBlock`), ввод ходов (`TurnRequest`). После прогона файл удалить.
