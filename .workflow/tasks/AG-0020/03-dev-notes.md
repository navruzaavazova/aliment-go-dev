# Заметки разработки — AG-0020

Ветка `feature/AG-0020` от `staging`, 7 коммитов по шагам плана.

## Что сделано
- **Шаг 1, `modules/reference`.** `CatalogGroup {code, title, templateIds}` и `Catalog.groups` (nullable: `null` —
  кэш до AG-0020). `CatalogGroupDto`, маппер, перегенерирован `.g.dart`. Новый параметр
  `CatalogRepository.get(requireGroups:)`: кэш без групп для такого запроса неполный, как кэш без нужного id;
  без сети — ошибка наверх. S8 зовёт `get` без флага, его поведение не изменилось.
- **Шаг 2, `modules/intake/domain`.** `CatalogSections`:
  - `from(Catalog)` — группы в порядке клиента; id вне `items` пропускается, группа без документов скрыта;
  - `count` — уникальные id в группах;
  - `filter(query)` — trim, без регистра, «ё» = «е», пустые группы скрыты, дубль в результате только
    в первой группе.

  Новый `LoadDocumentCatalogUseCase`: вызывает `get(requireGroups: true)`, а сервер без `groups` даёт
  `ParseFailure`. Регистрация в `IntakeDiModule`.
- **Шаг 3, `modules/ui_kit`.**
  - `SearchField` (`inputs/search_field.dart`) на `AppTextField`: высота 48, лупа слева, крестик `IconAction`
    при непустом тексте; очистка зовёт `onChanged('')`.
  - `EmptyState`: `text`, `actionLabel` и `onAction` необязательные; assert — метка и действие задаются вместе,
    второе действие только при основном.
  - Галерея: 3 образца `SearchField` и `EmptyState` только с заголовком. Снимки `inputs_light`, `feedback_light`,
    `feedback_large_text` перегенерированы, высота поверхности увеличена под новые образцы.
- **Шаг 4, экран S4.5a** (`presentation/document_picker`).
  - Блок: события `Requested` и `QueryChanged`, в состоянии `catalog: CatalogSections?`, `query`, `visible`,
    `count`. Ошибки: `NoConnectionFailure` → `offline`, остальное → `failed`.
  - Вид: `ScreenHeader` «Какой документ» · «Каталог · N документов»; `SearchField` закреплён над списком;
    группы — `SectionCaps` + `GlassPanel` с `SheetOptionRow`. Пустой поиск — `EmptyState` только
    с «Ничего не нашли». Прокрутка к документу формы — `GlobalKey` + `Scrollable.ensureVisible` один раз
    после первого кадра.
  - ARB: `intakeDocumentPickerSubtitle` (plural), `…SearchHint`, `…SearchClear`, `…SearchEmpty`; описания
    `…Title` и `…ErrorTitle` без слова «временный».
- **Шаг 5, навигация.** Комментарий враппера `SubmissionDocumentPickerScreenWrapper`, роутер
  `DocumentPickerRouter`. Логика `pick` и `close` не менялась.
- **Шаг 6, тесты.** Unit `CatalogSections` (11), юзкейс (3), репозиторий (+5 в группе `requireGroups`), data
  source (+1: ответ без `groups`), блок (5), виджет-тесты экрана (11), goldens S4.5a: `catalog`, `change`,
  `search`, `search_empty`, `error`; `document_picker_list.png` удалён. Тесты кита: `SearchField` (3),
  `EmptyState` без действия (1).
- **Шаг 7, Mockoon `v3`.** 10 блоков из ответа 3 клиента в его порядке и с его размерами, плюс «5.35.1 КоАП РФ»
  (3 документа AG-0019) и «157 УК РФ» (1). Дубль `pet_registration_ban` стоит в 4 группах (базовые ходатайства,
  арест, сделки, земельный участок). `req_outside_groups_mock` — вне групп. Всего 65 документов в `items`,
  64 уникальных в группах — N на экране = 64.
- **Шаг 8, документация.** D60 в `decisions.md` (D1–D60). В `design.md` — строки `EmptyState` и `SearchField`,
  правило 14 с исключением. В `documents-spec.md` §1 — формат `groups`. `open-questions.md`: новый Q49
  (КоАП/УК, Приложение №1, коды групп) и пункт (8) в Q24. `followups.md` §15 — каталог сделан, отложенное
  перечислено. В `CLAUDE.md` — AG-0020, D60, Q49. `openapi.yaml` — правка аналитика (см. «Ревьюверу»).

## Отклонения от плана
| Пункт плана | Что сделано вместо | Почему |
|---|---|---|
| `LoadCatalogUseCase` с параметром-рекордом `({ensureIds, requireGroups})` | Отдельный `LoadDocumentCatalogUseCase` → `CatalogSections` | Сигнатура и тесты `SubmissionsBloc` не трогаются; проверка «сервер без групп» живёт в домене, а не в блоке. Согласовано в чате |
| Вызовы `LoadCatalogUseCase` в `submissions` и `submission_form` → `requireGroups: false` | Не трогал | `SubmissionFormBloc` каталог не грузит, а `SubmissionsBloc` с новым юзкейсом менять не нужно |
| Заглавие шапки без подзаголовка до загрузки (не оговорено) | Пока каталога нет (загрузка или ошибка), подзаголовок — «Подача» (`intakeSubmissionFormTitle`) | `ScreenHeader` `back` требует подзаголовок (assert кита); «Подача» — контекст временного экрана AG-0019 |
| Мок: все названия, которых нет в v2 и ответе 6, — «(мок)» | Иски — настоящие названия клиента из ответа 9 (выдел доли, оспаривание сделки, земельный участок, два иска по ТДС, неустойка) | Это названия клиента, а не наши. Но **блок для иска выбран по смыслу названия** — ревьюверу стоит проверить |
| `SearchField` без подписи крестика | Добавлен ARB `intakeDocumentPickerSearchClear` «Очистить поиск» | Иконке без текста нужна подпись для скринридера (`IconAction.semanticLabel`). Текста в макете нет — в Q24 (8) |

## Ключевые решения
- **`groups == null` против `[]`.** `null` — старый кэш или сервер без поля: репозиторий из-за него идёт в сеть,
  юзкейс превращает его в `ParseFailure`. `[]` — валидный пустой каталог (экран покажет «Ничего не нашли»).
- **Поиск — синхронный пересчёт в блоке без debounce:** документов десятки.
- **Состояние хранит и `catalog`, и `visible`.** `visible` пересчитывается в обработчике события, `build()` только
  рисует. При «Повторить» запрос поиска сохраняется: поле при ошибке скрыто, но запрос не теряется.
- **Поле поиска показано только в `loaded`.** При загрузке и ошибке искать нечего. Контроллер — внутри
  `SearchField`, живёт, пока список на экране.
- **Прокрутка к текущему** — в `initState` у `_PickerList`. Пока список на экране, поиск её не повторяет:
  State живёт, меняется только `visible`. Пустой поиск заменяет список на `EmptyState`, и следующий
  непустой результат создаёт новый `_PickerList` — прокрутка к отмеченному документу повторится. Это
  осознанно: после пустого поиска человек снова видит свой документ.
- **Ключ прокрутки — только в первой группе с текущим документом:** `GlobalKey` нельзя повесить на два виджета,
  а отметка (радио) стоит во всех группах дубля.
- **Список не ленивый** (`SingleChildScrollView` + `Column`): `ensureVisible` работает без расчёта смещений.
  При ~65 строках это приемлемо; запасной вариант — в followups §15.

## Затронутые файлы
- `modules/reference`: `domain/entities/catalog.dart`, `domain/repository_interfaces/catalog_repository.dart`,
  `data/dto/catalog_response.dart` (+ `.g.dart`), `data/mapper/catalog_mapper.dart`,
  `data/repository/catalog_repository_impl.dart`; тесты: `catalog_repository_impl_test.dart`,
  `catalog_remote_data_source_test.dart`, `support/catalog_fixture.dart`.
- `modules/intake`: новые `domain/catalog_sections.dart` и `domain/usecases/load_document_catalog_use_case.dart`;
  `di/intake_di_module.dart`; `presentation/document_picker/**`; `router/document_picker_router.dart`; тесты:
  `test/domain/catalog_sections_test.dart`, `test/domain/usecases/load_document_catalog_use_case_test.dart`,
  `test/presentation/document_picker/**` (+ goldens), `test/support/{catalog_fixture,intake_harness,intake_mocks,intake_test_module}.dart`.
- `modules/ui_kit`: новый `inputs/search_field.dart`, `feedback/empty_state.dart`, `ui_kit.dart`,
  `gallery/sections/{inputs,feedback}_section.dart`; тесты `inputs/*`, `feedback/*` и goldens.
- `modules/navigation`: `screen_wrappers/submission_document_picker_screen_wrapper.dart` (комментарий),
  `test/support/fake_catalog.dart` (группы, `requireGroups`).
- `packages/common_base`: `app_ru.arb` + сгенерированная локализация.
- `mockoon/alimentgo_mock.json` — ответ «Каталог».
- `docs/decisions.md`, `docs/design.md`, `docs/documents-spec.md`, `docs/open-questions.md`, `docs/followups.md`,
  `docs/api/openapi.yaml` (правка аналитика), `docs/client/` (ответы от 04.10.2026 + README), `CLAUDE.md`.

## Проверка
- `fvm dart run melos run analyze` — чисто (analyzer, dart_code_linter, bloc_lint, l10n, `check_ui_kit`).
- `fvm dart run melos run test`:
  - `intake` +410, `navigation` +77, `reference` +33, `plan` — зелёные;
  - `ui_kit` +305 −16 (на `staging` +301 −16 — те же снимки);
  - `auth` −27.

  Падения `ui_kit` и `auth` — известный дрейф рендеринга goldens на этой машине, к задаче не относятся.
- **На устройстве — не прогонялось.** Ни против Mockoon `v3`, ни офлайн-сценарии с кэшем v2/v3 — **для
  тестировщика это блокер**: весь чек-лист «На устройстве» из `02-plan.md` открыт. Перед прогоном перезапустить
  Mockoon с новым `alimentgo_mock.json`, на Render — передеплоить (D57).
- Харнесс — не нужен: модель, промпт, валидатор и `contract/` не затронуты.

## Ревьюверу смотреть особо
- **Коммит 94f57b6 («intake: … в домене»)** случайно (`commit -a --amend`) включил правку аналитика в
  `docs/api/openapi.yaml` (`groups` в `Catalog`, `CatalogGroup`). Содержимое — как в анализе; при squash не важно.
- **Исключение из правила 14** (`EmptyState` без действия) — решение D60. Если дизайнер не согласится (Q24 (8)),
  откат — передать `text` и действие, кит это поддерживает.
- **`SearchField`** собран без исходника Olamiz (в пакете дизайна только `x-import`): высота 48, отступы как
  у `AppTextField`. Сверка — Q24.
- **Мок v3:** распределение исков по блокам и синтетические названия «(мок)» — не данные клиента.
- **`CatalogSections.from` при `groups == null`** возвращает пустой список секций, а не бросает: такой каталог
  отсекается юзкейсом. Прямой вызов на старом кэше даст «Ничего не нашли».

## Известные ограничения / TODO
- Группы не сворачиваются, адресата второй строкой нет, фильтра исков нет — SPEC §6.2–6.4, followups §15.
- «Своими словами» нет нигде — Q48.
- Реального каталога клиента и Приложения №1 нет: 13 групп SPEC против 10 блоков ответа; КоАП и УК есть
  только в моке — Q49. Без них вид отказа D59 на реальных данных не включится.
- `/catalog` с `groups` остаётся в статусе `proposed` — ждёт подтверждения бэкенда.
