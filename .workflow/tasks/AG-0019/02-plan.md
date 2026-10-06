# План реализации — AG-0019

## Подход
- **Форма S4.5b и временный выбор документа — отдельные роуты поверх `/intake`.** Стек
  `/intake → picker → form`: picker сам открывает форму и ждёт результат. «Назад» с новой формы
  возвращает в picker (SPEC §2), «Сохранить» снимает оба экрана. В оболочку анкеты (D55) форма
  не встраивается: у неё своя шапка без прогресса и своя липкая кнопка.
- **Форма ничего не сохраняет сама.** На вход — документ каталога и, если это правка, подача.
  На выход — `SubmissionFormResult.saved(Submission)` или `.deleted`. В черновик пишет
  `SubmissionsBloc`. Форма не знает ни анкеты, ни её DI-скоупа, поэтому её можно будет
  переиспользовать для S9.
- **Хранение.** `IntakeDraft.submissions` — `List<Submission>` из `alimony_core`, без отдельного
  черновика: сохраняется только проверенная подача. Добавление, правка и удаление пишутся
  только локально. На сервер список уходит снимком целиком по «К описанию ситуации» (D44, D45).
- **Два вида отказа** зависят от `CatalogItem.category`. Список категорий, которые делят отказ
  на два (`koap_5_35_1`, `uk_157`), — правило в домене `intake`.
- **`ConfirmDialog` берём как есть, тон `error`.** Это два отступления от макета: иконка `error`
  вместо `delete` и кнопка `primaryGlow` вместо `primary` без свечения. Вопрос дизайнеру,
  кит не трогаем.
- **Контракт.** `contract/` ещё нет, поэтому по D44 схема правится в `openapi.yaml`,
  `schema_version` остаётся `1`, решение — D59. Изменение идёт отдельным коммитом (D28).
- Отвергнуто: форма и picker внутри оболочки анкеты — пришлось бы ломать общую шапку
  и панель D55.

Коммиты: `contract:` → `reference` → домен анкеты → экраны и навигация → моки и docs.

## Шаги

**Коммит 1 — `[AG-0019] contract: submissions[].refusal_kind`**
1. `docs/api/openapi.yaml`, `Facts.submissions[].items`: `refusal_kind: [string, null]`,
   enum `unmotivated | motivated | null`, `x-pii: false`, описание «только при
   `response = refusal`, иначе null». Эндпоинты и их `x-status` не меняются.
2. `modules/alimony_core`:
   - `models/enums/refusal_kind.dart`: `RefusalKind { unmotivated, motivated, unknown }`
     с `@JsonValue` и `wireValue` по образцу `SubmissionResponse`;
   - `Submission.refusalKind` (`RefusalKind?`, `unknownEnumValue`) в `props`;
   - экспорт, `fvm dart run melos run gen`.
3. Тесты `alimony_core/test/models` (`enums_test`, `facts_test`): разбор с полем и без него,
   `null`, неизвестное значение превращается в `unknown`.
4. `docs/decisions.md` — D59. Вид отказа хранится в `submissions[].refusal_kind`, а не
   в `bailiff_work.refusals[]`: у `refusals[]` второй писатель (q8_1), и merge-patch
   затирает массив. Признак — по `category`. Плюс правка `docs/architecture.md` §7.

**Коммит 2 — `reference`: `category` у документа каталога**
5. `CatalogItemDto.category: String?`. Nullable, чтобы кэш AG-0015 без поля читался,
   а не стирался: иначе офлайн без кэша выбор документа не откроется. Дальше
   `CatalogItem.category` (`String?`), маппер, `props`. В схеме `/catalog` (`proposed`)
   поле уже есть.
6. Тесты: маппер; чтение старого кэша без `category` в `catalog_repository_impl_test`;
   фикстура `test/support/catalog_fixture.dart` с категориями.

**Коммит 3 — домен анкеты: подачи в черновике и в патче**
7. `IntakeDraft.submissions: List<Submission>` (по умолчанию `[]`), `copyWith`, `props`, `gen`.
   Комментарий «шаг 5 проходится пустым…» в `copyWith` убрать.
8. `domain/usecases/save_submissions_use_case.dart` принимает черновик с новым списком
   и делает только `IntakeDraftRepository.save`. Шаг пройденным не отмечает,
   `IntakeSyncService.sync` не вызывает. Не записалось — `IntakeDraftNotSavedFailure`, как у шага.
9. `domain/submission_rules.dart`:
   - `isRefusalSplit(String? category)` для `{koap_5_35_1, uk_157}`;
   - нормализация при смене документа: с КоАП или УК на обычный — `refusal`,
     `refusalKind = null`; с обычного на КоАП или УК «Отказ» становится невыбранным.
10. `FactsPatchMapper._step`: для пройденного шага
    `IntakeStep.submissions => {'submissions': draft.submissions.map(toJson).toList()}`,
    пустой список тоже.
11. Тесты:
    - `facts_patch_mapper`: пустой список; `refusal_kind`; непройденный шаг ключа не даёт;
    - `save_submissions_use_case`: без sync и без `completedSteps`;
    - правило отказов;
    - разбор черновика из старого JSON без `submissions`.

**Коммит 4 — экраны и навигация**

12. Роутеры в `intake/lib/router/`:
    - S4.5: `Future<SubmissionFormResult?> addSubmission(context)` и
      `Future<SubmissionFormResult?> editSubmission(context, {submission, item})`.
      Это расширение `IntakeFlowRouter` или отдельный `SubmissionsRouter` — как удобнее
      передать роутер телу шага через оболочку;
    - `SubmissionDocumentPickerRouter`: `Future<SubmissionFormResult?> openForm(context, {item})`
      и `finish(context, result)`;
    - `SubmissionFormRouter`: `Future<CatalogItem?> changeDocument(context, {currentId})`
      и `finish(context, result)`.

13. Выбор документа, временный S4.5a (`presentation/document_picker/`):
    - `DocumentPickerBloc` грузит `CatalogRepository.get()`; состояния: загрузка, список, ошибка;
    - ошибка — по образцу ошибки загрузки справочника на S7/S8: `commonNoConnection` или
      `commonSomethingWentWrong` и `commonRetry`;
    - список — плоский, в порядке каталога, `has_template: false` тоже показываем.
      Строки — `SheetOptionRow`, у текущего документа радио отмечено;
    - два режима аргумента: `forNew` (тап открывает форму, результат пробрасывается наверх)
      и `forChange(currentId)` (тап возвращает документ, `pop`);
    - шапка — `ScreenHeader back`, заголовок черновой, в ARB.

14. Форма S4.5b (`presentation/submission_form/`):
    - `SubmissionFormBloc` и `SubmissionForm`: документ, канал, `submittedAt`, `deliveredAt`,
      ответ, `refusalKind`, `responseAt`, ошибки полей;
    - события:
      - смена канала: даты не стираются; с почты на лично дата подачи берётся из даты отправки;
      - смена документа — правило из шага 9;
      - выбор ответа, правка дат, «Сохранить», «Удалить»;
    - валидация по «Сохранить»:
      - тексты SPEC §5, плюс пустая «Дата ответа» и «не выбран вид отказа»;
      - порядок дат: вручение не раньше отправки, ответ не раньше вручения;
      - «не позже сегодня» — через `Clock` анкеты;
      - прокрутка к первой ошибке — `IntakeFieldKeys` и `IntakeBlockError`, ошибка снимается
        при правке, кнопка активна всегда;
    - лично: `submitted_at = delivered_at`;
    - вид:
      - блоки `SectionCaps`: ДОКУМЕНТ / КАК ПОДАВАЛИ / ЧТО ПОЛУЧИЛИ В ОТВЕТ;
      - карточка документа с `TextLink` «Изменить», `SegmentedTabs` Лично · Почтой;
      - `DateField`; почтой — два поля в строку `1fr 1fr`;
      - `InfoBanner info` про Госуслуги;
      - ответы — `SheetOptionRow`; для КоАП и УК — два вида отказа и caption из кадра S4.5b-koap;
      - «Дата ответа» — при ответе, отличном от «нет»;
    - `StickyActionBar` «Сохранить подачу». При правке — ссылка «Удалить подачу» →
      `ConfirmDialog` тона `error`: «Удалить подачу?», текст с названием документа,
      кнопки «Удалить» и «Отмена»;
    - «назад» без сохранения. `reply` и Госуслуг в UI нет.

15. S4.5 (`presentation/submissions/`):
    - `SubmissionsBloc` читает подачи из `IntakeSession.draft`, а названия — из каталога
      (`ensureIds` по подачам). Каталог не загрузился или документа в нём нет —
      `template_id` с пометкой «нет в каталоге»;
    - события: добавить, правка по индексу, результат формы. Результат пишется через
      `SaveSubmissionsUseCase` и обновляет `IntakeSession.draft`: новая подача — в конец,
      правка — на место, удаление;
    - не записалось — тост, как у шагов (`IntakeDraftNotSavedCommand`);
    - вид «список»:
      - подзаголовок, карточка `GlassPanel` со строками;
      - в строке: иконка `description`, название, «Подано лично {дата}» / «Почтой {дата}»,
        `StatusPill`, `chevron_right`; разделитель с отступом 46;
      - под карточкой — `AppButton secondary` «Добавить подачу»;
    - пусто — как сейчас. Подпись кнопки оболочки: `toSituation` или `toSituationEmpty`
      по состоянию.

16. Пилюли — `presentation/submissions/submission_response_label.dart`: подача → подпись и
    `AlgStatusTone`. ОТВЕТА НЕТ · `inProgress`; ОТПИСКА / ОТКАЗ / ОПРЕДЕЛЕНИЕ · `deadEnd`;
    ВЫПОЛНЕНО · `done`; дата — через « · ». Капс делает виджет, строки — в ARB.

17. DI (`intake_di_module.dart`): `SaveSubmissionsUseCase`, `DocumentPickerBloc`,
    `SubmissionFormBloc`, `CatalogRepository` из `reference`; в `pubspec.yaml` модуля добавить
    зависимость `reference`. Форма и picker открывают свой `DiScopeWidget<IntakeDiModule>`
    в `_screen.dart`: скоупы считают ссылки, сессия анкеты одна.

18. Навигация (`modules/navigation`):
    - обёртки `SubmissionDocumentPickerScreenWrapper` и `SubmissionFormScreenWrapper`
      с `@RoutePage()`;
    - роуты в `app_router.dart` без гарда: гость проходит анкету (D51);
    - реализации роутеров: `push<SubmissionFormResult>`, `maybePop(result)`. Для новой подачи
      результат формы снимает и форму, и picker;
    - `gen`; тест в `navigation/test/routes/intake_flow_test.dart`.

19. ARB (`packages/common_base`): тексты SPEC §5–§6 и `docs/sources/s45-list-spec.md` §3.
    Черновые тексты (Q24) — с пометкой в `@description`: пустая «Дата ответа», «выберите вид
    отказа», «нет в каталоге», заголовок picker, заголовок ошибки каталога.

20. Тесты presentation:
    - `blocTest` `SubmissionFormBloc`: каждое правило валидации, смена канала, смена документа
      КоАП ↔ обычный, правка, удаление;
    - `blocTest` `SubmissionsBloc`: добавить в конец, правка, удаление последней → «пусто»,
      ошибка записи, документа нет в каталоге;
    - `blocTest` `DocumentPickerBloc`: загрузка, ошибка, повтор;
    - widget-тесты на каждое состояние;
    - golden-снимки, только светлая тема (D48): S4.5 «список» со всеми пилюлями; форма —
      лично, почтой с ответом, КоАП, правка, ошибки; picker — список и ошибка.

**Коммит 5 — моки и docs**

21. `mockoon/alimentgo_mock.json`: в `/catalog` — документы 53–56 (`docs/sources/sources.md` §2)
    с `category` `koap_5_35_1` / `uk_157`. Id — по конвенции префиксов, только для мока:
    `req_koap_5_35_1`, `complaint_koap_refusal_ruling`, `complaint_fssp_koap`, `req_uk_157`.
    Поднять `version` каталога, чтобы кэш перечитался.
22. Docs:
    - `docs/design-documentation.md`: S4.5 «список», S4.5b, временный S4.5a;
    - `docs/open-questions.md`:
      - клиенту: `reply` и «частично»; коды `category` для всех 76 документов; дата вручения
        почтой; уведомить про `refusal_kind`;
      - дизайнеру: тексты Q24; иконка и свечение диалога удаления;
      - пилюли — Q23;
    - `docs/followups.md`: AG-0020 (каталог), подача без шаблона, S9;
    - `CLAUDE.md`: строка про AG-0019 и D59 в абзаце о сделанном.

## Затрагиваемые модули и файлы
- `docs/api/openapi.yaml`, `docs/decisions.md` (D59), `docs/architecture.md` §7,
  `docs/design-documentation.md`, `docs/open-questions.md`, `docs/followups.md`, `CLAUDE.md`
- `modules/alimony_core`: `models/submission.dart`, `models/enums/refusal_kind.dart` (новый),
  экспорт в `alimony_core.dart`, тесты
- `modules/reference`: `data/dto/catalog_response.dart`, `data/mapper/catalog_mapper.dart`,
  `domain/entities/catalog.dart`, тесты и фикстура
- `modules/intake`:
  - `domain/entities/intake_draft.dart`, `data/mapper/facts_patch_mapper.dart`,
    `domain/usecases/save_submissions_use_case.dart` (новый), `domain/submission_rules.dart` (новый);
  - `presentation/submissions/*`, `presentation/submission_form/*` (новый),
    `presentation/document_picker/*` (новый);
  - `router/*`, `di/intake_di_module.dart`, `pubspec.yaml` (+`reference`), тесты
- `modules/navigation`: `screen_wrappers/*` (2 новых), `routes/app_router.dart`,
  `router_impls/*`, `di/navigation_di_module.dart`, тест маршрутов
- `packages/common_base/lib/localization/app_ru.arb`
- `mockoon/alimentgo_mock.json`

## Вне scope
- Настоящий каталог S4.5a (группы, поиск, «своими словами») — AG-0020.
- Подача без шаблона S4.5b-free (SPEC §7.5): нужна правка контракта и правил.
- Вариант `reply` и «выполнено частично» в UI.
- Отметка подачи из S9 и экран «Мои подачи».
- Запись в `bailiff_work.refusals[]`: его по-прежнему пишет q8_1.
- Новый тон или иконка `ConfirmDialog`, вариант `primary` без свечения.
- Правка шага из S3 (`editBlock`, кнопка «Сохранить», возврат в хаб).
- `Pseudonymizer`, `TurnValidator`, `PromptBuilder`, харнесс: в коде их ещё нет.
  `refusal_kind` помечено `x-pii: false` и попадёт в `compact`, когда они появятся.

## Риски и запасные варианты
- **В каталоге v1 клиента нет `category`**, поэтому на реальных данных два вида отказа
  не включатся. Проверяем на моках, коды запрашиваем у клиента.
- **Стек picker → form и снятие двух экранов разом.** Если `pop` с результатом через два
  уровня окажется хрупким, запасной вариант — один роут-контейнер «подача» с вложенным
  стеком auto_route только для picker ↔ form.
- **70+ документов плоским списком** неудобны, но это живёт до AG-0020.
- **Диалог удаления расходится с макетом** (иконка, свечение) — вопрос дизайнеру, правка кита
  отдельной задачей.
- **Подачи, изменённые после S5,** не уйдут на сервер, пока снова не нажать «К описанию
  ситуации». Так решено в анализе. Если на прогоне это будет мешать — sync
  в `SaveSubmissionsUseCase`, когда шаг уже пройден.

## Критерии готовности
- Чек-листы `docs/SPEC.md` §8 и `docs/sources/s45-list-spec.md` §6 пройдены, кроме пунктов
  вне scope. Вид отказа пишется в `refusal_kind`, а не в `refusals[]`.
- Пустой шаг проходится. Новая подача встаёт в конец списка, строка открывает правку,
  удаление спрашивает подтверждение, удаление последней ведёт в «пусто».
- Лично — одна дата, почтой — две; `delivered_at` заполнен у каждой подачи. Смена канала
  даты не стирает.
- В снимке merge-patch `submissions` уходит целиком только у пройденного шага,
  с `refusal_kind`.
- Офлайн с кэшем каталога picker работает. Без кэша — ошибка с «Повторить». Документ,
  которого нет в каталоге, не теряется.
- `fvm dart run melos run analyze` и `fvm dart run melos run test` зелёные; новые состояния
  покрыты widget- и golden-тестами. Падающие goldens auth не трогаем — известный дрейф.
- На устройстве против Mockoon: S4.5 → picker → форма → S4.5 → S5; документы КоАП и УК;
  правка и удаление; после перезапуска подачи на месте.
