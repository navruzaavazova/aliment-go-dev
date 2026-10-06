# План реализации — AG-0020

## Подход
Меняем только экран выбора документа подачи (`DocumentPickerScreen`) и комментарии его роутеров; форма S4.5b
и список S4.5 не трогаются (`docs/followups.md` §15). Группы приходят в `/catalog` (`openapi.yaml`, `proposed` —
правка аналитика уже в рабочем дереве), `contract_version` не меняется.

- **`reference`:** `Catalog.groups` nullable (`null` — кэш старого формата, как `category` в AG-0019) и флаг
  `requireGroups` в `CatalogRepository.get`: кэш без групп для такого запроса — неполный, как нехватка `ensureIds`.
  Отдельный `getGrouped()` отвергнут — дублировал бы логику свежести и фолбэка.
- **Группировка и поиск** — чистый класс `CatalogSections` в `intake/domain`, покрыт unit-тестами; блок только
  грузит и пересчитывает видимые секции по `QueryChanged` синхронно (≈70 строк, debounce не нужен).
- **Прокрутка к текущему** — список строится целиком (`SingleChildScrollView` + `Column`), `GlobalKey` на первой
  отмеченной строке, `Scrollable.ensureVisible` после первого кадра. Без новых зависимостей
  (`scrollable_positioned_list` отвергнут).
- **Имена** `DocumentPicker*` и оба роутера сохраняются — переименование раздуло бы навигацию без пользы.
- **Кит:** нового `SearchField` в ките нет — добавляем. `EmptyState` получает необязательные `text`/действие;
  правило 14 `docs/design.md` получает исключение: пустой поиск при видимом поле поиска (поле и есть выход). Решение — в D60.
- **Мок:** названия документов, которых клиент не дал, — синтетические с пометкой «(мок)», чтобы не выглядели
  данными клиента.

## Шаги
1. **`modules/reference` — группы в каталоге.**
   - `domain/entities/catalog.dart`: `CatalogGroup {code, title, templateIds}` (Equatable, unmodifiable), поле
     `List<CatalogGroup>? groups` в `Catalog`, в `props`.
   - `data/dto/catalog_response.dart`: `CatalogGroupDto` (`fieldRename: snake`), `List<CatalogGroupDto>? groups`
     (nullable — комментарий: кэш до AG-0020 должен читаться, а не стираться); перегенерировать `.g.dart`.
   - `data/mapper/catalog_mapper.dart`: маппинг групп.
   - `CatalogRepository.get({Set<String> ensureIds = const {}, bool requireGroups = false})`; в `CatalogRepositoryImpl`
     `isComplete` учитывает `!requireGroups || cached.groups != null`; при `AppFailure` без полного кэша — `rethrow`.
   - Тесты: `catalog_repository_impl_test.dart` — старый кэш + `requireGroups` → сеть; старый кэш без сети → ошибка;
     `requireGroups: false` на старом кэше — как раньше; `catalog_remote_data_source_test.dart` — разбор с `groups`
     и без. Обновить `test/support/catalog_fixture.dart`, `modules/navigation/test/support/fake_catalog.dart`.
2. **`modules/intake/domain`.**
   - `LoadCatalogUseCase`: параметр-рекорд `({Set<String> ensureIds, bool requireGroups})`; вызовы S4.5
     (`submissions`, `submission_form`) — `requireGroups: false`, поведение не меняется.
   - Новый `domain/catalog_sections.dart` — чистый Dart:
     - `CatalogSections.from(Catalog)`: секции `(title, items)` в порядке `groups`/`template_ids`; id вне `items`
       пропускается; `groups == null` не сюда — это ошибка загрузки выше;
     - `count` — уникальные `template_id` во всех группах;
     - `filter(String query)`: trim, без регистра, «ё» = «е», подстрока в `title`; пустые секции скрыты; дубль —
       только в первой по порядку секции; пустой запрос — все секции, дубли во всех.
   - Unit-тесты на каждое правило (порядок, id вне `items`, документ вне групп не в `count`, «ё», регистр, дубль
     в поиске и без поиска, пустой результат).
3. **`modules/ui_kit`.**
   - `inputs/search_field.dart` — `SearchField` по Olamiz DS без иконки фильтра: высота 48, `AlgIcons.search` слева,
     крестик «очистить» (`AlgIcons.close`) при непустом тексте, на `FieldDecoration`, кегль 16, `controller`,
     `hint`, `onChanged`; тач-зона крестика ≥ 48. Экспорт в `ui_kit.dart`.
   - `feedback/empty_state.dart`: `text`, `actionLabel`, `onAction` — необязательные; `actionLabel` и `onAction`
     задаются вместе (assert); обновить doc-комментарий («действие обязательно» → с исключением D60).
   - Галерея: `inputs_section.dart` (пустой, с текстом, в фокусе), `feedback_section.dart` (`EmptyState` только
     с заголовком). Golden-снимки в `modules/ui_kit/test/inputs` и `test/feedback`.
4. **`modules/intake/presentation/document_picker` — экран S4.5a.**
   - Блок: загрузка с `requireGroups: true`; состояние `status`, `sections` (`CatalogSections`), `query`,
     `visibleSections`, `count`; событие `DocumentPickerQueryChangedEvent`. Ошибки — как сейчас
     (`NoConnectionFailure` → `offline`, остальное → `failed`).
   - Вид: `ScreenHeader` «Какой документ» · «Каталог · N документов» (plural); `SearchField` «Название документа»
     вне прокрутки; список — `SingleChildScrollView` + `Column`: `SectionCaps(title)` + `SheetOptionRow`
     (`selected: id == currentId` — во всех группах дубля); `GlobalKey` на первой отмеченной строке,
     `ensureVisible` один раз после первого кадра (только при `currentId`, при поиске не повторять); пустой поиск —
     `EmptyState(illustration: search, title: «Ничего не нашли»)`; загрузка/ошибка — как сейчас.
   - «Своими словами» нет — ни ссылки, ни действия (Q48).
   - Комментарии экрана, вида, блока: «временный выбор» → «каталог S4.5a (AG-0020)».
   - ARB (`packages/common_base/lib/localization/app_ru.arb`): `intakeDocumentPickerSubtitle` (plural «Каталог ·
     {count} документ/документа/документов»), `intakeDocumentPickerSearchHint` «Название документа»,
     `intakeDocumentPickerSearchEmpty` «Ничего не нашли»; регенерация локализации.
5. **`modules/navigation` и роутер.** Логика `pick`/`close` не меняется. Комментарии
   `submission_document_picker_screen_wrapper.dart`, `new_submission_document_picker_router_impl.dart`,
   `change_document_picker_router_impl.dart`, `intake/router/document_picker_router.dart` — без «временного».
6. **Тесты экрана** (`modules/intake/test/presentation/document_picker/`).
   - `document_picker_bloc_test.dart`: загрузка, ошибка, офлайн, кэш без групп → ошибка, `QueryChanged`, запрос
     с `requireGroups: true`.
   - `document_picker_view_test.dart`: дубль в нескольких группах → один `template_id` в `router.pick`; «Изменить» —
     отмечен во всех группах и виден без прокрутки; поиск; пустой поиск без действия; документ вне групп не виден;
     360 × 640 и удвоенное название — без переполнения; тач-зона строк ≥ 48.
   - Golden: начало каталога, «Изменить», поиск, пустой поиск, ошибка; старый `document_picker_list.png` заменить.
     Падающие goldens auth не трогаем.
7. **Mockoon** (`mockoon/alimentgo_mock.json`, ответ «Каталог» `api/v1/catalog`) — `version: v3`:
   - 10 блоков из ответа 3 клиента (04.10.2026) в его порядке, с его размерами (≈63 документа); названия:
     9 документов v2 — как есть, розыск — из ответа 6, остальные — синтетические с пометкой «(мок)»;
   - группы «5.35.1 КоАП РФ» и «157 УК РФ» с документами 53–56 из AG-0019, их `category` не менять;
   - минимум один дубль в нескольких группах (запрет регистрационных действий — ходатайства, арест, земельный участок);
   - один документ в `items` вне групп — проверка, что не показывается и не входит в N.
8. **Документация.**
   - `docs/decisions.md`: D60 — `groups` в `/catalog` (порядок, дубли, документ вне групп скрыт), `contract_version`
     не меняется, кэш без `groups` непригоден для S4.5a, исключение `EmptyState` для пустого поиска; заголовок
     реестра D1–D60.
   - `docs/design.md`: правило 14 и строка `EmptyState` в таблице; строка `SearchField`.
   - `docs/documents-spec.md` §1: формат `groups` в `catalog/vN.json` (формат, не содержание).
   - `docs/open-questions.md`: новый ⏳ — куда переехали документы 5.35.1 КоАП и 157 УК и сохраняется ли
     различение отказов (ответ 23); дополнить Q24 (подсказка в пустом поиске).
   - `docs/followups.md` §15: каталог S4.5a сделан; отложено — сворачивание групп, адресат второй строкой,
     «своими словами» (Q48).
   - `CLAUDE.md`: строка про AG-0020 в перечне задач, D1–D60.
   - `docs/api/openapi.yaml` — правка аналитика, коммитом вместе с D60.

## Затрагиваемые модули и файлы
- `modules/reference`: `domain/entities/catalog.dart`, `domain/repository_interfaces/catalog_repository.dart`,
  `data/dto/catalog_response.dart` (+ `.g.dart`), `data/mapper/catalog_mapper.dart`,
  `data/repository/catalog_repository_impl.dart`, тесты и фикстуры.
- `modules/intake`: `domain/usecases/load_catalog_use_case.dart`, новый `domain/catalog_sections.dart`,
  `presentation/document_picker/**`, вызовы `LoadCatalogUseCase` в `submissions` и `submission_form`,
  `router/document_picker_router.dart`, тесты и goldens.
- `modules/ui_kit`: новый `inputs/search_field.dart`, `feedback/empty_state.dart`, `ui_kit.dart`, галерея, goldens.
- `modules/navigation`: комментарии враппера и роутеров, `test/support/fake_catalog.dart`.
- `packages/common_base/lib/localization/app_ru.arb`.
- `mockoon/alimentgo_mock.json`.
- `docs/decisions.md`, `docs/design.md`, `docs/documents-spec.md`, `docs/open-questions.md`, `docs/followups.md`,
  `docs/api/openapi.yaml`, `CLAUDE.md`.

## Вне scope
- «Своими словами» и S4.5b-free (Q48): ни ссылки под списком, ни действия в пустом поиске.
- Сворачивание групп, адресат второй строкой, фильтр исков и второстепенных (SPEC §6.2–6.4).
- Коды `category` в каталоге клиента (Q47 (3)), Приложение №1 и реальный каталог.
- Форма S4.5b и список S4.5 — без изменений поведения.
- Перевод `/catalog` в `confirmed` — за бэкендом.
- Модель, `Pseudonymizer`, `TurnValidator`, харнесс — не затрагиваются; `contract/` и `contract_version` — без изменений.

## Риски и запасные варианты
- **13 групп SPEC против 10 блоков клиента** — экран принимаем по данным `/catalog`, а не по названиям SPEC §2/§7.
- **Неленивый список.** На реальном каталоге (до ~80 строк) приемлемо; если тормозит или растёт — `CustomScrollView`
  со `SliverList` и прокрутка по рассчитанному смещению секций.
- **`SearchField` разойдётся с компонентом Olamiz** — сверка с дизайнером в Q24; правка внутри кита, экран не трогается.
- **Исключение из правила 14** может не понравиться дизайнеру — откат: вернуть подзаголовок/действие после ответа
  на Q24, `EmptyState` уже поддерживает оба варианта.
- **Блоки КоАП/УК исчезнут из каталога клиента** — вид отказа AG-0019 на реальных данных не включится; держим на моке,
  вопрос ⏳ клиенту.

## Критерии готовности
- `fvm dart run melos run analyze` и `fvm dart run melos run test` зелёные (кроме известных падающих goldens auth).
- Unit-тесты `CatalogSections` и репозитория, тесты блока, widget-тесты и golden-снимки всех состояний S4.5a,
  golden `SearchField` и `EmptyState` без действия.
- На устройстве против Mockoon `v3`:
  - новая подача: S4.5 → каталог → тап → S4.5b с документом → «Сохранить подачу»;
  - «Изменить»: документ отмечен во всех своих группах, виден без прокрутки, выбор другого — поля формы сохранены;
  - поиск «розыск» и запрос с «ё»/«е»; пустой поиск — только «Ничего не нашли»;
  - дубль виден в каждой группе, выбор даёт один `template_id`; документ вне групп не виден, N без него;
  - офлайн с кэшем v2 (без `groups`) — ошибка с «Повторить»; офлайн с кэшем v3 — каталог открывается; S8 на кэше v2 работает;
  - выбор документа КоАП/УК — форма показывает два вида отказа, как в AG-0019.
- D60 и профильные документы обновлены, `CLAUDE.md` упоминает AG-0020.
