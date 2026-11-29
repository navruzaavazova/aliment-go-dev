# Заметки разработки — AG-0053

## Что сделано
- **Шаг 1.** Ветка `feature/AG-0053` от `origin/staging`. AG-0052 уже влит (PR #44), зависимость по моку снята.
- **Шаги 2–5, мок** (`951c075`). Одноразовый скрипт в scratchpad, в git его нет. Круговой проход
  `json.load`/`json.dump(indent=2, ensure_ascii=False)` совпадает с файлом байт в байт. Счётчики:
  - 27 `deadline.value` и 223 `deadline_total` 16 → 13;
  - `elapsed` 14 → 12 и 16 → 13 (по 4);
  - 24 статичных `due_at` на 3 рабочих дня раньше;
  - 92 `days=22` → `days=19`;
  - 4 `response_term` каталога;
  - 8 тел «Срок контроля — 16 рабочих дней» → `""`;
  - «По линии ФССП — 13…» (1) и тело ожидания 5.35.1 по логике клиента (2);
  - заголовок «Подайте пакет документов по розыску» — обе ветки, план и ход (4);
  - судебный контроль — заголовок и условие (6 тел);
  - подписи и описания маршрутов «16 р.д.» (5);
  - 27 шагов «Дождитесь ответа на жалобу» в 9 телах с цепочками (`/plan` и ходы «Розыска» ×2, «Контроля»,
    «Расчёта», ход «Расчёта» без переезда).

  Число `{{` до и после — 9037.
- **Шаг 7, правила** (`b9cedfb`). Слой «Замечания 24.11» в `rules/v2/special_blocks.md`:
  - источник и старшинство, правило «⏳ Qn — до ответа прежнее правило»;
  - [ФОРМАТ]: срок ответа 13 и правило «срок в теле не повторяется»;
  - цепочка жалоб — `wait` после уровня;
  - «Сроки» — правило 13 и глобальное замечание с резюме дословно;
  - шесть блоков — замечания дословно и «Как читаем».

  Docx — в `docs/client/`, строки в `docs/client/README.md` и `rules/README.md`.
- **Шаг 8, доки** (`32ebf9c`, `eaaef53`):
  - D86, Q85–Q95, Q72 (17);
  - architecture §6 и пример плана, product-spec (критерий 7, глоссарий);
  - design.md, design-documentation (S2);
  - install.md, CLAUDE.md;
  - пример `response_term` в `openapi.yaml`.
- **Шаг 9, приложение** (`29ecf6a`, `eaaef53`):
  - ARB `planSubmitHint` и описания ключей сроков, `melos run l10n`;
  - галерея кита (5 секций);
  - комментарии: `step_condition.dart`, `document_passport.dart`, `catalog.dart`, `metric_strip.dart`,
    `submission_card.dart`;
  - 10 golden S8 с подсказкой о подаче.

## Отклонения от плана
| Пункт плана | Что сделано вместо | Почему |
|---|---|---|
| Шаг 8: правка `docs/design/plan/SPEC.md`, `docs/design/intake/SPEC.md` | Пакеты не тронуты. В таблице пакетов `docs/design/README.md` у `plan/` и `intake/` — пометка «16 рабочих дней в пакете — прежнее правило, D86» | По `docs/design/README.md` пакеты — побайтные копии дизайнера, правки приходят новой версией пакета (так же сделано в D85) |
| Шаг 1: rebase на AG-0052 перед PR | Не нужен | AG-0052 уже в `staging` |
| — | `steps_count` в ленте S10 у четырёх дел (`blk-debt-calc` 7 → 10, `blk-search-wanted` и `blk-search-hiding` 6 → 9, `blk-punishment-control` 6 → 9) | Нашёлся поиском ссылок на номер шага: «План составлен · N шагов» разошёлся бы с планом |
| — | Попутно в тех же строках: шапка `decisions.md` D1–D84 → D1–D86, в `rules/README.md` банк v3 → v4 | Устаревшее в строках, которые всё равно правились |
| Шаг 10: «16» только в разрешённых местах | Ещё оставлены: `docs/design/tokens.json` (файл дизайнера), формулировки уже отправленных вопросов Q75, Q84 (3), (7), исторические D (стр. 1375) | Это записи и чужие файлы, а не действующее правило |

## Ключевые решения
- **Шаг ожидания после жалобы:**
  - `condition: null` — иначе шаг стал бы веткой `isPendingBranch` с «Пришёл ответ» на ту же жалобу, а эта
    кнопка уже есть у следующего уровня;
  - `phase` — как у жалобы;
  - `submission_template_id` — жалоба ФССП предыдущего шага (у шагов с прокуратурой и Минюстом — УФССП и ФССП
    России, не они);
  - `depends_on_step` следующих шагов пересчитан по карте «старый n → новый n».

  Логику S8 не задевает: ожидание с неподанной жалобой даты не получает, поэтому `_waitExpired` и подпись раздела
  считаются как раньше.
- **`days=19`** — 13 рабочих дней при вручении в ср–пт (пн–вт — 17). У прежних `days=22` подход тот же: дата
  приближённая, точную на S8 считает `DeadlineResolver`. Оговорка — в `docs/install.md`.
- **«По линии ФССП — 13 рабочих дней с вручения»** у ожидания «Не возбуждено, срок истёк» оставлен с 13: текст
  объясняет, что срок есть только у ФССП, а не дублирует бейдж.
- **Статичные даты:** вручена 18.09 → ответ до 07.10 — ровно 13 рабочих дней, «12 из 13».

## Затронутые файлы
- `mockoon/alimentgo_mock.json`
- `rules/v2/special_blocks.md`, `rules/README.md`, `docs/client/README.md`,
  `docs/client/замечания спец блоки 24.11.2026.docx`
- `docs/decisions.md`, `docs/open-questions.md`, `docs/architecture.md`, `docs/product-spec.md`, `docs/design.md`,
  `docs/design-documentation.md`, `docs/design/README.md`, `docs/install.md`, `docs/api/openapi.yaml`, `CLAUDE.md`
- `packages/common_base/lib/localization/app_ru.arb` + сгенерированная локализация
- `modules/ui_kit/lib/gallery/sections/{submission_cards,patterns,blocks,theme,cases}_section.dart`,
  `modules/ui_kit/lib/cards/{metric_strip,submission_card}.dart`
- `modules/alimony_core/lib/models/plan/step_condition.dart`,
  `modules/documents/lib/domain/entities/document_passport.dart`,
  `modules/reference/lib/domain/entities/catalog.dart` (комментарии)
- `modules/plan/test/presentation/goldens/plan_{ready,stale,archive,closed,downloading_all,downloading_document,admin_claim,sections,sections_archive,sections_overdue}.png`
- `modules/ui_kit/test/patterns/goldens/{cases,patterns_light,patterns_dark,patterns_large_text}.png`

## Проверка
- analyze: `fvm dart run melos run analyze` → exit 0, `No issues found`, dcl `0 issues found`.
- test: `fvm dart run melos run test` — все пакеты зелёные с прежними счётчиками (plan +405, intake +823, cases
  +243, documents +120, alimony_core +146…), кроме дрейфа: `auth` +283 −27 и `ui_kit` +452 −19 — те же тесты,
  что в базовой линии до правок (сверено списком). Корневое приложение `fvm flutter test` — +49, зелёное.
- Golden кита: `cases_golden_test` и `patterns_golden_test` рисуют секции галереи — после правки подписей («5 из 13»,
  «13 раб. дней с вручения») упали 4 снимка, в базовой линии зелёные (не дрейф). Диф — одна строка текста и полоса
  прогресса у `cases` (`isolatedDiff`). Перегенерированы по явному разрешению пользователя: `cases.png`,
  `patterns_{light,dark,large_text}.png`. Дрейфующие снимки (`blocks_*`, `theme_*` и др.) не тронуты, хотя их секции
  тоже правились — там остаётся прежний дрейф.
- Мок вживую: `@mockoon/cli@9.9.0` локально, порт 5199, `MOCKOON_BLK_CASES=yes`. Проверено:
  - `GET cases/{blk-search-wanted,blk-search-hiding,blk-debt-calc,blk-punishment-control,blk-admin-claim}/plan` —
    шаги, сроки 13, `depends_on_step`, пустые тела;
  - `GET catalog` — `response_term` «13 рабочих дней» ×4;
  - `GET cases/{любой}` — треки `waiting 13/12 07.10`, `overdue 13/13 08.09`, `in_transit 13`;
  - `GET cases/blk-search-wanted` — 4 трека `13/3 03.12`;
  - список дел — 13.

  Скриптом: 72 тела со `steps` парсятся, нумерация подряд, все `depends_on_step` указывают на существующие шаги,
  после каждой жалобы ФССП в 9 цепочках — `wait` 13; `deadline` 16, `days=22`, «16 р.д.» в моке не осталось.
- На устройстве: **не прогонялось** — устройства в сессии нет. Тестировщику (`FLAVOR=dev`, мок локально или Render
  после мержа):
  - S8 дел `blk-search-wanted`, `blk-debt-calc`, `blk-punishment-control`, `blk-admin-claim` — шаги ожидания между
    уровнями, «ОТВЕТ ДО» после отметки жалобы, подсказка «13 рабочих дней»;
  - «Мои подачи» и S2 — «12 из 13», «13 из 13»;
  - S9 — бейдж «13 рабочих дней»;
  - S10 `blk-*` — «N шагов».
- Харнесс: не нужен — промпт, валидатор и контракт хода не менялись.

## Ревьюверу смотреть особо
- Вставка шагов в цепочки (`mockoon/alimentgo_mock.json`, 9 тел): `phase`, `submission_template_id`, перенумерация
  и `depends_on_step` — особенно «Контроль», где первая жалоба зависит от шага 1, а не от предыдущего.
- Слой правил: цитаты дословны (сверены с выгрузкой docx); «Как читаем» не додумывает юридическую логику — открытое
  отдано в ⏳ Q85–Q95.
- 157 УК и «Арест» временно показывают 13 — осознанно, по анализу (D86).
- Golden: 10 снимков S8 с подсказкой о подаче и 4 снимка галереи кита — диф только в цифре срока (`maskedDiff`, `isolatedDiff`).

## Известные ограничения / TODO
- Даты треков в моке приближённые (календарные дни), с S8 могут расходиться на 1–2 дня.
- Сроки 157 УК по УПК, опросник «Ареста», Путь Б 5.35.1, «Восстановление срока» — AG-0054 по ответам на Q86–Q95.
- Ответ клиента «нет» на Q85 — откатить сроки заявлений и запросов в моке и поправить D86.
