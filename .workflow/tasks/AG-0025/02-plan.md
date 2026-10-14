# План реализации — AG-0025

## Подход
Шаг S4.6 делаем по образцу S4.4, без новой архитектуры и без новых роутов. Таблица вопросов, значения и сценарии — в `01-analysis.md`, здесь они не повторяются.

- **Шапка «из 6»** получается вставкой `IntakeStep.debtor` пятым: номер, прогресс, `next` и `previous` считаются от порядка enum. Черновик хранит шаги по имени, старые черновики читаются.
- **Форма шага — это `DebtorDraft` плюс сырой текст даты.** Каскадный сброс скрытого живёт только в черновике (D47) и в форме не дублируется, в отличие от `EnforcementForm`.
- **Контракт** правим на месте в `openapi.yaml`, без `contract_version` (D44, как в AG-0024), отдельным коммитом `contract:`.
- **Ядро:** enum-ы и модели трёх веток `facts` только с полями шага — по прецеденту AG-0024 и правилу «контракт изменился — правим модели». Читателя у моделей пока нет.
- **Кит не трогаем.** Вопрос — подпись и чипы, как на S4.4; группы — `SectionCaps`; зависимые вопросы — `FollowUpBlock` плоско друг под другом, без вложенности и без анимации; множественный выбор — `ChecklistRow`; ссылка — `TextLink` без иконки.
- **Снятие ответа:** повторное нажатие на выбранный чип снимает ответ. Только на S4.6: там пусто (модель спросит) и «Не знаю» (не спросит) дают разный результат.
- **Ссылки** открывает сервис `IntakeLinks` по образцу `AuthLinks` в `auth`: экран достаёт его из модуля и передаёт виду, неудача молча игнорируется.
- **Макет** `docs/AG-0025 Экраны.dc.html` — версия от 10.10, до ответов клиента. Содержание берём из анализа; из макета — только группы вопросов и вводную строку, как черновые тексты.
- **Возврат на S4.6:** указатель черновика дальше S4.6, а шаг не пройден → анкета открывается на S4.6. Правило действует и для того, кто анкету уже прошёл и открыл её снова; на S5 и S8 никого не гейтим.

Отвергнуто:
- карточка-стекло на каждый вопрос (как в макете) — расходится с уже сделанным S4.4;
- чипы с галочкой для множественного выбора — такого компонента в ките нет;
- дублировать каскады в форме — два места для одного правила D47;
- чинить затирание ответов S7 снимком анкеты — это пересмотр D44, решается отдельно.

## Шаги
0. **Ветка** `feature/AG-0025` от `feature/AG-0024`; если AG-0024 к старту уже в `staging` — от `staging`.
1. **Контракт** — отдельный коммит `[AG-0025] contract: facts — шаг S4.6 «О должнике»`.
   - `docs/api/openapi.yaml`, схема `facts`:
     - `liability.administrative.works_served` + `not_assigned`;
     - `debtor_profile.employment` + `official_and_pension`;
     - новые `debtor_profile.has_property` (`movable | real | both | no | unknown | null`), `spouse_property` (`YesNoUnknown`), `spouse_property_kinds` (`[array, 'null']`, элементы `car | apartment | house | land | dacha`);
     - все `x-pii: false`.
   - `docs/decisions.md`, D64: снять «⏳ К1», дописать строку «Контракт» и решения задачи (таблица «Принятые решения» анализа).
   - `docs/architecture.md` §7.2: снять пометки «AG-0024» у полей S4.6, вписать `official_and_pension` и `spouse_property_kinds`.
2. **Ядро `alimony_core`.**
   - Enum-ы в `models/enums/` по образцу `YesNoUnknown` (`@JsonValue`, `wireValue`, запасное `unknown` для незнакомого значения): `Employment`, `HidingSigns`, `HasProperty`, `WorksServed`, `SpousePropertyKind`, `DocumentOnHand`. Значения — как в схеме; `disabled` у `Employment` остаётся.
   - Модели только с полями шага:
     - `DebtorProfile`: `wanted`, `hidingSigns`, `employment`, `hasProperty`, `newMarriage`, `spouseProperty`, `spousePropertyKinds`, `drivesCar`;
     - `Liability`: `administrative` (`status`, `date`, `worksServed`), `criminal` (`status`);
     - `BailiffWork`: `documentsOnHand` — `List?`: `null` — ответа нет, `[]` — «Ничего нет».
   - `Facts` получает `debtorProfile`, `liability`, `bailiffWork`; комментарий о «потерянных ветках» обновить.
   - Экспорт из `alimony_core.dart`, `build_runner`.
   - Тесты: разбор новых веток, старый JSON без ключей, незнакомое значение enum → `unknown`.
3. **Домен анкеты `intake`.**
   - `domain/entities/intake_step.dart`: `debtor` между `enforcement` и `submissions`; комментарии «из 5» → «из 6».
   - `domain/entities/debtor_draft.dart` (новый, `json_serializable`, `snake`): 13 полей по таблице анализа. Каскады — полным конструктором, без `copyWith` (метрика `cyclomatic-complexity: 15`):
     - `withWanted` — признаки сокрытия остаются только при «нет» и «не знаю»;
     - `withNewMarriage` — не «да» стирает имущество супруги и его виды;
     - `withSpouseProperty` — не «да» стирает виды;
     - `withAdministrative` — не «да» стирает дату, работы и 157 УК.
   - Виды имущества супруги без отметок — `null`. Документы на руках: `null` / `[]` / список; отметка документа снимает «Ничего нет», «Ничего нет» снимает документы.
   - `domain/entities/intake_draft.dart`: секция `debtor` (по умолчанию пустая), `copyWith`, `props`. `resumeStep`: сначала S4.4 без суммы долга (AG-0024), затем «`step` дальше `debtor` и `debtor` не пройден» → `debtor`, иначе `step`.
   - `SaveIntakeStepUseCase` и хранилище не меняются.
4. **Маппер** `data/mapper/facts_patch_mapper.dart`: ветка `IntakeStep.debtor` → `_debtor`.
   - `debtor_profile`: `wanted`, `hiding_signs`, `employment`, `has_property`, `new_marriage`, `spouse_property`, `spouse_property_kinds`, `drives_car`.
   - `liability.administrative`: `status`, `date`, `works_served`; `liability.criminal`: `status`.
   - `bailiff_work.documents_on_hand`.
   - Пустое и скрытое — `null`, «Ничего нет» — `[]`. Остальные ключи этих веток патч не трогает.
5. **Общие части шага** — `presentation/shared/`, `domain/services/`, `data/service/`.
   - `_Question` из `enforcement_view.dart` вынести в `shared/intake_question.dart`, S4.4 перевести на него.
   - `shared/intake_choice_chips.dart`: необязательный `onCleared` — нажатие на выбранный чип зовёт его вместо `onSelected`. S4.4 его не передаёт, поведение там прежнее.
   - `IntakeLinks`: интерфейс `domain/services/intake_links.dart` (`openWantedRegistry`, `openFsspDatabase`), реализация `data/service/intake_links_impl.dart` поверх `AppUrlLauncher`. Адреса константами: `https://fssp.gov.ru/iss/ip_search` и `https://fssp.gov.ru/iss/ip`.
6. **Экран S4.6** — `presentation/debtor/` (новый).
   - `debtor_form.dart`: `DebtorField { administrativeDate }`; `DebtorForm implements IntakeStepForm<DebtorField>` — ответы (`DebtorDraft`) и текст даты. Геттеры видимости `showsHidingSigns`, `showsSpouseProperty`, `showsSpouseKinds`, `showsAdministrativeDetails`. `validate` — только дата при 5.35.1 «да»: `IntakeInput.dateError`, существующие `dateInvalid` и `dateInFuture`. `fromDraft`, `applyTo`.
   - `bloc/debtor_bloc.dart`, `bloc/debtor_event.dart`: событие на вопрос (`null` — ответ снят), переключение вида имущества супруги, переключение документа, «Ничего нет», текст даты, «Дальше». Цикл «правка → `_session.keep` → Дальше → ошибки или `IntakeStepSaver.save`» — как в `EnforcementBloc`. Обработчик событий разделить, чтобы уложиться в метрику.
   - `debtor_view.dart`, `debtor_screen.dart` — каркас как у `WritView`: `IntakeStepChromeReporter`, `IntakeStepBody`, `IntakeFieldKeys`, `handleIntakeStepCommand`. Порядок на экране:
     - вводная строка;
     - «Розыск» — вопрос 1, `TextLink` «Проверить в реестре розыска», 1.1;
     - «Работа и имущество» — 2 (семь чипов, одиночный выбор) и 3;
     - «Семья и транспорт» — 4, 4.1, 4.2 (`ChecklistRow` × 5 с подписью «Можно выбрать несколько») и 5;
     - «Ответственность» — 6, 6.1 (`DateField`, ключ для прокрутки к ошибке), 6.2 и 7;
     - «Документы» — 8: `ChecklistRow` × 5 и «Ничего нет» последней строкой.
   - Контроллер даты очищается вместе со скрытием ветки (как `_selectKind` в `WritView`).
7. **Оболочка, S4.4, DI.**
   - `presentation/flow/intake_step_title.dart`: заголовок «О должнике».
   - `presentation/flow/intake_flow_view.dart`: `DebtorScreen` в `_StepBody`; комментарии «из 5», «S4.1–S4.5» в оболочке, блоке потока и общих частях поправить.
   - `presentation/enforcement/enforcement_view.dart`, `enforcement_screen.dart`: `TextLink` «Проверить в базе ФССП» под вопросом «Проверяли на сайте ФССП?», сервис ссылок — через экран.
   - `di/intake_di_module.dart`: `IntakeLinks`, `DebtorBloc`. `intake.dart` — экспорт при необходимости.
   - `modules/navigation`: роутов и роутеров не добавляем.
8. **Строки** — `packages/common_base/lib/localization/app_ru.arb`, около 40 ключей `intakeDebtor*`, регенерация локализации.
   - Вопросы и варианты ответов — дословно из таблицы анализа (формулировки клиента).
   - Черновые, в описании «Черновик, ⏳ Q55»: заголовки групп, вводная «Всё необязательно. Что не знаете — пропустите, уточним позже.», «Какое?», «Можно выбрать несколько», подписи двух ссылок, «Работает официально и получает пенсию», «Ничего нет».
   - «Да / Нет / Не знаю» — существующие `intakeAnswer*`. Описание `intakeEnforcementFsspQuestion` поправить: ссылка теперь есть.
9. **Тесты.**
   - `alimony_core` — шаг 2.
   - `intake`:
     - `intake_step_test`, `intake_draft_test`: шесть шагов; `resumeStep` — возврат на S4.6, порядок двух возвратов, пройденный S4.6 не возвращает;
     - `step_drafts_test`: каскады `DebtorDraft`, документы и «Ничего нет», старый JSON без `debtor`;
     - `facts_patch_mapper_test`: ключи шага, скрытое — `null`, `[]`, непройденный шаг ключей не даёт;
     - `debtor_form_test`, `debtor_bloc_test`, `debtor_view_test`: раскрытие и сброс веток, снятие ответа повторным нажатием, «Ничего нет», пустой шаг проходит, дата в будущем блокирует и прокручивает, ссылка зовёт `IntakeLinks`;
     - `enforcement_view_test`: ссылка на базу ФССП;
     - `intake_flow_bloc_test`, `intake_flow_screen_test`: S4.4 → S4.6 → S4.5 и обратно;
     - во всех тестах шагов «шаг N из 5» → «из 6».
   - `intake/test/support`: `pumpDebtor` в `intake_harness.dart`, подмена `IntakeLinks` в `intake_test_module.dart`.
   - `navigation`: `intake_flow_test.dart`, `pump_navigation.dart` — «из 6», фикстуры черновиков с пройденным `debtor`, переход с S4.4 на S4.6, новый тест возврата старого черновика на S4.6.
   - Снимки (светлая тема, D48): новые S4.6 — пусто, всё раскрыто (высокая поверхность), ошибка даты. 16 снимков шагов S4.1–S4.5 переснять осознанно: в них шапка с номером шага и прогрессом.
10. **Документы.**
    - `docs/decisions.md`, D64 — итог разработки (возврат на S4.6, снятие ответа, ссылки).
    - `docs/architecture.md` §7.4 — группа 1 задаётся в S4.6, имущество супруги с видами.
    - `docs/design-documentation.md` — правило границы, строки S4 («из 6»), S4.4 (ссылка), S4.6.
    - `docs/open-questions.md`:
      - Q55 — закрыть (1), (4), (9), (13), (14), (16); дописать: подтвердить трактовку К4 и черновые варианты и тексты S4.6;
      - новый вопрос — снимок анкеты стирает ответы S7 по полям, оставленным пустыми в анкете;
      - новый вопрос бэкенду — подтвердить новые поля и значения `facts`;
      - новый вопрос — экран «Блоки» от клиента;
      - К2 — в Q44, К3 (ГУФССП во всех документах) — пометкой для AG-0026.
    - `docs/followups.md`, новый раздел «S4.6: что отложено в AG-0025»: анимация раскрытия на S4.4 и S4.6, ссылка с иконкой, сверка шага с дизайнером, мок S7 (AG-0027), ответы клиента 5–8, 10–12 (AG-0026, AG-0027).
    - `CLAUDE.md`: AG-0025 в перечне сделанного, `intake` — S4.1–S4.6, диапазон Q.
11. **Проверка.** `fvm dart run melos run analyze` и `fvm dart run melos run test`; прогон на устройстве против Mockoon.

## Затрагиваемые модули и файлы
- Документы: `docs/api/openapi.yaml`, `docs/decisions.md`, `docs/architecture.md`, `docs/design-documentation.md`, `docs/open-questions.md`, `docs/followups.md`, `CLAUDE.md`
- `modules/alimony_core`: шесть enum-ов в `models/enums/`, `models/debtor_profile.dart`, `models/liability.dart`, `models/bailiff_work.dart` (новые), `models/facts.dart`, `alimony_core.dart`, тесты
- `modules/intake`:
  - `domain/entities/intake_step.dart`, `intake_draft.dart`, `debtor_draft.dart` (новый)
  - `domain/services/intake_links.dart`, `data/service/intake_links_impl.dart` (новые)
  - `data/mapper/facts_patch_mapper.dart`
  - `presentation/debtor/*` (новый)
  - `presentation/shared/intake_question.dart` (новый), `intake_choice_chips.dart`
  - `presentation/flow/intake_step_title.dart`, `intake_flow_view.dart`
  - `presentation/enforcement/enforcement_view.dart`, `enforcement_screen.dart`
  - `di/intake_di_module.dart`, `intake.dart`
  - тесты, `test/support/*`, снимки
- `modules/navigation`: только тесты — `test/routes/intake_flow_test.dart`, `test/support/pump_navigation.dart`
- `packages/common_base`: `lib/localization/app_ru.arb` и сгенерированная локализация

## Вне scope
- S4.5b, S9 и ФИО супруги — AG-0026; `QuestionCard`, мок S7 и новые вопросы банка — AG-0027.
- Изменения кита: анимация раскрытия, иконка у ссылки, чип с галочкой.
- Починка затирания ответов S7 снимком анкеты.
- Mockoon (эндпоинты не меняются), банк вопросов, `contract/`.
- Модель: `Pseudonymizer`, `TurnValidator`, `PromptBuilder` ещё нет — в модель из этой задачи ничего не уходит, харнесс не запускается. Новые поля `x-pii: false` и уйдут в модель, когда появится ядро хода.
- К2 (обязательность региона, «район»), К3 (ГУФССП), экран «Блоки».

## Риски и запасные варианты
- **Снимок анкеты стирает ответы S7.** Поле, оставленное пустым на S4.6 и отвеченное на S7, сотрётся при следующем сохранении любого шага анкеты: пустое уходит `null`, merge-patch удаляет ключ. Для S4.4 так уже есть, S4.6 делает это массовым. В задаче не чиним — вопрос в `open-questions.md`.
- **Клиент не примет трактовку К4 или черновые варианты** → правка шага и вторая запись `contract:`. Значения собраны в enum и меняются в одном месте.
- **Метрика `cyclomatic-complexity: 15`**: у блока около 16 событий, у черновика 13 полей. Обработчик делим, `copyWith` не пишем.
- **Базовые снимки `enforcement` могут уже расходиться** — в тестах лежит папка `failures/`. До пересъёмки прогнать тесты и зафиксировать исходное состояние в заметках. Goldens `auth` и `ui_kit` не трогаем.
- **Дизайнер после сверки поменяет вёрстку** (карточки, вложенность, чипы вместо строк). Вопрос и раскрытие — общие виджеты, правка локальная.
- **AG-0024 изменится на ревью** → ребейз ветки.
- **Модель спросит q6_4 (157 УК) при 5.35.1 «нет»**: поле `null`, защищают только правила клиента — отмечено в анализе.
- **У `spouse_property`, `spouse_property_kinds` нет вопроса в банке**: пустое после анкеты модель не уточнит.

## Критерии готовности
- Шапка «Анкета · шаг N из 6» на всех шагах, прогресс 1/6…6/6; порядок S4.4 → S4.6 → S4.5, «Назад» зеркально, введённое не теряется.
- S4.6:
  - все ветки раскрываются и сбрасываются по таблице и сценариям анализа;
  - повторное нажатие на выбранный чип снимает ответ;
  - «Ничего нет» и документы взаимно исключают друг друга;
  - «Дальше» проходит на пустом шаге, дата постановления в будущем его блокирует и прокручивает к полю.
- Патч фактов содержит все поля шага: пустое и скрытое — `null`, «не знаю» — `unknown`, «Ничего нет» — `[]`; непройденный шаг ключей не даёт.
- Черновик, остановившийся на S4.5 без пройденного S4.6, открывается на S4.6; без суммы долга — сначала на S4.4. Старые черновики и дела без новых полей открываются без ошибок.
- «Проверить в реестре розыска» (S4.6) и «Проверить в базе ФССП» (S4.4) открывают внешний браузер.
- Новые строки только в ARB, черновые помечены «Черновик, ⏳ Q55»; `check_ui_kit` чист.
- Тесты шага 9 и ядра зелёные, новые снимки сняты, старые пересняты осознанно.
- `fvm dart run melos run analyze` и `fvm dart run melos run test` зелёные (известный дрейф goldens `auth` и `ui_kit` — не наш).
- Контракт — отдельный коммит `contract:`; D64, `openapi.yaml`, `architecture.md`, `design-documentation.md`, `open-questions.md`, `followups.md`, `CLAUDE.md` обновлены.
- На устройстве против Mockoon: пройти шаг целиком и пустым; переключить каждую ветку туда и обратно — скрытое не возвращается; проверить патч в инспекторе; открыть обе ссылки; проверить возврат старого черновика на S4.6.
