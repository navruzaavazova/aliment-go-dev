# Ревью — AG-0057

## Вердикт
**Ок к мержу** после шагов владельца из плана: сборка образа Mockoon и деплой на Render с сабмодулем (шаг 12),
затем мерж спеки и указатель `spec/` на коммит `staging` спеки (шаг 13.2). Импорт истории полный и точный, пути
тестов, мока и Render, ссылки, доки, D95, Q96 и роли сделаны по анализу и плану. Блокирующих и важных замечаний нет,
ниже только мелкие расхождения в доках.

**Условие мержа, не замечание разработчику.** Сейчас указатель `spec/` стоит на `3ccd87b`, это ветка задачи спеки
`tech/AG-0057`, как и должно быть до её мержа. Перед мержем здесь:
- спека смержена;
- указатель переведён на коммит `staging` спеки;
- `git -C spec merge-base --is-ancestor HEAD origin/staging` проходит.

С указателем на ветке задачи PR не мержить: после squash-мержа спеки ветку удалят, и коммит `3ccd87b` останется без ветки.

## Замечания
### Критичные (блокируют)
- нет

### Важные
- нет

### Незначительные
- [x] `spec: docs/backend/spec-repo.md:121` и `spec: README.md:44-46`: в проверках приложения на новом коммите спеки
  нет тестов на банк вопросов. Перечислены только `contract_test`, векторы и календарь. При этом `_project.md:98`,
  `docs/testing.md` («Тесты на спеке») и D95 п. 5 их включают.
  **Сценарий:** задача правит формат `question_bank/v5.json` в спеке. Проверяющий по §6 гоняет только договор.
  Тесты v5 в `reference`, golden `plan_step_mark` и `questions_block_*` падают уже на полном `melos run test`.
  **Исправление:** дописать «тесты на банк вопросов в `reference`, `case_data`, `plan`, `turn`» в §6 п. 2 и в п. 2 README
  спеки. Это коммит в спеке и следом сдвиг указателя.
- [x] `docs/install.md:63`: `git clone --recurse-submodules https://github.com/navruzaavazova/aliment-go-dev.git`
  без папки назначения клонирует в `aliment-go-dev/`. Соседей же ищут по `../aliment-go-private/`: счётчик AG
  и `.workflow` бэкенда (`.workflow/README.md:109`), раскладка папок в `spec-repo.md`.
  **Сценарий:** новый участник клонирует по инструкции, и `/task:new` в бэкенде не находит соседнюю папку.
  **Исправление:** `git clone --recurse-submodules https://github.com/navruzaavazova/aliment-go-dev.git aliment-go-private`.
- [x] nit — `docs/git.md:29-30`: «Force-push в `staging` спеки и перенос тегов запрещены» сформулировано без
  исключения. План («Риски», «Повторный импорт и откат спеки») до шага 13 разрешает повторный импорт с force-push
  по явному «да» владельца. Это пункт сверх плана, и дальше он верен. Предложение — уточнить «после мержа PR
  AG-0057» или оставить как есть, сознательно отказавшись от этого запасного варианта.
- [x] nit — `spec: docs/backend/spec-repo.md:144-147`: §7 п. 3 отмечен ✅, хотя в его проверках сборка образа
  и деплой на Render ещё не сделаны. Хвост «— до мержа» это смягчает. Если тестирование пройдёт до мержа спеки,
  править не нужно.
- [x] nit (повторное ревью, итерация 1) — `README.md:616` и `CLAUDE.md:145`: `git clone --recurse-submodules <url>`
  без папки назначения. Исправление `docs/install.md:64` сюда не перенесено, и три инструкции клона теперь
  расходятся.
  **Сценарий** тот же, что во втором замечании: клон по «Запуску» README с URL из кнопки GitHub попадает
  в `aliment-go-dev/`, и бэкенд не находит соседа по `../aliment-go-private/`. Смягчает строка README:613
  «Подробная инструкция — docs/install.md».
  **Предложение:** `git clone --recurse-submodules <url> aliment-go-private` в обоих местах.

## Что проверено и ок
- **Импорт истории.** Деревья шести путей `staging` спеки (`69f8b39`) побайтно совпадают с `origin/staging` приложения
  (`0cf4b4c` = `staging`): `contract` `b54c01d`, `docs/api` `5ccdca0`, `docs/backend` `8590d64`, `docs/client`
  `eb10fa2`, `rules` `2faac3a`, `question_bank` `9f28d84`.
  - В корне спеки только `contract docs question_bank rules`, в `docs/` — `api backend client`. Файлов 96, ровно
    столько удалено здесь, и все удалённые лежат в шести путях.
  - Коммитов без мержей 102, как в приложении по этим путям. Переименований через границу путей нет.
  - Тег `contract-v0.2` аннотированный, на `69f8b39`, `contract/VERSION` = `0.2`.
  - `ls-remote` спеки: `HEAD` → `staging`, ветки `master` нет, ветки `staging` и `tech/AG-0057` и тег на месте.
  - Окно заморозки: `origin/staging` приложения не сдвинулся с `0cf4b4c`.
- **Дифф спеки `staging..tech/AG-0057`**, 4 коммита:
  - README (раскладка, доступ, поток изменений, ссылки);
  - 35 абсолютных ссылок `blob/staging`;
  - `spec-repo.md`: статус, §4 с таблицей «до/сейчас» (там же тесты банка и `.dockerignore`), §5 с копией у клиента,
    §6, §7 о сделанном, §8;
  - `roadmap.md` B0 п. 2 ✅;
  - `docs/backend/README.md`, `contract/README.md`, `docs/client/README.md`: только ссылки и устаревшая фраза
    «ведёт этот репозиторий», содержание материалов клиента не тронуто.
  - Других фраз про «этот репозиторий» в значении приложения в спеке не осталось.
- **Ссылки.** `python3 -I .workflow/tasks/AG-0057/docs/spec_links.py check --side app`: `spec=87, ok=209`,
  проблем 0. `check --side spec` и по `../aliment-go-spec-private`, и по `spec/`: `app_abs=41, inside=293`, проблем 0.
  Сверх скрипта проверено:
  - абсолютных ссылок на перенесённые пути (`aliment-go-dev/blob/…/contract|docs/api|…`) нет ни здесь, ни в спеке;
  - `href` в HTML на эти пути нет;
  - в `architecture.md`, `followups.md`, `product-spec.md` правки — только цели ссылок.
- **Пути в коде и конфигах.** `git grep` вне `spec/` и `.workflow/tasks/`:
  - чтений `../../question_bank`, `../../contract` и подобных не осталось;
  - в `pubspec`, `analysis_options`, `.claude`, `.github`, `.vscode` перенесённых путей нет;
  - остальное — пути в тексте и doc-комментариях, их по решению анализа не правим.
- **Точки проверки спеки.** `contract_paths.dart`, `contract_files.dart` и 4 копии `spec_files.dart` с потребителями:
  - 2 теста `alimony_core` и 4 файла `contract_test`;
  - 8 тестов в `reference`, `case_data`, `plan`, `turn`, 9 мест чтения, `dart:io` убран;
  - `relative()` считается от корня спеки, поэтому имена тестов и список в `schemas_test` прежние;
  - `version_test` читает `lib/config` от `repoRoot`.
- **Мок и Render.**
  - Путь `../spec/question_bank/v5.json` от `/home/mockoon/data/` даёт `/home/mockoon/spec/question_bank/v5.json`,
    это цель `COPY`.
  - `!spec/question_bank/v5.json` под `*` работает так же, как прежние `!question_bank/v5.json` и `!mockoon/files`.
  - `buildFilter`: `spec` без `/**` — верно, сдвиг указателя в диффе родителя виден как путь `spec`.
  - В роуте не тронуты `disableTemplating` и `label`.
  - `.gitmodules`: https-URL, `branch = staging`. `git ls-files -s spec` — `160000`.
- **Доки.** CLAUDE.md (преамбула «Источника истины», дерево, «Запуск», вводный перечень, `D1–D95`), README.md,
  install.md («Клон и сабмодуль спеки», Render, «Частые проблемы»), git.md, testing.md, D95 и Q96 соответствуют
  анализу и плану.
- **Роли.**
  - `_project.md`: раздел «Спека» безусловный, ветки «`spec/` нет» нет, правило «пути читаются как `spec/…`» стоит
    один раз.
  - В `developer`, `planner`, `reviewer`, `mr-reviewer` условий нет, `analyst` безусловен с самого начала.
  - Отступление по `.workflow/README.md:116` верно: там условие «если договор менялся».
- **Отступления в `03-dev-notes.md`** сверены и обоснованы: 9 мест в 8 файлах вместо 10 в 7, четвёртый коммит спеки,
  `SPEC_ROOT_FILES` в скрипте. Docker не собран — ограничение окружения.
- **Прогоны со `spec/` на `3ccd87b`.**
  - `fvm dart run melos run analyze`: exit 0, `dart analyze` «No issues found!», DCL — 0 issues, кит чистый.
  - `fvm dart test`: `alimony_core` +225, `contract_test` +42.
  - `fvm flutter test`: `reference` +90, `case_data` +271, `plan` +447, `turn` +247. Всё зелёное, счётчики совпадают
    с dev-notes. Полный `melos run test` не гонял: остальные пакеты задача не трогает.
- **Без `spec/`** (`git submodule deinit -f spec`, каталог пуст).
  - `contract_test` +0 −4: три файла не загружаются, `version_test` падает в теле.
  - `alimony_core` +162 −2, `reference` +73 −3, `turn` +201 −2.
  - Везде текст `Bad state: сабмодуль `spec/` не инициализирован: `git submodule update --init``.
  - `fvm dart analyze --fatal-infos .` — без замечаний.
  - Затем `git submodule update --init`: `git submodule status` снова `3ccd87b…` без `-`.
- **Запреты `CLAUDE.md`.** Контракт по содержанию не менялся (`VERSION` 0.2, деревья равны), материалы клиента
  перенесены как есть, ключей и ПДн в диффе нет. Харнесс не нужен: промпт, валидатор и контракт хода не тронуты.

## Тестировщику
- **Docker локально** (не собирался ни разработчиком, ни ревьювером — демон не запущен):
  1. `docker build -f mockoon/Dockerfile -t alimentgo-mock:ag-0057 .`
  2. `docker run -d --name ag0057-mock -p 3999:10000 alimentgo-mock:ag-0057`
  3. `curl -s localhost:3999/api/v1/question-bank` отдаёт `"version": "v5"` и инструкции с `{{…}}` без ошибки
     шаблонизатора.
  4. `docker rm -f ag0057-mock`.
  5. Отдельно: без инициализированного `spec/` сборка должна падать на `COPY` банка.
- **Render (шаги владельца 12–13):**
  - у GitHub-приложения Render есть доступ к `aliment-go-spec`;
  - Blueprint на `tech/AG-0057`, деплой с сабмодулем проходит, `/api/v1/question-bank` отдаёт v5,
    `/api/v1/catalog` живой;
  - после сдвига указателя на `staging` спеки (13.2) пуш, где меняется только `spec`, запускает пересборку — проверка
    `buildFilter`; если не запускает, запасной вариант — убрать `buildFilter`;
  - после мержа Blueprint обратно на `staging`.
- **Свежий клон:**
  - `git clone --recurse-submodules` с доступом к спеке: `analyze` и `test` зелёные (кроме известного дрейфа golden
    `auth`, `ui_kit`);
  - клон без `--recurse-submodules`: `analyze` зелёный, тесты на спеке падают с подсказкой;
  - `git submodule update --remote spec` поднимает указатель на `staging` спеки.
- **Локальный Mockoon Desktop:** открыть `mockoon/alimentgo_mock.json`, `GET /api/v1/question-bank` отдаёт банк
  из `spec/question_bank/v5.json`.
- **Перед мержем:**
  - `git log 0cf4b4c..origin/staging -- contract docs/api docs/backend docs/client rules question_bank` пуст;
  - указатель стоит на коммите `staging` спеки, а `merge-base --is-ancestor` проходит.
- **GitHub (с доступом):** абсолютные ссылки из README спеки и `docs/backend/*` открывают файлы приложения на
  `staging`, в том числе D95 после мержа приложения.

## Вне scope (на будущее)
- `.github/workflows/dart.yml`: `actions/checkout` без `submodules` и токена к спеке, тесты на спеке в CI упадут
  с подсказкой. Это B9.
- `.claude/hooks/session-start.sh` не инициализирует сабмодуль, и в облачной сессии тесты на спеке падают.
  Отдельной задачей, если понадобится.
- `docs/install.md:458`: Blueprint указан на репозиторий `aliment-go-private`, хотя на GitHub это `aliment-go-dev`.
  Так было до задачи.
- `.workflow/README.md:100`, «Два репозитория: приложение и бэкенд»: третий репозиторий (спека, без своего
  `.workflow`) можно упомянуть одной строкой, когда будут править каркас ролей в обоих репозиториях.

## Повторное ревью (итерация 1)

### Вердикт
**Ок к мержу** при том же условии, что и в первом раунде: шаги владельца 12–13 (образ и Render с сабмодулем, мерж
спеки, указатель на коммит `staging` спеки). Все четыре замечания исправлены, правки согласованы между собой. Затронуты
только доки, и ничего не сломалось. Новое — один nit про клон в README и `CLAUDE.md`, он мерж не блокирует.

Условие мержа из вердикта выше остаётся в силе, сменился только SHA. Указатель `spec/` теперь стоит на `72916f2`
вместо `3ccd87b`. Это ветка `tech/AG-0057` спеки, на `origin` спеки она запушена. Пока указатель не переведён
на коммит `staging` спеки и `git -C spec merge-base --is-ancestor HEAD origin/staging` не проходит, PR не мержить.

### Прошлые замечания
1. ✅ **Тесты на банк вопросов в проверках спеки.** В `spec: docs/backend/spec-repo.md:121-122` (§6 п. 2)
   и `spec: README.md:44-47` («Как меняется» п. 2) добавлены «тесты на банк вопросов в `reference`, `case_data`,
   `plan`, `turn`». Список модулей совпадает с `_project.md:98`, `docs/testing.md:30-33`, D95 п. 5
   и `docs/install.md:70-72`.
2. ✅ **Папка клона.** `docs/install.md:63-64`: `… aliment-go-dev.git aliment-go-private` и комментарий с причиной.
   Причина верна: `.workflow/README.md:109` (бэкенд ищет соседа в `../aliment-go-private/`) и
   `spec: docs/backend/spec-repo.md:9` (раскладка папок). В README и `CLAUDE.md` исправление не попало — см. новый nit.
3. ✅ **nit про force-push.** `docs/git.md:29-32`: условия исключения совпадают с риском плана «Повторный импорт
   и откат спеки» (`02-plan.md:198-200`):
   - повторный импорт истории (AG-0057);
   - только по явному «да» владельца;
   - пока PR AG-0057 здесь не влит и бэкенд не подключил сабмодуль (AG-0058).

   В спеке правил про force-push нет ни в README, ни в `spec-repo.md`, так что противоречия нет.
4. ✅ **nit про §7 п. 3.** В `spec: docs/backend/spec-repo.md:145-150` пройденные проверки отделены от сборки образа
   и деплоя на Render. Те названы условием мержа и ссылаются на «Готово, когда» (`:161-165`): блок был ещё до задачи,
   в нём есть «Mockoon на Render собирается». Это согласуется с планом («Здесь не мержим, пока деплой
   на `tech/AG-0057` не прошёл», `02-plan.md:202-203`). Формулировка верна и после мержа.

### Что изменилось с прошлого ревью
- **Здесь.**
  - `1101eed` — `docs/install.md` и `docs/git.md` (+5 −2), указатель `3ccd87b` → `72916f2`.
  - `a01954b` — только `03-dev-notes.md` и отметки в `04-review.md`.
- **Спека `3ccd87b..72916f2`.**
  - Fast-forward, изменены только `README.md` и `docs/backend/spec-repo.md` (+8 −4).
  - `contract/`, `question_bank/`, `rules/`, `docs/api/`, `docs/client/` не тронуты.
  - Состояние `origin` спеки: `staging` = `69f8b39`, тег `contract-v0.2` указывает на `69f8b39`, `tech/AG-0057` = `72916f2`.

### Что перепроверено
- **Скрипт ссылок** `python3 -I .workflow/tasks/AG-0057/docs/spec_links.py`:
  - `check --side app`: `spec=87, ok=209`, проблем 0, exit 0;
  - `check --side spec` по `../aliment-go-spec-private` и по `spec/`: `app_abs=41, inside=293`, проблем 0, exit 0.

  Счётчики те же, что в первом раунде и в dev-notes.
- **Сабмодуль.**
  - `git submodule status` → ` 72916f2… spec (contract-v0.2-5-g72916f2)`, без `-` и `+`.
  - `git ls-tree HEAD spec` → `160000 … 72916f2`.
  - `.gitmodules` не изменился: https, `branch = staging`.
  - Рабочие копии приложения, `spec/` и `../aliment-go-spec-private` чистые.
- **Тесты.** `fvm dart test` в `tool/contract_test` на `72916f2`: +42, зелёный. Остальные тесты не гонял: с прошлого
  ревью и в спеке, и здесь поменялись только по два markdown-файла.
