# План реализации — AG-0017

## Подход
Скачивание с S8 оживляет две заглушки (`PlanStubAction.downloadDocument`, `downloadAll`).
Бэкенд рендерит документы по одному (`renderDocument` сразу отдаёт `file`), приложение
последовательно скачивает .docx по подписанной ссылке, для «Скачать все» собирает .zip
и отдаёт результат в системный диалог «Сохранить».

Ключевые решения:
- **Рендер — в `case_data`** (`DocumentRepository`): S9 будет использовать его же, фича
  от фичи не зависит, общее — в доменном модуле (D46). Отдельный модуль `document_data`
  ради двух эндпоинтов — лишняя церемония.
- **Скачивание по ссылке — `packages/network` (`FileDownloader`)**, отдельный Dio без
  `AuthInterceptor` и base URL: подписанная ссылка ведёт на внешний хост, токен туда не шлём.
- **Всё в памяти, временной папки нет.** Байты .docx → zip в памяти → `saveFile(bytes)`.
  На диск ничего не пишем — значит, и чистить нечего на отмене, ошибке и уходе с экрана.
  Объём — единицы МБ. Требование анализа «временные файлы удаляются» закрыто тем, что их нет.
- **«Сохранить» — `file_picker`** (`saveFile(bytes:)`: Android — SAF, iOS — document picker,
  отмена → `null`). Выбран пользователем; запасной — свой MethodChannel.
- **Zip — пакет `archive`** (чистый Dart; он же понадобится `DocxRenderer`).
- **Sheet «Готово N из M» — новый компонент кита `ActionSheet`**, а не локальный виджет:
  модальных sheet в ките нет, S9 и другие экраны их возьмут.
- **Один BLoC-обработчик** `PlanDownloadRequested` с `droppable()`: повторное нажатие
  и параллельное скачивание гасятся транзформером, без ручных флагов.
- **`getDocumentFile` в коде не пишем** (YAGNI): ссылка из `renderDocument` свежая, повторного
  скачивания по старому документу на S8 нет. Эндпоинт остаётся `proposed` в openapi,
  реализация — в задаче S9, если понадобится.

Реализации интерфейсов: только `Remote` (против Mockoon); `InProcess`/`DocxRenderer` —
не эта задача. Модель не затрагивается — блока про `Pseudonymizer`/`TurnValidator`/харнесс нет.

## Шаги

1. **`[AG-0017] docs`** — документы и API.
   - Закоммитить уже сделанную правку `docs/api/openapi.yaml` (`renderDocument`,
     `getDocumentFile` → `proposed`, `renderPlanDocuments` и `DocumentArchive` удалены,
     `Document.file`).
   - `docs/decisions.md` — D56: архив собирается на устройстве из документов, отрендеренных
     по одному; последовательно; всегда .zip; выдача — системный «Сохранить», файлы в памяти;
     имя архива без ПДн.
   - `docs/design-documentation.md` (S8) — «Поделиться» → «Сохранить», sheet «Готово N из M»,
     тосты, спиннер в строке, S8-wait/S8-stop без изменений.
   - `CLAUDE.md` — строка статуса задач (AG-0017) и `case_data` в структуре: + документы.

2. **`[AG-0017] network`** — `FileDownloader`.
   - `packages/network/lib/src/file_downloader.dart`: `Future<Result<Uint8List>> download(String url, {CancelToken? cancelToken})`.
   - Свой Dio через `createDio` без `AuthInterceptor` и base URL, `ResponseType.bytes`;
     ошибки — через существующий `NetworkErrorHandler` в `AppFailure`, отмена →
     `RequestCancelledFailure`.
   - Регистрация в `lib/di/core_di_module.dart`. Ссылку и тело в логи prod не пишем.
   - Unit: успех, сетевая ошибка, 4xx/5xx, отмена.

3. **`[AG-0017] common_base`** — сохранение и zip.
   - `FileSaveService.save({required Uint8List bytes, required String fileName, required String mimeType})`
     → `Future<FileSaveResult>` (`saved` | `cancelled`), реализация `FilePickerSaveService`
     рядом с `ShareService` (`src/services/`).
   - `ZipEncoder.encode(List<ZipEntry>)` → `Uint8List` на `archive`.
   - Пины: `file_picker` и `archive` — точные версии в `packages/common_base/pubspec.yaml`.
   - Совместимость с Flutter 3.47.2 — сборкой: `fvm flutter build apk --debug`
     и `fvm flutter build ios --no-codesign --debug`.
   - Android: проверить, нужны ли правки манифеста; iOS — `Info.plist` не требуется
     для экспорта через document picker (проверить).
   - Регистрация в `CoreDiModule`. Unit на `ZipEncoder` (распаковка обратно, имена, порядок).

4. **`[AG-0017] case_data`** — рендер документа.
   - `data/document_urls.dart`, `data/data_source/documents_remote_data_source.dart`
     (`POST /api/v1/cases/{case_id}/documents/{template_id}`, без тела — Q9).
   - DTO на `json_serializable`: `DocumentResponse`, `FileLinkDto`; статус — enum
     с `@JsonValue` и `unknown`.
   - Domain: `DocumentRepository.render({required String caseId, required String templateId, CancelToken?})`
     → `Result<RenderedDocument>`, sealed: `RenderedDocumentReady(FileLink)` |
     `RenderedDocumentMissingFields(List<String> paths)`.
   - Ошибки: `409 template_unavailable` → `TemplateUnavailableFailure`, `404` →
     существующие `CaseNotFoundFailure` / новый `TemplateNotFoundFailure` по коду,
     остальное — общий маппинг.
   - DI в `CaseDiModule`, экспорт из `case_data.dart`.
   - Unit: маппер, репозиторий (ready, missing_fields, 409, 404, 500, отмена).

5. **`[AG-0017] plan: domain`** — сборка комплекта.
   - `domain/download_bundle.dart`: `DownloadBundle.fromPlan(PlanScreenData)` —
     документы групп `now` и `later` со статусом `ready`, без повторов по `templateId`,
     в порядке плана; `total` — все документы «сейчас»+«потом» с шаблоном (для «N из M»);
     имена `{NN} {Название из каталога}.docx` (NN с ведущим нулём, санация `/\:*?"<>|`);
     имя архива `Документы по алиментам {ДД.ММ.ГГГГ}.zip` по `createdAt` плана
     (форматирование даты — `AppDateFormat`, передаётся строкой снаружи или форматтером).
   - `DownloadPlanDocumentsUseCase(bundle, caseId, cancelToken)`: последовательно
     `render` → `download`; `missing_fields` и любой сбой — пропуск с запоминанием названия;
     проверка отмены между документами; zip → `FileSaveService`.
     Итог sealed: `DownloadAllDone(n)` | `DownloadAllPartial(n, m, firstFailedTitle, firstFailedTemplateId)` |
     `DownloadAllFailed` | `DownloadCancelled` (отмена диалога и уход с экрана).
   - `DownloadDocumentUseCase(caseId, templateId, cancelToken)`: `render` → `download` →
     `save` (`FileLink.file_name`). Итог: `saved` | `missingFields` | `failed` | `cancelled`.
   - `401` — не глотаем отдельно: разбирают `AuthInterceptor` и `SessionExpiredHandler`.
   - DI в `PlanDiModule`; `plan/pubspec.yaml` + `network` (CancelToken — через `core_contracts`,
     если там есть абстракция отмены; иначе — `network`).
   - Unit: фильтр, порядок, повторы, имена, санация, дата; частичный сбой, все упали,
     отмена посередине, отмена диалога.

6. **`[AG-0017] ui_kit`** — компоненты.
   - `DocRow.ready(isDownloading: bool)` — спиннер размером с иконку вместо `download`,
     тап по иконке выключен; `onDownload: null` — иконка неактивна (блокировка во время
     любого скачивания).
   - `sheets/action_sheet.dart` — модальный sheet: заголовок, текст, основная и вторая
     кнопка (`AppButton`), `ActionSheet(...).show(context)` → `Future<ActionSheetResult?>`.
   - Галерея (`gallery/sections`), golden-снимки обоих, строки в `docs/design.md`
     (⏳ макета спиннера нет).

7. **`[AG-0017] plan: presentation`** — экран.
   - Событие `PlanDownloadRequested(PlanDownloadTarget)` (`all` | `single(templateId)`)
     с `droppable()`; `PlanDownloadReadyChosen` — «Скачать готовые» в sheet;
     `PlanFillMissingChosen` — «Дозаполнить» (заглушка S9).
   - `PlanState.download: PlanDownloadTarget?` — «Скачать все» в `isLoading`, строка
     со спиннером, остальные кнопки скачивания неактивны.
   - Если в комплекте есть «НУЖНЫ ДАННЫЕ» — команда `PlanShowIncompleteSheetCommand(n, m)`;
     готовых 0 — «Скачать все» не показывается.
   - Команды тостов (`Toast.show` над `StickyActionBar`, 3 с): «Скачано N документов»;
     «Скачано N из M. «X» не собрался…» с «Открыть» → S9-заглушка; «Не удалось собрать
     документы…» с «Повторить» → снова `PlanDownloadRequested(all)`; «Документ скачан»;
     «Для документа не хватает данных» с «Открыть». Отмена диалога — ничего.
   - Уход с экрана: `close()` отменяет `CancelToken`, тоста нет (`isClosed`).
   - Удалить `downloadDocument` и `downloadAll` из `PlanStubAction`.
   - ARB (`packages/common_base`): тексты из анализа, плюралы для «документов».
   - Тесты: `blocTest` на все итоги и на игнор повторного нажатия; widget — loading кнопки,
     спиннер в строке, скрытая «Скачать все», sheet, тосты; golden — S8 в скачивании
     (светлая тема, D48).

8. **`[AG-0017] mockoon`** — `mockoon/alimentgo_mock.json`: `renderDocument` —
   `ready` со ссылкой, `missing_fields`, 500 (правила по `template_id`); раздача
   заглушки .docx по ссылке из `file.url`.

## Затрагиваемые модули и файлы
- `docs/api/openapi.yaml`, `docs/decisions.md`, `docs/design-documentation.md`, `docs/design.md`, `CLAUDE.md`
- `packages/network` — `FileDownloader`
- `packages/common_base` — `FileSaveService`, `ZipEncoder`, pubspec (`file_picker`, `archive`), ARB
- `lib/di/core_di_module.dart`
- `modules/case_data` — `DocumentRepository`, data source, DTO, urls, failures, DI
- `modules/plan` — domain (bundle, use cases), bloc/event/state/command, `plan_view.dart`, DI, pubspec, тесты
- `modules/ui_kit` — `DocRow`, `ActionSheet`, галерея, goldens
- `mockoon/alimentgo_mock.json`
- `android/`, `ios/` — только если потребует `file_picker`

## Вне scope
- «Поделиться», «Открыть» файл после сохранения.
- Параллельный рендер / пул запросов.
- Отметка «скачано», смена статуса строки.
- `transient_facts` (⏳ Q9), статус `pending` (⏳ Q23).
- S9: «Дозаполнить» и «Открыть» из тостов — заглушки.
- `getDocumentFile` в коде — в задаче S9 по надобности.
- `DocxRenderer` / `InProcess`-рендер.
- Смена `x-status` на `confirmed` — после подтверждения бэкендом.

## Риски и запасные варианты
- **`file_picker` на iOS** может писать свою копию во временную папку перед экспортом
  или вести себя иначе при отмене. Проверка на устройстве: после сохранения и отмены
  в `tmp/` приложения нет .zip; если копия остаётся — удалять после вызова. Если пакет
  не собирается на 3.47.2 или ведёт себя плохо — свой MethodChannel
  (`ACTION_CREATE_DOCUMENT` / `UIDocumentPickerViewController(forExporting:)`), ~100 строк
  на платформу.
- **Долгий последовательный рендер** (N × латентность) — принят осознанно, пул — потом.
- **Расхождение `plan.missing_fields` и ответа рендера** — пользователь увидит «не собрался»
  у документа, который выглядел готовым; покрыто тостом частичного сбоя.
- **Тексты тостов и sheet** — предложение, ⏳ согласование с продуктом; макетов спиннера
  в строке и тоста одного документа нет — ⏳ дизайн.
- **Контракт `proposed`** — бэкенд может поменять форму `file`; правка локальна в DTO `case_data`.

## Критерии готовности
- Иконка в строке `ready`: спиннер → «Сохранить» → тост «Документ скачан»; `missing_fields`
  от бэкенда → тост «Для документа не хватает данных» с «Открыть».
- «Скачать все»: loading → последовательный рендер → .zip `Документы по алиментам {дата}.zip`
  с `{NN} {Название}.docx` в порядке плана → «Сохранить» → нужный тост (все / часть / ничего).
- Неполный комплект → sheet «Готово N из M»; готовых нет → кнопки нет.
- Во время скачивания все кнопки скачивания неактивны, повторное нажатие игнорируется.
- Отмена диалога — без тоста; уход с экрана — сборка отменена, тоста нет.
- Никаких файлов приложения во временной папке после сохранения, отмены и ошибки.
- Unit: `FileDownloader`, `ZipEncoder`, маппер и репозиторий документов, `DownloadBundle`,
  оба use case; `blocTest` на все ветки; widget и golden на состояния кнопки, строки, sheet;
  golden `ActionSheet` и `DocRow` в ките.
- `fvm dart run melos run analyze` и `fvm dart run melos run test` зелёные
  (кроме известного дрейфа auth goldens).
- Сборка Android и iOS проходит; на устройстве проверено сохранение zip и .docx через SAF
  (Android) и «Сохранить в Файлы» (iOS) против Mockoon.
- D56 записан, `design-documentation.md` S8 обновлён, Mockoon содержит маршруты.
