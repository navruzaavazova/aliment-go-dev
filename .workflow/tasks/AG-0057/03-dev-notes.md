# Заметки разработки — AG-0057

Прогон стадии без диалога по команде владельца; фазы A и B плана (шаги 1–10). Фаза C (шаги 11–13) — владельца,
шаг 13.2 (указатель на `staging` спеки) — после мержа PR спеки.

## Что сделано

**A. Спека (`../aliment-go-spec-private`, remote `https://github.com/navruzaavazova/aliment-go-spec.git`)**
- Шаг 1 — предусловия: `origin/staging` = база ветки `0cf4b4c`; у веток `origin/*` пусто
  `git log origin/staging..<ветка> -- <6 путей>`. Непустые — только `client/main` (снимки для клиента),
  локальные `client-sync/AG-0039`, `client-sync/AG-0050` и старая локальная `tech/AG-0041` (18.11, не на `origin`) —
  не открытая работа. Папки спеки не было, `ls-remote` спеки пуст. `git-filter-repo` поставлен `brew install`
  (версия `3b75eadd81d7`).
- Шаг 2 — импорт: `git clone --single-branch --branch staging --no-tags` из `origin` (GitHub) прямо
  в `../aliment-go-spec-private` → `git filter-repo --path contract/ --path docs/api/ --path docs/backend/
  --path docs/client/ --path rules/ --path question_bank/` → `git remote add origin <https спеки>`.
  Переименований через границу переезжающих путей в истории нет (проверено `git log -M --diff-filter=R`).
  - деревья шести путей совпали с `origin/staging` приложения побайтно (`rev-parse <ref>:<путь>`): `contract`
    `b54c01d`, `docs/api` `5ccdca0`, `docs/backend` `8590d64`, `docs/client` `eb10fa2`, `rules` `2faac3a`,
    `question_bank` `9f28d84`;
  - в корне спеки только `contract docs question_bank rules`, в `docs/` — `api backend client`; `contract/VERSION` = `0.2`;
  - **коммитов импорта — 132** (из 792), последний — `69f8b39` «Merge pull request #49 … tech/AG-0055».
- Шаг 3 — тег и push: аннотированный тег `contract-v0.2` (объект `e59bb82`) на `69f8b39`;
  `git push -u origin staging`, `git push origin contract-v0.2`. `git ls-remote --symref origin HEAD` →
  `refs/heads/staging`, ветки `master` нет.
- Шаг 4 — ветка `tech/AG-0057` спеки от `staging`, запушена (`git push -u origin tech/AG-0057`), 4 коммита:
  - `5d26bfb` `[AG-0057] README спеки: индекс и правила изменения` — раскладка (§3), кто что читает (§2), доступ (§5),
    поток изменений (§6), ссылки;
  - `940b5b1` `[AG-0057] ссылки на репозиторий приложения — абсолютные` — `spec_links.py rewrite --side spec`:
    **35** ссылок в 14 файлах (ровно как в анализе) → `https://github.com/navruzaavazova/aliment-go-dev/blob/staging/<путь>`;
  - `fba80d5` `[AG-0057] docs/backend: переезд выполнен` — `spec-repo.md` (статус, remote, папка, `staging`, §4 и §7
    о сделанном, «этот репозиторий» → «репозиторий приложения»), `roadmap.md` B0 п. 2 ✅ AG-0057 (D95),
    `docs/backend/README.md` (стр. 4–6 и §8) и `contract/README.md` (последний абзац);
  - `3ccd87b` `[AG-0057] spec-repo: buildFilter до переезда и проверки переезда — точнее` — правка своей же таблицы
    и формулировки проверок (см. «Отступления»).
  - `spec_links.py check --side spec` → `app_abs=41, inside=293`, проблем 0 (41 = 35 переписанных + 6 новых
    абсолютных в README и `spec-repo.md`).

**B. Приложение (ветка `tech/AG-0057`, коммиты локальные, не запушены)**
- `588dca5` `[AG-0057] workflow: анализ, план и скрипт ссылок spec_links.py` — папка задачи и `docs/spec_links.py`.
- Шаги 5–6 — `53e60e8` `[AG-0057] договор и материалы клиента — сабмодулем spec/: пути тестов, мока и Render`:
  - `git rm -r` шести каталогов (96 файлов); `git submodule add -b staging <https> spec`, указатель —
    на коммит ветки задачи спеки (`fba80d5`, затем `3ccd87b`); `.gitmodules`: `url = https://github.com/navruzaavazova/aliment-go-spec.git`,
    `branch = staging`; `git ls-files -s spec` → `160000`;
  - `modules/alimony_core/test/support/contract_paths.dart` — `specRoot` (геттер с проверкой) → `contractRoot`
    = `../../spec/contract`;
  - `tool/contract_test/test/support/contract_files.dart` — `specRoot` (`repoRoot/spec` с проверкой), от него
    `contractDir` и `openapiFile`; `relative()` — от корня спеки (имена тестов и список в `schemas_test` прежние);
    `version_test` читает `lib/config/…` от `repoRoot`;
  - `test/support/spec_files.dart` (`specFile(path)` с той же проверкой) в `reference`, `case_data`, `plan`, `turn`;
    на него переведены 9 мест чтения `../../question_bank/…` в 8 тестах (см. «Отступления»);
  - мок: `mockoon/Dockerfile` (`COPY spec/question_bank/v5.json /home/mockoon/spec/question_bank/v5.json`,
    комментарии), `.dockerignore` (`!spec/question_bank/v5.json`), роут `GET /question-bank` — `filePath:
    ../spec/question_bank/v5.json` (`documentation` и `label` не тронуты);
  - `render.yaml` `buildFilter.paths`: `mockoon/**`, `spec`, `.gitmodules`, `.dockerignore`.
- Шаг 7 — `cb78e04` `[AG-0057] docs: ссылки на договор — через spec/`: `spec_links.py check --side app` до правки —
  **83** (decisions 25, open-questions 21, architecture 11, followups 11, README 8, CLAUDE.md 4, testing 2,
  product-spec 1 — ровно как в анализе); `rewrite` → 83 ссылки в 8 файлах; повторный `rewrite` — 0 изменений.
- Шаг 8 — `c07095e` `[AG-0057] docs: спека сабмодулем spec/ — CLAUDE.md, README, install, git, testing, D95, Q96`:
  - `CLAUDE.md` — преамбула «Источника истины» (договор в `spec/`, клон, порядок правки), п. 3 «(в спеке)», дерево
    (`spec/` вместо `contract/`, `rules/`, `question_bank/`, `docs/api|backend|client`), абзац о бэкенде, «Запуск»
    (клон с сабмодулем; без него `analyze` зелёный, тесты на спеке падают с подсказкой), вводный перечень — AG-0057
    (D95), `D1–D95`;
  - `README.md` — материалы юриста в спеке, абзац о спеке в «Данные и контракт», тесты на спеке в «Качество»,
    клон в «Запуск», банк мока из `spec/`, «Бэкенд», дерево;
  - `docs/install.md` — новый раздел «Клон и сабмодуль спеки» (`--recurse-submodules`, `submodule update --init`,
    что не работает без доступа, указатель, ссылки на github.com), дерево, локальный Mockoon и таблица сценариев —
    банк из `spec/`, раздел Render (пересборка по `mockoon/`, `spec`, `.gitmodules`, `.dockerignore`; Render нужен
    доступ к спеке), пункт «Частые проблемы»;
  - `docs/git.md` — раздел «Репозиторий спеки»;
  - `docs/testing.md` — раздел «Тесты на спеке»;
  - `docs/decisions.md` — `D95`, шапка `D1–D95`; `docs/open-questions.md` Q96 — «переезд выполнен — AG-0057, D95».
- Шаг 9 — `7941c18` `[AG-0057] workflow: правило «Спека» безусловное`: `_project.md` (пункт про сабмодуль `spec/`
  вместо «в корне рядом с кодом: `contract/`…»; раздел «Спека» без ветки «`spec/` нет»), `developer.md`,
  `planner.md`, `reviewer.md`, `mr-reviewer.md` — без условия «при подключённом / если есть `spec/`».
- Шаг 10 — проверки ниже; указатель `spec/` сдвинут на `3ccd87b` отдельным коммитом `65f0702`
  `[AG-0057] spec: указатель на tech/AG-0057 спеки (3ccd87b)` (см. «Отступления»).
- Итог стадии — `[AG-0057] workflow: итог разработки` (этот файл и отметка в `task.md`).

## Отклонения от плана
| Пункт плана | Что сделано вместо | Почему |
|---|---|---|
| Шаг 6: «10 чтений `../../question_bank/…` в 7 тестах» | 9 мест чтения в 8 файлах: `reference` — v3, v4, v5; `case_data` — 1; `plan` — 2; `turn` — `load_question_round_use_case_test` ×2 и `block_questions_view_test` | Пересчёт по коду: в v4-тесте одно место (`read(name)` вызывается для двух файлов), файлов 8, а не 7. Расхождение со «Расхождением с анализом» п. 1 только в счёте |
| Шаг 6: проверка Docker (`docker build` → `curl /api/v1/question-bank` → v5) | **не выполнена**: docker-демон не запущен (`docker info` — нет `docker.sock`), Docker Desktop по условию стадии не запускал. Вместо — проверка, что путь роута `../spec/question_bank/v5.json` от `mockoon/` разрешается в файл с `"version": "v5"` | Ограничение окружения. Сборку образа и `GET /question-bank` нужно прогнать тестировщику или владельцу (см. «Известные ограничения») |
| Шаг 9: `.workflow/README.md` (стр. 116) — условие сделать безусловным | Не правил | Там условие «если договор менялся» (подъём указателя нужен только при смене договора), а не «если есть `spec/`»; править нечего |
| Шаг 4: три коммита спеки | Четвёртый `3ccd87b` и сдвиг указателя здесь коммитом `[AG-0057] spec: указатель на tech/AG-0057 спеки (3ccd87b)` | В своей таблице `spec-repo.md` §4 пропустил `.dockerignore` в колонке «До переезда», а в §7 п. 3 написал сборку образа как пройденную проверку, хотя Docker не запускался. Исправил новым коммитом (без force-push) |
| Скрипт ссылок | На стороне app не сканирует файлы внутри переезжающих каталогов; на стороне spec `README.md` в корне спеки — своя цель, а не ссылка в приложение (`SPEC_ROOT_FILES`) | Иначе до удаления каталогов счёт был бы 367 вместо 83, а ссылки `spec-repo.md` на `../../README.md` (корень спеки) читались бы как ссылки в приложение |
| `docs/git.md` | Сверх плана — пункт «force-push в `staging` спеки и перенос тегов запрещены» | Вывод из риска плана «после того как на спеку сослались — только новые коммиты»; если лишнее — убрать строку |

## Ключевые решения
- **Точка проверки спеки** — в `alimony_core` геттер `specRoot` (а `contractRoot` стал геттером): `const` с проверкой
  невозможен. В `contract_test` — ленивый top-level `final specRoot = _specRoot()`: бросает при первом обращении,
  т. е. на загрузке теста. «Не инициализирован» = каталога нет или он пуст: так выглядит и клон без
  `--recurse-submodules`, и `git submodule deinit`.
- `dart:io` убран из 8 тестов, где он был нужен только для `File(...)` (иначе `unused_import`).
- `.gitmodules` с `branch = staging` — только для `git submodule update --remote`; обычный `update` ставит
  записанный коммит.
- В спеке абсолютные ссылки на каталог — `tree`, на файл — `blob` (по рабочей копии приложения); таких на каталог
  в спеке не оказалось.
- Тег — аннотированный, чтобы был автор и дата импорта.

## Затронутые файлы
- **Спека:** `README.md` (новый); `docs/backend/{spec-repo,roadmap,README}.md`, `contract/README.md`; ссылки —
  `docs/backend/{README,harness,mocks,orchestration,roadmap,spec-repo}.md`,
  `docs/backend/domain/{auth,cases,documents,plan,reference,submissions,turns}.md`, `docs/client/README.md`.
- **Здесь, код и конфиги:** удалены `contract/`, `docs/api/`, `docs/backend/`, `docs/client/`, `rules/`,
  `question_bank/`; `.gitmodules`, `spec`; `modules/alimony_core/test/support/contract_paths.dart`,
  `tool/contract_test/test/support/contract_files.dart`; `modules/{reference,case_data,plan,turn}/test/support/spec_files.dart`;
  тесты `reference/test/data/dto/question_bank_v{3,4,5}_test.dart`,
  `case_data/test/domain/block_questions/block_question_rules_test.dart`,
  `plan/test/domain/plan_ask_answers_test.dart`, `plan/test/presentation/plan_step_mark_view_test.dart`,
  `turn/test/domain/usecases/load_question_round_use_case_test.dart`,
  `turn/test/presentation/questions/block_questions_view_test.dart`; `mockoon/Dockerfile`, `.dockerignore`,
  `mockoon/alimentgo_mock.json`, `render.yaml`.
- **Здесь, доки:** `CLAUDE.md`, `README.md`, `docs/{install,git,testing,decisions,open-questions}.md`; ссылки —
  `docs/{architecture,followups,product-spec}.md`.
- **Роли:** `.workflow/roles/{_project,developer,planner,reviewer,mr-reviewer}.md`.
- **Задача:** `.workflow/tasks/AG-0057/{task,01-analysis,02-plan,03-dev-notes}.md`, `docs/spec_links.py`.

## Проверка
- **Деревья импорта** — совпали с `origin/staging` по всем шести путям (шаг 2).
- **Ссылки:** `python3 -I .workflow/tasks/AG-0057/docs/spec_links.py check --side app` → `spec=87, ok=209`,
  проблем 0 (83 переписанных + 4 новых в `install.md`, `git.md`, `README.md`); `check --side spec` (и по
  `../aliment-go-spec-private`, и по `spec/`) → `app_abs=41, inside=293`, проблем 0.
- **`fvm dart run melos run analyze`** (со `spec/`) — зелёный: `dart analyze` «No issues found!», DCL 0 issues
  (предупреждения метрик сложности — прежние, не фатальные), bloc_lint 0 issues, l10n совпадает, кит — чисто.
- **`fvm dart run melos run test`** — exit 1 только из-за известного дрейфа golden `auth` и `ui_kit`:
  - `test:dart` зелёный: `core_contracts` +30, `network` +83, `alimony_core` +225, `contract_test` +42;
  - `test:flutter`: зелёные `case_data` +271, `debug_service` +76, `history` +71, `common_base` +105,
    `app_update` +15, `documents` +120, `profile` +60, `cases` +246, `plan` +447, `navigation` +129, `intake` +823,
    `reference` +90, `tokens` +51, `situation` +122, `submissions` +71, `turn` +247;
  - упали `auth` (+283 −27) и `ui_kit` (+458 −19): все 46 падений — `LocalFileComparator.compare` / `matchesGoldenFile`
    (снимки S1.1–S1.5, S1.4 в `auth`; badges, blocks, buttons, feedback, lists, navigation, submission_card,
    fonts_smoke, theme_section в `ui_kit`). Задача эти модули не трогает — известный дрейф рендеринга, не чинил;
  - корневые тесты приложения цепочка `&&` после падения не запустила — прогнал отдельно `fvm flutter test` в корне:
    +49, зелёные.
  - После сдвига указателя на `3ccd87b` (в спеке поменялся только `spec-repo.md`) повторно: `contract_test` +42,
    `alimony_core` +225, `spec_links.py check --side app` — 0.
- **Без `spec/`** (`git submodule deinit -f spec`, каталог пуст, gitlink остался):
  - `tool/contract_test`: `+0 -4` — `Failed to load` `data_test`, `refs_test`, `schemas_test` и `version_test`
    с `Bad state: сабмодуль `spec/` не инициализирован: `git submodule update --init``;
  - `alimony_core`: `+162 -2` — `calendar_json_sync_test`, `deadline_vectors_test` с тем же текстом;
  - `reference` `+73 -3` (v3, v4, v5), `case_data` `+247 -1`, `plan` `+427 -2`, `turn` `+201 -2` — те же 8 файлов,
    везде тот же текст;
  - `fvm dart run melos run analyze` — зелёный (exit 0, те же счётчики).
  - `git submodule update --init` → `spec` на `fba80d5`; снова зелёные: `contract_test` +42, `alimony_core` +225,
    `reference` +90, `case_data` +271, `plan` +447, `turn` +247.
- **Docker** (`docker build -f mockoon/Dockerfile .`, `GET /api/v1/question-bank` → v5) — **не выполнено**: демон
  не запущен. Проверен только путь файла роута.
- На устройстве: не запускалось — задача без экранов; поведение приложения не меняется (меняются тесты, мок
  и доки). Деплой Mockoon на Render с сабмодулем — шаг владельца (12).
- Харнесс бэкенда: не относится — контракт по содержанию не менялся (`contract/VERSION` 0.2, схемы те же).

## Ревьюверу смотреть особо
- Указатель `spec/` стоит на коммите **ветки задачи** спеки (`tech/AG-0057`). Перед мержем здесь — шаг 13.2:
  после мержа PR спеки `git -C spec fetch && git -C spec checkout origin/staging`, тесты на спеке, коммит
  `[AG-0057] spec: указатель на staging спеки`; проверка `git -C spec merge-base --is-ancestor HEAD origin/staging`.
- `render.yaml` `buildFilter` с путём `spec` без `/**` — реакция Render на сдвиг только указателя проверяется
  деплоем (шаг 12–13.3). Запасной вариант — убрать `buildFilter`.
- `.dockerignore`: исключение `!spec/question_bank/v5.json` теперь на глубине 2 под `*` — механизм тот же, что был
  у `!question_bank/v5.json`, но собранным образом не проверено (Docker не запускался).
- История спеки: `#NN` в сообщениях мержей — PR приложения, GitHub в спеке подсветит их как свои (несуществующие) PR.
  Записано в `spec-repo.md` §7.
- `CLAUDE.md`, «Источник истины»: правило «пути договора в тексте — внутри спеки» вынесено одним абзацем; тексты
  путей в остальном `CLAUDE.md` и `docs/` не переписывались (по плану).

## Известные ограничения / TODO
- **Docker не проверен** — тестировщику или владельцу: `docker build -f mockoon/Dockerfile -t alimentgo-mock:ag-0057 .`,
  `docker run -d --name ag0057-mock -p 3999:10000 alimentgo-mock:ag-0057`,
  `curl -s localhost:3999/api/v1/question-bank | grep '"version"'` → `v5`, затем `docker rm -f ag0057-mock`.
- **Шаги владельца (фаза C):**
  - 11 — push `tech/AG-0057` в `origin` и PR здесь; PR `tech/AG-0057` → `staging` в спеке
    (`https://github.com/navruzaavazova/aliment-go-spec/pull/new/tech/AG-0057`). В `client` — не пушить;
  - 12 — Render: доступ GitHub-приложения к `aliment-go-spec`, Blueprint → `tech/AG-0057`, деплой,
    `/api/v1/question-bank` отдаёт v5;
  - 13 — мерж спеки → указатель на `staging` спеки (13.2, разработчик или владелец) → push → проверка пересборки
    Render на сдвиге только указателя → мерж здесь → Blueprint обратно на `staging`;
  - участники спеки — те же, что у `aliment-go-dev` (§5).
- `.github/workflows/dart.yml` не трогали (B9): `actions/checkout` без `submodules`, тесты на спеке в CI упадут
  с подсказкой — если workflow вообще проходит (это шаблон `dart pub get`/`dart test` на Flutter-проекте).
- Облачная сессия Claude Code сабмодуль не инициализирует (`.claude/hooks/session-start.sh` вне scope) — тесты
  на спеке там упадут с подсказкой.
- Окно заморозки: до мержа на `staging` не должно появиться правок шести путей; перед мержем —
  `git log 0cf4b4c..origin/staging -- contract docs/api docs/backend docs/client rules question_bank` пуст.

## Исправления по ревью (итерация 1)

Режим исправлений без диалога по команде владельца. Исправлены все четыре незначительных замечания `04-review.md`.

- **Тесты на банк вопросов в проверках спеки** (спека). `docs/backend/spec-repo.md` §6 п. 2 — в проверках приложения
  на новом коммите спеки к `contract_test`, векторам и синхронизации календаря добавлены «тесты на банк вопросов
  в `reference`, `case_data`, `plan`, `turn`»; `README.md` спеки, «Как меняется» п. 2 — то же. Теперь совпадает
  с `_project.md` («Спека»), `docs/testing.md` («Тесты на спеке») и D95 п. 5.
- **Папка клона** (здесь). `docs/install.md`, «Клон и сабмодуль спеки» — `git clone --recurse-submodules … aliment-go-dev.git
  aliment-go-private` и строка-комментарий, почему папка такая (соседи ищут приложение по `../aliment-go-private/`).
- **nit, force-push спеки** (здесь). `docs/git.md`, «Репозиторий спеки» — к запрету force-push в `staging` спеки
  и переноса тегов добавлено единственное исключение из риска плана: повторный импорт истории (AG-0057) только
  по явному «да» владельца и пока на спеку никто не ссылается — PR AG-0057 здесь не влит и бэкенд не подключил
  сабмодуль (AG-0058). Строка «Отклонений» про `docs/git.md` выше остаётся в силе, пункт теперь согласован с планом.
- **nit, §7 п. 3 ✅** (спека). `docs/backend/spec-repo.md` §7 п. 3 — пройденные проверки (`analyze`, `test`, прогон
  без `spec/`) отделены от сборки образа и деплоя на Render: те записаны как условие мержа спеки и приложения,
  которое проверяется на ветке задачи до мержа тестированием и шагами владельца. Формулировка верна и до, и после
  мержа, отдельная правка после тестирования не нужна.

**Коммиты.**
- Спека, ветка `tech/AG-0057`: `72916f2` `[AG-0057] spec-repo и README: тесты на банк вопросов в проверках, Render
  и образ — условие мержа`; запушен fast-forward `3ccd87b..72916f2` в `origin` спеки.
- Здесь: `1101eed` `[AG-0057] docs: клон в aliment-go-private, исключение force-push спеки до ссылок на неё; spec:
  указатель на 72916f2` — правки `install.md`, `git.md` и сдвиг указателя `spec/` `3ccd87b` → `72916f2`. Не запушен.

**Проверка.**
- `python3 -I .workflow/tasks/AG-0057/docs/spec_links.py check --side app` → `spec=87, ok=209`, проблем 0;
  `check --side spec` по `../aliment-go-spec-private` и по `spec/` → `app_abs=41, inside=293`, проблем 0.
- `git submodule status` → ` 72916f2… spec (contract-v0.2-5-g72916f2)`, без `-` и `+`.
- `fvm dart test` в `tool/contract_test` на `72916f2` → +42, зелёный. Остальные тесты не гонял: правки только в доках.
- Рабочие копии приложения и спеки чистые.

## Исправления по ревью (итерация 2)

Режим исправлений без диалога по команде владельца. Исправлен nit повторного ревью (итерация 1).

- **Папка клона в README и `CLAUDE.md`** (здесь). `README.md:616` («Запуск») и `CLAUDE.md:145` («Запуск») —
  `git clone --recurse-submodules <url> aliment-go-private`, как в `docs/install.md:64`; комментарии в строках
  прежние, причина выбора папки — только в `install.md`. Другие команды клона вне `.workflow/tasks/` и `spec/`
  (`git grep -n clone`) — только `docs/install.md:64`, уже с папкой. `CLAUDE.md:15` («Клон — `git clone
  --recurse-submodules`») — упоминание флага в тексте со ссылкой на `docs/install.md`, не команда, не трогал.

**Коммиты.** Здесь: `1042024` `[AG-0057] docs: клон в aliment-go-private в README и CLAUDE.md`. Не запушен.
Спека не менялась.

**Проверка.**
- `python3 -I .workflow/tasks/AG-0057/docs/spec_links.py check --side app` → `spec=87, ok=209`, проблем 0, exit 0.
- `git submodule status` → ` 72916f2… spec (contract-v0.2-5-g72916f2)`, без `-` и `+`.
- Тесты не гонял: правка — две строки в блоках кода markdown.
