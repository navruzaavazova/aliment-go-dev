# Заметки разработки — AG-0043

Ветка `feature/AG-0043`, база — `origin/staging` (влит перед началом, `dc00028`). Коммиты по шагам плана:

| Коммит | Шаги плана |
|---|---|
| `9376093` `[AG-0043] contract: facts.blocks и ask_when под банк v3` | 1 |
| `2bb285c` `[AG-0043] правила v2 и банк вопросов v3` | 2, 3, 7 |
| `71d2d79` `[AG-0043] reference, turn: вопросы on_reply не задаются на входе в блок` | 4 |
| `6579955` `[AG-0043] подписи вида отказа по К-29` | 5 |
| `5cd9978` `[AG-0043] mockoon: банк v3, «Когда подавать» 5.35.1` | 6 |
| `2bfe3b8` `[AG-0043] docs: D75, Q77, правила v2 и банк v3 в architecture, install, followups` | 8 |

## Что сделано
- **Контракт (шаг 1)** — `docs/api/openapi.yaml`, на месте по D44, без `contract_version`:
  - `arrest_sale`:
    - `keep_offer_received` → `oneOf [FollowUpAnswer, null]`;
    - новые поля `appraisal_agreed` (q12_5) и `rosim_reply` (q12_6; варианты `docs_missing`, `objective_reasons`, `no_reply`).
  - `koap_5_35_1.liable_last_year` → `YesNoUnknown`.
  - `uk_157`:
    - новые поля `sentenced`, `punishment` (варианты `forced_labor`, `correctional_labor`, `other`), `unpaid_after_sentence`;
    - в описании: q16_1 пишет в `liability.administrative.status`.
  - `admin_claim.last_reply` — новое поле, `oneOf [FollowUpAnswer, null]` (q22_3).
  - `ask_when` — описание значения `on_reply`; `refusal_kind` — описание по К-26; ссылки `rules/v1` → `rules/v2`.
  - Все новые поля — `x-pii: false`.
- **Правила v2 (шаг 2)** — `rules/v2/special_blocks.md`, собраны слоями:
  - шапка: источники и старшинство (18.11 > 16.11 > К и З);
  - [ФОРМАТ];
  - «Цепочка жалоб» (К-15, К-19, К-23);
  - «Сроки» (К-16а, 18.11);
  - ветки «Не возбуждено» и «Окончено» (К-35, К-34);
  - 12 блоков. В каждом:
    - таблица вопросов, полей и кодов;
    - текст К дословно;
    - выдержки З: Расчёт, 5.35.1, иск;
    - «Уточнения клиента»: наш вопрос целиком в цитате → ответ 16.11.
  - В конце — «Сверка текста К с v1».
  - `rules/v1/` не тронут.
- **Банк v3 (шаг 3)** — `question_bank/v3.json`, формат и порядок ключей как в v2:
  - блоки:
    - «Розыск должника»;
    - `no_grounds` у `uk_157`;
    - квитанция об оплате госпошлины в `admin_claim_docs`;
  - вопросы:
    - q12_4 с датой;
    - q12_5 и q12_6 (`on_reply`);
    - q15_2 без даты;
    - q16_1 (`liability.administrative.status`), q16_2 и q16_3 — тексты К, ответы Да/Нет;
    - q16_4…q16_6 (`show_if` q16_4 = `yes` у q16_5 и q16_6);
    - q22_3.
- **Код (шаг 4):**
  - `reference`: `QuestionResponse.askWhen` и `Question.onReply`;
  - `turn`: `LoadQuestionRoundUseCase._block` при входе в блок и в «Пройти заново» убирает вопросы `on_reply`; раунд `need_info` модели показывает их, как прежде.
- **Подписи К-29 (шаг 5):**
  - в ARB новые подписи вида отказа и урезанная подпись «От вида отказа зависит, куда жаловаться.»;
  - `submissionsExitUnmotivated` удалён; у `unmotivated` в «Мои подачи» теперь выход `submissionsExitMotivated` (районный суд, сутки — путь 1 по К-26).
- **Mockoon (шаг 6):**
  - роут `question-bank` → `../question_bank/v3.json`;
  - `req_koap_5_35_1.when_to_submit` — формулировка правил 5.35.1;
  - `Dockerfile` и `.dockerignore` → v3.
- **README (шаг 7)** — `rules/README.md` и `question_bank/README.md`: v2 и v3 — текущие версии, v1 и v2 — история. Ссылка на сайт Росимущества — Q72 (12) → Q76 (4).
- **Документация (шаг 8):**
  - D75;
  - Q72: (5), (6), (9), (10), (15) ✅, (12) → Q76 (4), (13) → AG-0048;
  - новый Q77;
  - `architecture.md` §7.2, §7.4, §7.8;
  - `install.md`;
  - `followups.md` §28, §29, новый §30;
  - `CLAUDE.md`.

## Отклонения от плана
| Пункт плана | Что сделано вместо | Почему |
|---|---|---|
| Шаг 3, q22_3: текст «Укажите дату получения последнего ответа/отказа от пристава», варианты `received` «Ответ получен.» / `no_reply`, подпись «Дата ответа» | Текст вопроса дословно по SPEC (со скобкой). Варианты `yes` «Ответ получен (укажите дату).» / `no` «Ответ не получен — бездействие.», подпись раскрытия «Дата получения ответа» | Решение пользователя: тексты — из SPEC. `yes` / `no` — для единообразия с `FollowUpAnswer.status`, тип которого `yes \| no \| unknown` |
| Шаг 1, `admin_claim.last_reply` «→» (как будто правка поля) | Поле новое: в v2 его не было | Под q22_3 поля в `facts.blocks` не существовало |
| Шаг 3, q12_4: только `follow_up` | Плюс вариант «Да» → «Да, получил(а) — укажите дату.» | Как у остальных вопросов с раскрытием даты, формулировка из К-16 (б). В `question_bank/README.md` помечена как наша |
| Шаг 8, Q72 | Дополнительно закрыт (9) | Ответ К-36 (а) по «Неустойке» снимает вопрос |
| Шаг 4, тесты | Дополнительно тест remote data source: `ask_when` сохраняется в кэше | Иначе после перезапуска из кэша `onReply` терялся бы незаметно |
| — | Галерея кита не тронута: в демо-тексте `SubmissionCard` осталась старая подпись | Код кита вне scope. Демо — в followups §30, вместе с Q77 |

## Ключевые решения
- **`on_reply` фильтруется в use case, не в `QuestionBank.questionsOf()`.** Раунд модели берёт вопросы по id из итога хода, банк должен отдавать их целиком. Фильтр нужен только при входе в блок и в «Пройти заново».
- **q16_1 → `liability.administrative.status`.** Ответ без раскрытия — строка. Merge-patch строкой в объект `liability.administrative` стёр бы `works_served`.
- **Контракт без новой `contract_version`** — набросок `facts.blocks` по D44, прецедент D73 и D74. Отдельный коммит `contract:` всё равно сделан.
- **Сроки.** «1 месяц» по Аресту — шаг без `deadline`, срок текстом шага: в `Deadline.kind` месяцев нет. `kind: months` (контракт + `DeadlineResolver`) — followups §30.

## Сверка текста К с v1 (риск «непомеченные правки»)
Пословный дифф выгрузки docx «коррекции» с `rules/v1`: все изменения по содержанию у клиента выделены жёлтым. Без пометки нашлось только:
- «бл ок» с пробелом в «Неустойке» — опечатка в документе, оставлена как есть (запрет 5);
- наши пометки `(→ id)` из v1 у заголовков «Блок 4 → debt_calc», «Блок 6 (5.35.1) → koap_5_35_1», «Блок 7 (157 УК РФ) → uk_157» — в К их нет, но это наш формат, не текст клиента.

Вопросов клиенту по сверке нет. Тексты всех вопросов v3 сверены с К: расходятся только новые вопросы и принятые клиентом наши формулировки (перечень — `question_bank/README.md`).

**Расхождение с шаблоном ПХ:** в каталоге у `req_koap_5_35_1` «Когда подавать» — «3 и более месяца подряд» (правила 5.35.1), а в шаблоне ПХ — «2+ месяца (желательно 3)». Шаблон не правили (решение пользователя, зона клиента и AG-0049).

## Затронутые файлы
- Материалы: `rules/v2/special_blocks.md` (новый), `rules/README.md`, `question_bank/v3.json` (новый), `question_bank/README.md`
- Контракт: `docs/api/openapi.yaml`
- `modules/reference`:
  - код: `data/dto/question_bank_response.dart` (+ `.g.dart`), `data/mapper/question_bank_mapper.dart`, `domain/entities/question.dart`;
  - тесты: `test/data/dto/question_bank_v3_test.dart` (переименован из `question_bank_v2_test.dart`), `test/data/data_source/question_bank_remote_data_source_test.dart`, `test/data/repository/question_bank_repository_impl_test.dart`, `test/support/question_bank_fixture.dart`
- `modules/turn`:
  - код: `domain/usecases/load_question_round_use_case.dart`;
  - тесты: `test/domain/usecases/load_question_round_use_case_test.dart`, `test/support/block_fixture.dart`
- `packages/common_base/lib/localization/app_ru.arb` + сгенерированная локализация
- `modules/submissions`: `presentation/submission_card_mapper.dart` + тест
- `modules/intake`: тест формы подачи и голден `submission_form_koap.png`
- `modules/navigation`: тесты `submission_flow_test.dart`, `intake_flow_test.dart`
- Только комментарии: `modules/plan/lib/data/service/plan_links_impl.dart`, `modules/alimony_core/lib/domain/fssp_sites.dart`, `modules/alimony_core/lib/models/enums/refusal_kind.dart`
- Mockoon: `mockoon/alimentgo_mock.json`, `mockoon/Dockerfile`, `.dockerignore`
- Документация: `docs/architecture.md`, `docs/install.md`, `docs/followups.md`, `docs/open-questions.md`, `docs/decisions.md`, `CLAUDE.md`

## Проверка
- **`fvm dart run melos run analyze`** — No issues.
- **`fvm dart run melos run test`** — exit 1. Падают только известные модули, ветка их не трогала (`git diff origin/staging..HEAD -- modules/auth modules/ui_kit` пустой); дрейф рендеринга, по договорённости не трогаем:
  - `auth` — 27 голденов, расхождение 0,00–0,22 %;
  - `ui_kit` — 18 голденов и тест «шрифты и иконки поднимаются в тестах».
- **Остальные пакеты зелёные:**
  - чистый Dart: `core_contracts` +30, `network` +83, `alimony_core` +126;
  - Flutter, затронутые задачей: `reference` +59, `turn` +240, `intake` +744, `submissions` +66, `navigation` +123;
  - Flutter, остальные: `plan` +260, `case_data` +230, `cases` +228, `situation` +122, `documents` +119, `common_base` +97, `debug_service` +76, `profile` +60, `history` +54, `tokens` +51, `app_update` +15;
  - приложение (`fvm flutter test` в корне) +49. Запускал отдельно: цепочка melos обрывается на `auth`.
- **Голден `submission_form_koap.png`** перегенерирован: длинная подпись вида отказа на 360 переносится в 2 строки, вёрстка не ломается.
- **Mockoon CLI 9.9.0**, `MOCKOON_BLK_CASES=yes`, `curl`:
  - `GET question-bank` отдаёт v3 («Розыск должника»);
  - каталог — с новым «Когда подавать» у 5.35.1;
  - в `facts` демо-дел `blk-*` нет `liability` и `blocks`, так что старых ответов q15_2, q12_4, q16_1 в прежней форме нет (риск плана не сработал);
  - ходы `blk-*` не менялись.
- **Не проверено — блокеры для тестировщика:**
  - **симулятор** (шаг 9 плана) не прогонялся. Проверить против Mockoon с `FLAVOR=dev`:
    - S7 «Арест» без q12_5 и q12_6;
    - S7 «157 УК»: q16_5 и q16_6 появляются после «Да» на q16_4;
    - S7 «Адм. иск»: q22_3 с датой под «Ответ получен»;
    - заголовок «Розыск должника»;
    - S4.5b у документа 5.35.1 — новые подписи;
    - «Мои подачи»: у постановления строка про районный суд;
    - кэш банка на устройстве с v2 должен обновиться до v3 сам;
  - **Docker-образ** `mockoon/Dockerfile` не собирался: демон Docker не был запущен;
  - **харнесс** не запускался: кода `PromptBuilder` и харнесса ещё нет, ключа модели нет (Q1).

## Ревьюверу смотреть особо
- **`rules/v2/special_blocks.md`** (1565 строк, собран скриптом из выгрузки docx). Проверить:
  - что слои не смешаны: текст К дословно, наше — только [ФОРМАТ], заголовки и наши вопросы в парах;
  - что старшинство 18.11 > 16.11 > К соблюдено в «Сроках».
- **q16_1 в `liability.administrative.status`.** Это поле пишет и S4.6. Ответ блока перезаписывает ответ анкеты — так задумано (D74, поле общее по смыслу).
- **`unmotivated` → выход «районный суд».** Это только путь 1 из двух по К-26, тексты временные до Q77. `inPlan` (`kind != motivated`) не трогали.
- **`yes` / `no` у q22_3 вместо `received` / `no_reply` из плана.** Сверить с описанием `admin_claim.last_reply` в `openapi.yaml`.

## Известные ограничения / TODO
- Тексты подписи S4.5b и выхода «Мои подачи» для постановления по ФЗ-229 — урезанные, ждут Q77.
- `Deadline.kind: months` для «1 месяц» по Аресту — followups §30.
- Демо-текст `SubmissionCard` в галерее кита — со старой подписью (followups §30).
- Моки ходов и планов блоков по правилам v2 — AG-0042, часть 2. Она тоже правит `alimentgo_mock.json` — начинать после мержа AG-0043.
- В [ФОРМАТ] правил v2 вынесены в другие задачи:
  - предупреждение адм. иска «досудебный этап не пройден» (К-10) — AG-0047;
  - `works_served: partial` — AG-0048.
- «Не знаю» в развилке Розыска: исход `null` из приложения недостижим, вопроса клиенту нет (решение пользователя, followups §29).
