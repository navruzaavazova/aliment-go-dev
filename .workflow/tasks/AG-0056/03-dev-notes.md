# Заметки разработки — AG-0056

## Что сделано
**Здесь (`aliment-go-private`), ветка `tech/AG-0056`:**
- Шаг 1 (`484276c`) — закоммичены `AG-0055/docs/старт_бэкенда_B0.md` и папка задачи.
- Шаги 2–3 (`273e9d0`):
  - `_project.md`: абзацы «Спека» (условие по `spec/` и `.gitmodules`: есть — коммит в спеке → указатель на основную
    ветку спеки; нет — правка здесь) и «Репозиторий бэкенда» (путь, `Dn`/`Qn` здесь, общий счётчик, общий каркас);
  - правило «новый `proposed` → `confirmation.md` §3, `domain/*`, roadmap» — в `analyst.md`, `planner.md`, `reviewer.md`;
  - ссылка на «Спеку» — в `planner.md`, `developer.md`, `reviewer.md`, `analyst.md`.
- Шаги 4–5 (`8724eb6`):
  - `/task:new` считает номер по обоим `tasks/`: соседа нет — предупреждает и спрашивает; ID занят у соседа — папку
    не создаёт;
  - `.workflow/README.md`: раздел «Два репозитория» («Общий счётчик AG», «Общий каркас ролей»); `.workflow/` и `.claude/`
    в git;
  - база ревью MR — `origin/staging` (README и `review/mr.md`).

**Бэкенд (`../aliment-go-backend-private`):**
- Шаг 6:
  - `git init -b staging`, коммит `97310ba` — `.gitignore`;
  - `origin` — `navruzaavazova/aliment-go-backend-private`;
  - ветка `tech/AG-0056`.
- Шаги 7–9 (`7bbbd95`):
  - `.workflow/README.md`, `tasks/` и `reviews/` с `.gitkeep`;
  - 7 шаблонов: без 01b, «устройство» → «стенд», «шаги» → «запрос»;
  - 7 ролей под сервер;
  - 7 команд.
- Шаги 10–11 (`ee761c3`):
  - `.claude/settings.json`: `additionalDirectories` относительными путями на оба соседних репозитория;
  - `CLAUDE.md`: три репозитория, источник истины, запреты 1–10 под сервер, стек — `⏳ AG-0058`, DoD, порядок чтения.

## Отклонения от плана
| Пункт плана | Что сделано вместо | Почему |
|---|---|---|
| Шаг 9: 8 команд | 7 команд: `role/*` ×5, `task/new`, `review/mr` | опечатка плана, дизайнера нет |
| Шаг 8: `mr-reviewer` «с теми же заменами» | список проверок не повторяется, ссылка на `roles/reviewer.md` | две роли в одном репозитории не разойдутся |
| Запасной путь к спеке: `spec/` → `../aliment-go-spec-private/` | третья ступень — `../aliment-go-private/` без `spec/` (до AG-0057) | иначе роли до переезда ссылались бы на несуществующую папку |
| Шаг 6: `.gitignore` | плюс `*.pyc`, `*.iml`, `.claude/settings.local.json` | запасной вариант шага 10 — личный `settings.local.json` вне git |

## Ключевые решения
- Правило «Спека» лежит в одном абзаце `_project.md` каждого репозитория, роли только ссылаются на него. AG-0057
  удалит здесь ветку «нет» в одном месте.
- В бэкенде новый эндпоинт оформляется как `draft` с `Qn`. В `proposed` его переводит фронт (D36, roadmap B11).
- Каркас ролей бэкенда (режим работы, формат итога, обёртки) скопирован слово в слово; правка каркаса — в обоих
  репозиториях (README обоих).

## Затронутые файлы
- Здесь:
  - `.workflow/roles/{_project,analyst,planner,developer,reviewer}.md`, `.workflow/README.md`;
  - `.claude/commands/task/new.md`, `.claude/commands/review/mr.md`;
  - `.workflow/tasks/AG-0055/docs/старт_бэкенда_B0.md`, `.workflow/tasks/AG-0056/`.
- Бэкенд:
  - `.gitignore`, `CLAUDE.md`, `.claude/settings.json`;
  - `.claude/commands/{role/{analyst,planner,developer,reviewer,tester},task/new,review/mr}.md`;
  - `.workflow/{README.md,roles/*.md (7),templates/*.md (7),tasks/.gitkeep,reviews/.gitkeep}`.

## Проверка
- Кода нет, поэтому `melos analyze` и `melos test` не нужны: изменены только `.workflow/`, `.claude/` и `.md`.
- grep `fvm|melos|Flutter|Dart|BLoC|ARB|кит|устройств|Mockoon` по `.workflow`, `.claude`, `CLAUDE.md` бэкенда —
  только намеренные упоминания: приложение (Flutter), моки Mockoon, «гонка двух устройств».
- Скрипт проверки путей: 87 из 87 путей `spec/…` и `../aliment-go-private/…` в ролях, командах и `CLAUDE.md`
  бэкенда существуют в `../aliment-go-private` (раскладка спеки та же). Не найдены только будущие `spec/catalog`,
  `spec/templates`, `spec/golden` и плейсхолдеры `spec/…`.
- JSON `.claude/settings.json` валиден.
- git бэкенда: в `staging` один коммит, в `tech/AG-0056` — два, `origin` подключён. Здесь — 4 коммита в `tech/AG-0056`.
  Ничего не запушено.
- **В сессии Claude Code бэкенда не проверено.** Чек-лист отдан пользователю, результатов нет:
  1. `/status` показывает обе папки в additional directories; `../aliment-go-private/docs/decisions.md` читается без
     подтверждения; несуществующая `../aliment-go-spec-private` не даёт ошибки;
  2. `/task:new` без ID предлагает AG-0057;
  3. `/task:new AG-0055` предупреждает и папку не создаёт;
  4. здесь `/task:new` без ID предлагает AG-0057.

  Для тестировщика это блокер.
- Харнесс: не нужен, оркестрацию и контракт хода задача не трогает.

## Ревьюверу смотреть особо
- Запреты 1–10 в `CLAUDE.md` бэкенда — трактовка под сервер. Не потерялось ли что-то из запретов приложения;
  нет ли противоречия с `nfr.md` и D92.
- `_project.md` бэкенда, «Спека»: три ступени запасного пути — не путают ли они аналитика AG-0058.
- Правило «новый эндпоинт в бэкенде — `draft` с `Qn`» — проверить по D36 и `confirmation.md` §2.

## Известные ограничения / TODO
- Как Claude Code понимает относительные пути в `additionalDirectories` и несуществующую папку, не задокументировано;
  проверка — п. 1 выше. Не сработает — убрать запись из `settings.json`, оставить `--add-dir` из README и `CLAUDE.md`
  или личный `settings.local.json`.
- `git -C ../aliment-go-private …` из бэкенда спрашивает подтверждение — правило разрешения не добавлялось.
- Корневой `README.md` бэкенда, стек, CI и SessionStart-хук под Python — AG-0058. Удаление ветки «нет `spec/`» — AG-0057.
- Пуш и PR — по команде. Пустому remote бэкенда сначала нужен пуш `staging`, только потом PR `tech/AG-0056` → `staging`.
