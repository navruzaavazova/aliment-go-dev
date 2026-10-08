# План реализации — AG-0021

## Подход
S9 — новый фичевый модуль `modules/documents` (уже заявлен в структуре CLAUDE.md). Зависит от `case_data`,
`reference`, `common_base`; от `plan` не зависит. Состояние экрана определяют данные:
- в каталоге `has_template: false` → S9-wait, рендер не вызывается;
- иначе рендер: `missing_fields` → дозаполнение, `ready` → S9-ready.

Сборка: `PATCH facts` только по изменённым обычным полям → `render(transientFacts)` → сразу скачать байты.
«Скачать» и «Поделиться» работают с байтами в памяти, без повторного рендера. «Поделиться» пишет временный
файл, при уходе с экрана он удаляется. Протухшая ссылка при сбое скачивания → новая через `getDocumentFile`,
без пересборки.

Контракт — по D44: без `contract_version`, отдельный коммит `contract:` и запись D61 (как D59, D60).
Анализ просил новую `contract_version` — это расходилось с D44, согласовано идти по D44.

Отклонённые альтернативы:
- S9 внутри `plan` — нет: модуль `documents` уже заявлен в CLAUDE.md, а `plan` и так перегружен.
- Пересборка вместо `getDocumentFile` — нет: расходится с требованием анализа «без пересборки».

Согласованные отступления от текущего кода:
- Строка «шаблон готовится» на S8 становится нажимаемой и ведёт на S9-wait (уточнение D21, в D61).
- Новые поля `CatalogItem` в сущности nullable, как `groups` (D60): пустое поле — строки паспорта нет,
  старый кэш не валит экран.

## Шаги
0. **Ветка** `feature/AG-0021` от `staging`; незакоммиченная правка `docs/api/openapi.yaml` аналитика уходит в неё.

1. **Контракт** — отдельный коммит `[AG-0021] contract: CatalogItem — purpose, how_to_submit, response_term, when_to_submit`:
   - `docs/api/openapi.yaml`: 4 поля в `CatalogItem.properties` и `required` (`response_term`, `when_to_submit` — `string | null`);
   - `docs/decisions.md` — D61 (шапка реестра → D1–D61). Что фиксирует:
     - поля `CatalogItem`, `MissingField`, `transient_facts`, `field_messages`;
     - строка без шаблона на S8 → S9-wait (уточнение D21);
     - реквизиты только в памяти;
     - удаление временного файла.

2. **Mockoon** (`mockoon/alimentgo_mock.json`):
   - каталог новой `version` с 4 полями: тексты-заглушки, «Как подать» — только «Лично» и «Почтой»;
   - рендер `missing_fields` объектами: обязательные, необязательное с `affects_paragraph`, группы;
   - `req_open_enforcement` с `transient: true` (паспорт, СНИЛС, счёт, группа);
   - `422 validation_error` с `fields` и `field_messages`;
   - `ready` с `id`;
   - `PATCH facts` — `422` с `field_messages`;
   - новый маршрут `GET /api/v1/documents/:document_id/file`: ссылка, `404 document_not_found`, `409 document_not_ready`.

3. **`modules/reference`**:
   - `CatalogItemDto` и `CatalogItem`: `purpose`, `howToSubmit`, `responseTerm`, `whenToSubmit` — `String?`;
   - `catalog_mapper.dart`;
   - тесты маппера и репозитория (с полями и без — старый кэш).

4. **`modules/case_data`**:
   - `domain/entities/missing_field.dart`:
     - `MissingField {field, label, hint, isRequired, kind, group, affectsParagraph, isTransient}`;
     - `MissingFieldKind {text, date, number, unknown}`;
     - DTO через `json_serializable`, `unknownEnumValue: unknown`.
   - `rendered_document.dart`:
     - `RenderedDocumentMissingFields(List<MissingField> fields)` вместо `paths`;
     - `RenderedDocumentReady(documentId, file)`;
     - `DocumentResponse` разбирает `id`.
   - `DocumentRepository.render({caseId, templateId, Map<String, Object?>? transientFacts})`:
     тело `{transient_facts: …}` — только если не пусто, иначе без тела, как сейчас. Обновить doc-комментарий
     `DocumentsRemoteDataSource` («до Q9 не шлём» больше неверно).
   - `DocumentRepository.fileLink(documentId)`:
     - вызывает `GET /api/v1/documents/{id}/file`, URL — в `DocumentUrls`;
     - `409 document_not_ready` → `DocumentNotReadyFailure`;
     - `404` → `DocumentNotFoundFailure`.
   - `FieldValidationFailure({fields, fieldMessages})` — из `422 validation_error` (`ServerError.details`).
     Разбирают `DocumentRepositoryImpl.render` и `CaseRepositoryImpl.patchFacts`.
   - `FactsPatch.fromPaths(Map<String, Object?>)` — вложенный merge-patch из точечных путей.
   - Экспорт новых сущностей и failures в `case_data.dart`.
   - `modules/plan`: `DownloadDocumentUseCase` и `DownloadPlanDocumentsUseCase` смотрят только на тип —
     поправить конструкторы в тестах.
   - Тесты:
     - маппер: объекты `missing_fields`, неизвестный `kind`, `id`;
     - репозиторий: тело с `transient_facts` и без, `422` → `FieldValidationFailure`, `fileLink` и его ошибки;
     - `patchFacts` с `422`;
     - `FactsPatch.fromPaths`.

5. **`packages/common_base`**:
   - `src/services/share_file_service.dart` — `ShareFileService`:
     - `share({bytes, fileName, mimeType, Rect? origin})` пишет в `getTemporaryDirectory()/share/<FileNames.sanitize(name)>`
       и вызывает `ShareService.shareFiles`;
     - `delete()` — удалить файл последнего шаринга;
     - `purge()` — очистить папку `share/`;
     - `PlatformException` → `ShareFailure`; отмена share sheet — не ошибка.
   - Экспорт в `services.dart`, регистрация в корневом DI `lib/di/`.
   - Тесты с подменой каталога и `ShareService`.

6. **`modules/documents`** — новый пакет: pub workspace в корневом `pubspec.yaml`, анализ и тесты melos,
   `analysis_options` как у соседей.
   - **domain**
     - `entities/document_target.dart` — `caseId`, `templateId`, `stepNumber`, `stepTitle`.
     - `entities/document_passport.dart` — `title`, `purpose`, `addressee`, `howToSubmit`, `responseTerm`, `whenToSubmit`.
       Адресат — пристав и ОСП из `facts.enforcement` (`bailiffName`, `osp`); без пристава — только ОСП.
     - `usecases/load_document_use_case.dart`:
       - каталог (`CatalogRepository`, кэш);
       - `hasTemplate: false` → `DocumentWaiting(passport)`;
       - иначе параллельно `getCase` и `render` → `DocumentNeedsFields(passport, fields)` | `DocumentReady(passport, documentId, file)`;
       - `TemplateUnavailableFailure` → `DocumentWaiting`.
     - `usecases/build_document_use_case.dart`:
       - вход: значения обычных полей, последний отправленный снимок, transient-значения;
       - шаги: diff → `FactsPatch.fromPaths` → `patchFacts`, если diff не пуст → `render(transientFacts)` → байты;
       - сбой скачивания при `expiresAt < now` → `fileLink(documentId)` → повтор скачивания;
       - итог: `DocumentBuilt(bytes, fileName)` | `DocumentStillMissing(fields)` + отправленный снимок,
         чтобы повтор после упавшего рендера не слал `PATCH` заново.
     - `usecases/save_document_use_case.dart` — `FileSaveService`, `MimeTypes.docx`.
     - `usecases/share_document_use_case.dart` — `ShareFileService`.
     - Валидатор формата по `kind`: `date` — ISO-дата, `number` — цифры. Только пустота и формат,
       смысловой проверки нет.
   - **presentation**
     - `DocumentBloc` + `UiCommands`. Фазы: `loading`, `loadError` (`canRetry`; `404` — без повтора),
       `wait`, `fill`, `building`, `ready`. Производные:
       - `missingCount` — пустые обязательные поля, для пилюли;
       - `canBuild`;
       - `isPii` — есть `isTransient`.
     - Поля: значение и ошибка (пусто — «Без этого поля документ не сформировать», формат, `field_messages`).
     - Переходы:
       - правка поля в `ready` → `fill`, байты сбрасываются;
       - `409` при сборке → `wait`.
     - Ошибки сборки и скачивания — команды-тосты с «Повторить»; введённое не сбрасывается.
     - Флаг `changed` (был успешный `PATCH` или сборка) — для возврата на S8.
     - Сборка, «Скачать» и «Поделиться» — `droppable`.
     - Реквизиты (`isTransient`) живут только в состоянии BLoC: не в `facts`, не в черновике, не на диске.
       `toString` и `props` состояния значения маскируют.
     - Закрытие: `ShareFileService.delete()`; результат сборки после ухода отбрасывается (`isClosed`).
     - На открытии — `purge()`.
     - `DocumentView` — только кит и токены, тексты — ARB, подписи полей — данные шаблона:
       - шапка «Документ · Шаг N · {название}», `StatusPill` («НУЖНЫ ДАННЫЕ · N ПОЛЕЙ», «ГОТОВ К ПОДАЧЕ», «ШАБЛОН ГОТОВИТСЯ»);
       - `KeyValueList` паспорта (срок — `WaitBadge`; в wait — «Когда подавать»), пустые строки не рисуются;
       - группы полей по `group`; `kind` → `AppTextField` (`number` — цифровая клавиатура), `DateField`, `unknown` → текст;
       - подпись «Если оставить пустым, абзац {…} не войдёт в документ»;
       - `InfoBanner` lock для PII и `InfoBanner` «Шаблона пока нет»;
       - `StickyActionBar`: «Сформировать документ» (`primary` выкл. / `primaryGlow` / `isLoading`),
         в ready — `ButtonPair` «Поделиться» `secondary` + «Скачать .docx» `primaryGlow`;
         якорь «Поделиться» → `sharePositionOrigin`;
       - в `building` поля и «Назад» заблокированы (`PopScope`).
   - **di** — `DocumentDiModule` (скоуп экрана), `DocumentScreen` — единственный вызов контейнера.
   - **router** — `DocumentRouter.back(BuildContext, {required bool changed})`.
   - **ARB** (`packages/common_base`) — тексты SPEC §6–7, пилюли, подпись абзаца, ошибка пустого поля.
     Временные строки с пометкой ⏳, вопрос продукту:
     - ошибка открытия S9;
     - текст `422` без `field_messages`;
     - текст S9-wait без числа.

7. **`modules/navigation`**:
   - `screen_wrappers/document_screen_wrapper.dart` (`@RoutePage`), роут `/document` с `authGuard`
     в `app_router.dart`, кодоген;
   - `router_impls/document_router_impl.dart` — `pop(changed)`;
   - `PlanRouter.openDocument(context, {templateId, stepNumber, stepTitle})` → `Future<bool>`
     (`push<bool>` и результат `pop`); убрать TODO;
   - тест потока `test/routes/plan_flow_test.dart`: S8 → S9 → назад с `changed` → тихая перезагрузка.

8. **`modules/plan` (S8)**:
   - строка `PlanDocumentStatus.noTemplate` нажимается → S9-wait; убрать комментарий «без перехода на S9 (D21)»;
   - `PlanOpenDocumentCommand(templateId, stepNumber, stepTitle)` — шаг ищется по первому вхождению
     `templateId` в группах плана; то же для тоста «Открыть» и «Дозаполнить»;
   - `PlanRefreshRequested` — перезагрузка без `loading` и скелета; ошибка оставляет показанный план;
   - `PlanView` ждёт `openDocument` и при `true` шлёт `PlanRefreshRequested`; позиция прокрутки сохраняется,
     потому что S8 остаётся в стеке;
   - тесты: `blocTest` на refresh (успех, ошибка без сброса плана), шаг в команде; widget-тест нажимаемой строки `noTemplate`.

9. **Тесты `modules/documents`** (`docs/testing.md`, mocktail):
   - юзкейсы:
     - load — три исхода, `409`, `404`, сеть;
     - build — diff-патч, без `PATCH` при пустом diff, `transient_facts` не в `PATCH`, `422`, протухшая ссылка → `fileLink`;
     - save и share — успех, отмена, ошибка.
   - `blocTest`:
     - все переходы;
     - повтор после упавшего рендера шлёт только рендер;
     - правка в ready → fill;
     - уход во время сборки;
     - `delete()` в `close`;
     - `toString` состояния без значений реквизитов.
   - widget-тесты на 8 состояний: S9-missing, -filled, -pii, -building, -build-error, -ready, -dl-error, -wait.
   - golden (светлая тема, D48) — missing, pii, ready, wait; 360 × 640 с удвоенным названием.

10. **Документация** — в коммите `docs:`:
    - `docs/design-documentation.md` — S9: состояния, навигация;
    - `docs/design.md` — если появились паттерны экрана;
    - `docs/documents-spec.md` — `MissingField`, `transient`, временный файл;
    - `docs/open-questions.md` — тексты продукту (ошибка открытия, `422` без текста, S9-wait),
      `kind` для адреса, суммы и выбора, бэкенд не логирует `transient_facts`;
    - `docs/followups.md`: подписка на шаблон, S9-submitted и «Отметить» (AG-0022), превью и «Приложите»,
      реакция S8 на `Plan.stale`;
    - CLAUDE.md — строка про AG-0021 и `modules/documents`, реестр D1–D61;
    - сноска на D61 в D21.

Коммиты:
1. `contract:` (шаг 1);
2. mockoon;
3. `reference` + `case_data`;
4. `common_base`;
5. `documents`;
6. navigation + plan;
7. docs.

## Затрагиваемые модули и файлы
- `docs/api/openapi.yaml`, `docs/decisions.md`, `mockoon/alimentgo_mock.json`
- `modules/reference`: `data/dto/catalog_response.dart`, `domain/entities/catalog.dart`, `data/mapper/catalog_mapper.dart`
- `modules/case_data`:
  - `domain/entities/{rendered_document,missing_field,facts_patch}.dart`;
  - `domain/failures/*` (новые: `field_validation`, `document_not_ready`, `document_not_found`);
  - `domain/repository_interfaces/document_repository.dart`;
  - `data/{dto/document_response,mapper/document_mapper,data_source/documents_remote_data_source,document_urls}.dart`;
  - `data/repository/{document,case}_repository_impl.dart`;
  - `case_data.dart`.
- `packages/common_base`: `src/services/share_file_service.dart`, `services.dart`, `localization/app_ru.arb`; `lib/di/` приложения
- `modules/documents/**` (новый), корневой `pubspec.yaml`
- `modules/navigation`: `routes/app_router.dart`, `screen_wrappers/document_screen_wrapper.dart`,
  `router_impls/{document,plan}_router_impl.dart`, `di/navigation_di_module.dart`, `test/routes/plan_flow_test.dart`
- `modules/plan`:
  - `router/plan_router.dart`;
  - `presentation/bloc/plan_{bloc,event,command}.dart`, `presentation/plan_view.dart`;
  - тесты юзкейсов скачивания.
- `docs/design-documentation.md`, `docs/design.md`, `docs/documents-spec.md`, `docs/open-questions.md`, `docs/followups.md`, `CLAUDE.md`

## Вне scope
- Подписка на шаблон, S9-wait-subscribed.
- S9-submitted и плашка «Отметить» — AG-0022.
- Превью, блок «Приложите», шапка документа по шаблонам клиента.
- Реакция S8 на `Plan.stale`.
- `contract/` и `contract_version` (D44).
- Смысловая проверка полей (контрольные суммы СНИЛС и счёта) — бэкенд.
- Хранение реквизитов между сессиями (⏳ Q9).

## Риски и запасные варианты
- `MissingField` спроектирован без шаблонов клиента, трёх `kind` может не хватить. Запасной вариант:
  `unknown` → текстовое поле; новые виды ввода — расширением enum без смены экрана.
- Реквизиты в логах:
  - Talker и Alice в dev видят тело `transient_facts` — допустимо по D39;
  - prod-логи и `BlocObserver` закрыты маскированием `toString` состояния;
  - бэкенд не должен логировать `transient_facts` — вопрос в `open-questions.md`.
- Временный файл с ПДн остаётся, если приложение убили. Запасной вариант: `purge()` при открытии S9;
  iOS чистит `tmp/` сам.
- iPad: без `sharePositionOrigin` share sheet падает — якорь от кнопки «Поделиться».
- Q9 и вопрос 15 клиенту могут поменять поведение S9-pii. Логика PII собрана вокруг `isTransient` и меняется в одном месте.
- Тихая перезагрузка S8 может упасть. Запасной вариант: показанный план остаётся, тоста нет.
- Мок `getDocumentFile` проверяется только подменой `expiresAt`. Запасной вариант: unit-тест юзкейса
  с протухшей ссылкой + ручная проверка в Mockoon.

## Критерии готовности
- Все 8 состояний достижимы на данных Mockoon; S9-wait — со строки S8 и по `409`.
- «Сформировать документ» выключена при пустом обязательном поле. `422` показывает текст у поля из
  `field_messages`. Ошибки не сбрасывают введённое.
- Реквизиты не уходят в `PATCH facts`, не пишутся на диск и в черновик, не видны в `toString` состояния — есть тесты.
- «Скачать» и «Поделиться» отдают один и тот же файл без повторного рендера. Временный файл удаляется
  при уходе с экрана — есть тест.
- Повтор после упавшего рендера не повторяет `PATCH facts`. Протухшая ссылка обновляется через `getDocumentFile`.
- «Назад» после сохранения или сборки: S8 перечитывает план без скелета, позиция прокрутки сохранена.
- `fvm dart run melos run analyze` и `fvm dart run melos run test` зелёные; падающие auth-goldens не трогаем.
- На устройстве (iOS и Android) против Mockoon: системный «Сохранить», share sheet (и якорь на iPad),
  360 × 640 с удвоенным названием.
- D61 записан, профильные документы и CLAUDE.md обновлены.
