# План реализации — AG-0057

## Подход
Переезд идёт по `docs/backend/spec-repo.md` §7 в три фазы. **A** — спека: импорт истории, затем её ветка задачи.
**B** — здесь одна ветка `tech/AG-0057`: удаление каталогов, сабмодуль, пути, ссылки, доки, роли, `D95`. **C** — шаги
владельца: push, PR, Render, мерж. Порядок «спека → приложение» обязателен: сабмодулю нужен коммит в remote спеки.

Решения планировщика:
- **История.** `git clone --single-branch --branch staging --no-tags` из `origin` (GitHub, не рабочая копия) прямо
  в `../aliment-go-spec-private`, затем `git filter-repo --path …` по шести путям. Папка сразу становится рабочей
  копией спеки. Переименований в переезжающие каталоги в истории нет (проверено), поэтому `--path` хватает.
- **Сабмодуль.** `git submodule add -b staging https://github.com/navruzaavazova/aliment-go-spec.git spec`.
  В `.gitmodules` попадает https-URL, его клонируют Render и чужие клоны. `branch = staging` нужен, чтобы
  `git submodule update --remote spec` поднимал указатель на основную ветку спеки, а не на ветку задачи.
- **Громкое падение.** Одна точка в каждом пакете, который читает спеку: геттер корня в `test/support/`. Если `spec/`
  нет или он пуст (так выглядит неинициализированный сабмодуль), он бросает
  `StateError('сабмодуль `spec/` не инициализирован: `git submodule update --init`')`. Тест падает на загрузке
  с этим текстом. Общий пакет под шесть копий по ~10 строк не заводим: участник workspace и dev-зависимость
  в шести pubspec обходятся дороже копии, а путь `../../spec` у всех пакетов одинаковый.
- **Ссылки** правит скрипт `docs/spec_links.py` в папке задачи (Python 3 stdlib, запуск `python3 -I`). У него режимы
  `check` и `rewrite` и стороны `--side app|spec`; повторный `rewrite` ничего не меняет. Скрипт лежит в папке задачи:
  ревьювер и тестировщик повторяют ту же проверку «ноль битых», а scratchpad между стадиями теряется. В `tool/`
  ему не место: там поддерживаемые Dart-скрипты под `analyze` (один стек, D87), а это разовая миграция.

## Шаги
⚠ — внешнее действие разработчика, разрешено. 👤 — шаг владельца, разработчик его не делает.

**A. Спека (`../aliment-go-spec-private`)**
1. **Предусловия.**
   - `git fetch origin`; `origin/staging` совпадает с базой ветки (`0cf4b4c`).
   - У открытых веток пуст `git log origin/staging..<ветка> -- contract docs/api docs/backend docs/client rules question_bank`.
   - Папки спеки нет; `git ls-remote` спеки пуст.
   - `brew install git-filter-repo` — установка с подтверждения в сессии.
2. **Импорт:** clone (см. «Подход») → `git filter-repo --path contract/ --path docs/api/ --path docs/backend/
   --path docs/client/ --path rules/ --path question_bank/` → `git remote add origin <https-URL спеки>`
   (filter-repo удаляет `origin`). **Проверка:**
   - для каждого из шести путей `git -C <прил.> rev-parse origin/staging:<путь>` = `git rev-parse HEAD:<путь>`
     (деревья совпадают побайтно);
   - в корне спеки только `contract docs question_bank rules`, в `docs/` — `api backend client`;
   - `contract/VERSION` = `0.2`; число коммитов записать в заметки.
3. **Тег и push.** `git tag -a contract-v0.2 -m "[AG-0057] contract v0.2 — импорт истории из aliment-go-dev"` на HEAD.
   ⚠ `git push -u origin staging`, ⚠ `git push origin contract-v0.2`. **Проверка:**
   - `git ls-remote --symref origin HEAD` → `refs/heads/staging`: первый push в пустой репозиторий делает ветку
     дефолтной, иначе 👤 настройка в GitHub;
   - ветки `master` нет.
4. **Ветка `tech/AG-0057` спеки от `staging`**, коммиты:
   - `[AG-0057] README спеки: индекс и правила изменения` — раскладка (§3), кто что читает (§2), доступ (§5),
     поток изменений (§6):
     - ветка с номером задачи-потребителя;
     - PR спеки мержится вместе с PR приложения;
     - указатель стоит на коммите `staging`;
     - тег `contract-vX.Y` — на мерж-коммите;
     - `Dn` ведётся в реестре приложения.

     Кода в спеке нет, договор проверяет `contract_test` приложения.
   - `[AG-0057] ссылки на репозиторий приложения — абсолютные` — `spec_links.py rewrite --side spec`: пересчитать
     (на 12.12 — 35), заменить на `https://github.com/navruzaavazova/aliment-go-dev/blob/staging/<путь>`
     (для каталога — `tree`). Якорь сохраняется, `Dn`/`Qn` в тексте не меняются.
   - `[AG-0057] docs/backend: переезд выполнен`:
     - `spec-repo.md` — статус «выполнен, AG-0057, D95», remote, папка, `staging`; §4 и §7 описывают сделанное;
       «этот репозиторий» → «репозиторий приложения»;
     - `roadmap.md` — B0 п. 2 ✅ AG-0057;
     - та же устаревшая фраза «договор пока ведёт этот репозиторий» в `docs/backend/README.md`
       (стр. 4–6, 133) и `contract/README.md` (стр. 51–52).

   **Проверка:** `spec_links.py check --side spec` — ни одной относительной ссылки за корень спеки, каждая
   абсолютная ссылка ведёт в существующий путь приложения. ⚠ `git push -u origin tech/AG-0057`. 👤 PR спеки.

**B. Приложение (ветка `tech/AG-0057`)**
5. **Сабмодуль вместо каталогов.**
   - `git rm -r contract docs/api docs/backend docs/client rules question_bank`.
   - `git submodule add -b staging <https-URL> spec`, затем `git -C spec fetch origin tech/AG-0057 && git -C spec checkout FETCH_HEAD`.
   - `git add .gitmodules spec`.

   **Проверка:** `git config -f .gitmodules submodule.spec.url` — https-URL, не локальный путь;
   `git ls-files -s spec` — режим `160000`.
6. **Пути — тем же коммитом**, чтобы коммит был зелёным:
   - `modules/alimony_core/test/support/contract_paths.dart` — `../../spec/contract` через проверку спеки,
     комментарий «переедет» заменить фактом.
   - `tool/contract_test/test/support/contract_files.dart`:
     - `specRoot` = `repoRoot/spec` с проверкой, от него `contractDir` и `openapiFile`;
     - `relative()` считается от корня спеки: имена тестов и ожидаемый список в `schemas_test.dart` остаются
       `contract/…`;
     - `version_test` читает `lib/config/…` от `repoRoot`, как сейчас.
   - **Сверх §4:** `test/support/spec_files.dart` (`specFile(path)` с той же проверкой) в `reference`, `case_data`,
     `plan`, `turn`. На него переходят 10 чтений `../../question_bank/…` в 7 тестах:
     - `reference` — `question_bank_v3_test.dart`, `question_bank_v4_test.dart`, `question_bank_v5_test.dart`;
     - `case_data` — `block_question_rules_test.dart`;
     - `plan` — `plan_ask_answers_test.dart`, `plan_step_mark_view_test.dart`;
     - `turn` — `load_question_round_use_case_test.dart` (×2), `block_questions_view_test.dart`.
   - **Мок:**
     - `mockoon/Dockerfile` — `COPY spec/question_bank/v5.json /home/mockoon/spec/question_bank/v5.json`, комментарии;
     - `.dockerignore` — `!spec/question_bank/v5.json`;
     - `mockoon/alimentgo_mock.json`, роут `GET /question-bank` — `filePath: ../spec/question_bank/v5.json`;
       `documentation` и `label` не трогаем.
   - `render.yaml` `buildFilter.paths`: `mockoon/**`, `spec`, `.gitmodules`, `.dockerignore`. Сдвиг указателя
     в диффе — это путь `spec`, без `/**`.

   **Проверка:**
   - `fvm dart test` в `modules/alimony_core` и `tool/contract_test`, `fvm flutter test` в четырёх модулях.
   - `git submodule deinit -f spec`: эти тесты падают с текстом подсказки, `fvm dart run melos run analyze`
     зелёный. Затем `git submodule update --init` — тесты снова зелёные.
   - Docker: `docker build -f mockoon/Dockerfile -t alimentgo-mock:ag-0057 .` → `docker run -d -p 3999:10000 …` →
     `curl -s localhost:3999/api/v1/question-bank` отдаёт `"version": "v5"` → контейнер удалить.

   Коммит `[AG-0057] договор и материалы клиента — сабмодулем spec/: пути тестов, мока и Render`.
7. **Ссылки отсюда.**
   - `spec_links.py check --side app` — пересчёт: ожидается ~83, другое число записать в заметки.
   - `rewrite --side app`: ссылка, цель которой внутри переехавших каталогов, становится относительной ссылкой
     в `spec/…` от файла-источника. `.workflow/tasks/**` и `spec/**` не сканируются.
   - `check` повторно — ноль ссылок мимо `spec/` и ноль битых.

   Коммит `[AG-0057] docs: ссылки на договор — через spec/`.
8. **Доки здесь** (`[AG-0057] docs: …`):
   - `CLAUDE.md`:
     - «Источник истины» п. 1–3 — файлы в сабмодуле `spec/`;
     - дерево структуры — `spec/` вместо `contract/`, `rules/`, `question_bank/`, `docs/api|backend|client`;
     - «Запуск» — клон с сабмодулем;
     - вводный перечень — AG-0057 (D95), счётчик `D1–D95`.
   - `README.md`: структура, «Данные и контракт», «Бэкенд», «Запуск».
   - `docs/install.md`:
     - `git clone --recurse-submodules` и `git submodule update --init`;
     - без доступа к спеке не работают тесты на спеке (договор и банк вопросов) и образ Mockoon;
     - дерево; локальный Mockoon читает банк из `spec/`;
     - раздел Render: пересборка по `mockoon/` и `spec`, банк — `spec/question_bank/v5.json`, Render нужен доступ
       к спеке;
     - на github.com ссылки внутрь `spec/` не открываются.
   - `docs/git.md`, раздел «Репозиторий спеки»:
     - `staging` — ветка по умолчанию;
     - ветки называются по номеру задачи-потребителя;
     - PR спеки мержится вместе с PR приложения;
     - указатель стоит на коммите `staging` спеки;
     - тег `contract-vX.Y` ставится на мерж-коммит, первый — `contract-v0.2`.
   - `docs/testing.md`: тесты на спеке требуют сабмодуль, без него падают с подсказкой.
   - `docs/open-questions.md` Q96: «переезд — AG-0057, D95».
   - `docs/decisions.md` — `D95` в формате D90–D94:
     - спека: remote, папка, `staging` без `master`;
     - импорт прямым push и тег `contract-v0.2`;
     - сабмодуль `spec/` (https, `branch = staging`);
     - ссылки: отсюда — через `spec/`, оттуда — абсолютные на `staging`;
     - громкое падение тестов на спеке; клиенту — приложение без спеки;
     - «Отвергнуто»: молчаливый пропуск, копия (Q96 «а»), PR в пустой репозиторий.
9. **Роли** (`[AG-0057] workflow: правило «Спека» безусловное`):
   - `_project.md`: раздел «Спека» без ветки «`spec/` нет»; пункт «В корне рядом с кодом: `contract/`…» → сабмодуль
     `spec/`.
   - Условия «если / при подключённом `spec/`» становятся безусловными в `analyst.md`, `planner.md`,
     `developer.md`, `reviewer.md`, `mr-reviewer.md` и `.workflow/README.md` (стр. 116).
   - Пути договора в тексте ролей не переписываем: правило «читаются как `spec/…`» стоит в `_project.md` один раз.
10. **Итоговые проверки.** `fvm dart run melos run analyze` и `fvm dart run melos run test` зелёные; дрейф golden
    `auth` и `ui_kit` известен и к задаче не относится. В `03-dev-notes.md` — SHA импорта и тега, число коммитов
    спеки, счётчики ссылок до и после. Папка задачи коммитится как обычно (`[AG-0057] workflow: …`).

**C. Владелец и мерж**
11. 👤 Push `tech/AG-0057` в `origin`, PR здесь и в спеке. В `client` — не пушим.
12. 👤 Render:
    - доступ GitHub-приложения к `aliment-go-spec`;
    - Blueprint → `tech/AG-0057`, деплой;
    - `/api/v1/question-bank` отдаёт v5.
13. **Мерж:**
    1. 👤 Мерж PR спеки.
    2. Указатель здесь — на коммит `staging` спеки: `git -C spec fetch && git -C spec checkout origin/staging`, тесты
       на спеке, коммит `[AG-0057] spec: указатель на staging спеки`. Делает разработчик или владелец.
    3. 👤 Push. Render пересобирается на изменении только указателя — это и есть проверка `buildFilter`.
    4. 👤 Мерж здесь. Перед ним `git -C spec merge-base --is-ancestor HEAD origin/staging`.
    5. 👤 Blueprint обратно на `staging`.

## Затрагиваемые модули и файлы
- **Спека:**
  - `README.md` — новый;
  - `docs/backend/{spec-repo,roadmap,README}.md`, `contract/README.md`;
  - ссылки — ещё ~10 файлов `docs/backend/**` и `docs/client/README.md`.
- **Здесь, код и конфиги:**
  - удаление шести каталогов, `.gitmodules`, `spec`;
  - `modules/alimony_core/test/support/contract_paths.dart`, `tool/contract_test/test/support/contract_files.dart`;
  - `modules/{reference,case_data,plan,turn}/test/support/spec_files.dart` и 7 тестов из шага 6;
  - `mockoon/Dockerfile`, `.dockerignore`, `mockoon/alimentgo_mock.json`, `render.yaml`.
- **Здесь, доки:**
  - `CLAUDE.md`, `README.md`;
  - `docs/{install,git,testing,decisions,open-questions}.md`;
  - ссылки — `docs/{architecture,followups,product-spec}.md`.
- **Роли:** `.workflow/roles/{_project,analyst,planner,developer,reviewer,mr-reviewer}.md`, `.workflow/README.md`.
- **Задача:** `.workflow/tasks/AG-0057/docs/spec_links.py`.

## Вне scope
- Репозиторий бэкенда (сабмодуль — AG-0058; его роли уже на `spec/…`).
- `.github/workflows/dart.yml`: `submodules` и токен — B9.
- `.claude/hooks/session-start.sh`. Облачная сессия Claude Code сабмодуль не инициализирует, тесты на спеке там
  упадут с подсказкой. Инициализацию в хуке делать отдельной задачей, если понадобится.
- Пути в тексте доков, в комментариях Dart и JSON мока; старые `.workflow/tasks/`.
- Содержание контракта (`contract_version` прежняя) и материалов клиента.
- Перенос `architecture.md` и `documents-spec.md`; `catalog/`, `templates/`, `golden/`; CI спеки.
- Push в `client`.

## Риски и запасные варианты
- **Окно заморозки.** Пока PR не влит, на `staging` не должно появиться правок переезжающих каталогов. Перед мержем
  `git log <база импорта>..origin/staging -- <6 путей>` пуст. Если не пуст, правки переносятся PR в спеку,
  а до шага 13 возможен повторный импорт.
- **Повторный импорт и откат спеки.** Force-push `staging` и тега спеки допустим только с явного «да» владельца
  и пока на спеку никто не ссылается: PR здесь не влит, AG-0058 сабмодуль не подключил. После этого — только новые
  коммиты.
- **Откат здесь.** До мержа ветку сбросить. После мержа revert squash-коммита возвращает каталоги, спека остаётся.
- **Render и приватный сабмодуль.** Без доступа образ падает на `COPY`. Здесь не мержим, пока деплой
  на `tech/AG-0057` не прошёл. Если `buildFilter` не ловит указатель — убрать `buildFilter`.
- **github.com.** Относительные ссылки внутрь сабмодуля на сайте не открываются: сабмодуль там — ссылка на коммит
  чужого репозитория. В IDE и локально ссылки работают. Решение §5 не меняем, пишем заметку в `install.md`.
- **filter-repo.** Смешанные коммиты теряют часть изменений. `#NN` в сообщениях мержей в спеке укажут на её PR.
  Полная история остаётся здесь.
- **Разные указатели фронта и бэка** — на стенде ловит `426` (D70).

## Критерии готовности
- **Спека:**
  - `staging` содержит историю шести каталогов, деревья совпадают с `origin/staging` приложения;
  - тег `contract-v0.2` есть, `staging` — ветка по умолчанию, `master` нет;
  - в `tech/AG-0057` спеки — README и абсолютные ссылки.
- **Здесь:**
  - каталогов нет, `spec/` — сабмодуль с https-URL;
  - `analyze` и `test` зелёные (кроме известного дрейфа golden);
  - `spec_links.py check` даёт ноль на обеих сторонах.
- **Без `spec/`:** `analyze` зелёный, тесты на спеке падают с текстом
  «сабмодуль `spec/` не инициализирован: `git submodule update --init`».
- **Mockoon:** образ собирается локально, `GET /question-bank` отдаёт v5.
- **Доки:** обновлены доки, роли, `D95`, Q96.
- **Владелец:** деплой Render с сабмодулем и пересборка на сдвиге указателя — при тестировании.

## Расхождения с анализом
1. **Тесты банка вопросов.** Анализ: без `spec/` падают тесты договора (`contract_test`, векторы, календарь). На деле
   `question_bank/` напрямую читают ещё 7 тестов в `reference`, `case_data`, `plan`, `turn`, в том числе golden
   `plan_step_mark` и `questions_block_*`. В таблице §4 их нет. Без правки они упадут на пути, без `spec/` — с
   невнятным `PathNotFoundException`.
   Предложение: шаг 6 — в каждом из четырёх модулей та же точка с подсказкой. В `D95`, `install.md`
   и `testing.md` писать «тесты на спеке: договор и банк вопросов». Решение анализа выполнимо, оно лишь шире.
2. **Дополнения, не противоречия.** В спеке устаревшая фраза «договор ведёт этот репозиторий» правится ещё
   в `docs/backend/README.md` и `contract/README.md`. Здесь обновляются ещё `docs/testing.md` и статус Q96.
