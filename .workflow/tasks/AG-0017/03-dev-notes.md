# Заметки разработки — AG-0017

## Что сделано
- **Шаг 1, docs.** Правка `openapi.yaml` закоммичена: `renderDocument` и `getDocumentFile` в `proposed`, `renderPlanDocuments` и `DocumentArchive` удалены. Описание `FileLink.file_name` теперь про «Сохранить», а не «Поделиться». Добавлены D56 в `decisions.md`, S8 в `design-documentation.md`, `CLAUDE.md` (статус задач, `case_data`, D1–D56).
- **Шаг 2, network.** Добавлен `FileDownloader.download(url, cancelToken?)` → `Uint8List`: свой Dio без `AuthInterceptor` и base URL. У `createDio` новый параметр `logBodies`: загрузчик не пишет байты в `LogInterceptor`. Регистрация — в `CoreDiModule`.
- **Шаг 3, common_base.**
  - `FileSaveService` / `FilePickerSaveService` на `file_picker` 13.1.0 → `saved | cancelled`, ошибка платформы — `FileSaveFailure`.
  - `ZipService.encode(List<ZipEntry>)` на `archive` 4.3.0.
  - Пины точные, оба сервиса в `CoreDiModule`.
- **Шаг 4, case_data.**
  - `DocumentRepository.render` → sealed `RenderedDocumentReady(FileLink) | RenderedDocumentMissingFields(paths)`.
  - `DocumentRepository.download(FileLink)` → байты.
  - Ответы сервера → ошибки: `409 template_unavailable` → `TemplateUnavailableFailure`; `404 template_not_found` → `TemplateNotFoundFailure`; остальной `404` → `CaseNotFoundFailure`; незнакомый статус или `ready` без ссылки → `MapFailure`.
  - DTO на `json_serializable`, у статуса есть `unknown`.
- **Шаг 5, plan domain.**
  - `DownloadBundle.fromPlan`: `ready` и `missing` из групп «сейчас» и «потом», без повторов, в порядке плана. Имена `{NN} {Название}.docx` с санацией.
  - `DownloadPlanDocumentsUseCase`: последовательно рендер → скачивание → zip → «Сохранить». Итог: `Done | Partial | Failed | Cancelled`.
  - `DownloadDocumentUseCase` → `saved | missingFields | cancelled`, сбои приходят через `Result`.
- **Шаг 6, ui_kit.**
  - `DocRow.ready(isDownloading:)`: спиннер 20 в тап-зоне 48; `onDownload: null` делает иконку неактивной.
  - Новый `ActionSheet` (`sheets/`) с показом через `.show(context)` → `ActionSheetAction?`.
  - Образцы в галерее, goldens `feedback` и `patterns` пересняты, строки в `docs/design.md`.
- **Шаг 7, plan presentation.**
  - События `PlanDownloadAllTapped`, `PlanDownloadRequested` (`droppable`), `PlanFillMissingTapped`; поле состояния `PlanState.download`.
  - Команды: sheet и шесть тостов. «Скачать все» скрыта, если готовых нет.
  - Из `PlanStubAction` удалены `downloadDocument` и `downloadAll`.
  - Строки в ARB.
- **Шаг 8, mockoon.**
  - `POST /api/v1/cases/:case_id/documents/:template_id`:
    - по умолчанию `ready`, ссылка строится из заголовка `Host`, имя файла — из каталога;
    - `pet_arrest_accounts_property` → `missing_fields`;
    - `complaint_osp_head` → 409;
    - `case_id` `gone` → 404;
    - запасные ответы (401, 500, «частичный сбой») включаются флажком «по умолчанию».
  - `GET /files/:name` раздаёт `mockoon/files/stub.docx` без ПДн. Запасной `403` для протухшей ссылки — тоже флажком «по умолчанию».

## Отклонения от плана
| Пункт плана | Что сделано вместо | Почему |
|---|---|---|
| `FileDownloader` и `DocumentRepository.render` возвращают `Result<…>` | `Future<T>` с `throw AppFailure`, в `Result` оборачивает use case | Так устроены все репозитории и data source проекта (`TurnRepositoryImpl`) |
| `CancelToken` в use case и репозитории | Отмены сети нет: use case проверяет `isCancelled` (`() => bloc.isClosed`) между документами, текущий запрос дорабатывает, результат отбрасывается | Согласовано: иначе в domain протекает тип dio. Цена — один лишний запрос при уходе с экрана |
| Use case зовёт `FileDownloader` сам | Скачивание спрятано в `DocumentRepository.download(FileLink)` | Иначе `plan` зависел бы от `network`; S9 возьмёт тот же метод |
| Имя архива собирается в `DownloadBundle` | Имя из ARB (`planArchiveName`) приходит из view в событии `PlanDownloadAllTapped` и едет в параметрах use case | Строка для пользователя живёт в словаре, у блока нет `l10n` |
| «Дозаполнить» и «Открыть» в тосте — новая заглушка S9 | Существующий `PlanOpenDocumentCommand(templateId)` → `router.openDocument` | Путь на S9 уже есть; когда S9 оживёт, кнопки заработают сами |
| `ActionSheet`: заголовок, текст, две кнопки | Добавлены крестик, слот `child` и иконка у главной кнопки | Так в кадре 2 макета (`BottomSheetScaffold`): блок «НЕ ВОЙДУТ В АРХИВ» со строками «НУЖНЫ ДАННЫЕ» |
| — | Удаление копии файла из `tmp/` на iOS в `FilePickerSaveService` | `file_picker` на iOS пишет копию для экспорта в `NSTemporaryDirectory` и не удаляет её, а в копии ПДн. Удаляем при любом исходе |
| — | Правка тестового DI в `modules/navigation` (`plan_flow_test`) | S8 теперь берёт из корня `FileDownloader`, `FileSaveService`, `ZipService` |

## Ключевые решения
- **Тосты — тон `neutral`** с иконками из макета (`check_circle`, `error`, `cloud_off`, `edit_note`). В макете были `success` и `error`, но кит в alimentgo разрешает только `neutral` (SPEC §4). Тосты стоят снизу, над липкой панелью: высота панели берётся через `GlobalKey`.
- **Блокировка кнопок.** Пока идёт любое скачивание, `download` в строках выключены (`onDownload: null`). «Скачать все» во время сборки архива — в `isLoading`, а во время скачивания строки — `isEnabled: false`. `droppable()` на `PlanDownloadRequested` дополнительно гасит двойные нажатия.
- **`401` на один документ — без тоста**, его разбирает сессия. `403` протухшей ссылки хранилища маппится в `UnauthorizedFailure(403)` и даёт тост «Не удалось скачать…», потому что `AuthInterceptor` на загрузчике нет. В «Скачать все» любой сбой документа означает «не собрался».
- **Сбой одного документа (сеть, 5xx):** текст «Не удалось скачать документ. Проверьте интернет и повторите» с «Повторить» — согласован в чате, ⏳ продукт.
- **Неполный комплект:** M в «Готово N из M» = готовые + «НУЖНЫ ДАННЫЕ» из групп «сейчас» и «потом». В «Скачано N из M» M — сколько пытались собрать. Номера в именах файлов при пропусках не сдвигаются: `01`, `03`.
- **Логи.** В лог уходят только `template_id` и тип сбоя. Ссылки и содержимое не пишутся. Адрес в `NetworkErrorHandler` уже логируется без query, где лежит подпись.

## Затронутые файлы
- `docs/api/openapi.yaml`, `docs/decisions.md` (D56), `docs/design-documentation.md` (S8), `docs/design.md` (`DocRow`, `ActionSheet`), `CLAUDE.md`
- `packages/network`: `lib/src/file_downloader.dart`, `lib/src/dio_factory.dart` (`logBodies`), `lib/network.dart`, `test/file_downloader_test.dart`, `test/dio_factory_test.dart`
- `packages/common_base`:
  - `lib/src/services/file_save_service.dart`, `lib/src/services/zip_service.dart`, `lib/services.dart`, `pubspec.yaml`;
  - `lib/localization/app_ru.arb` и сгенерированные файлы;
  - `test/services/`.
- `lib/di/core_di_module.dart`, `pubspec.lock`
- `modules/case_data`:
  - `data/document_urls.dart`, `data/dto/document_response.dart` (+ `.g.dart`);
  - `data/data_source/documents_remote_data_source.dart`, `data/mapper/document_mapper.dart`, `data/repository/document_repository_impl.dart`;
  - `domain/entities/rendered_document.dart`, `domain/failures/template_*_failure.dart`, `domain/repository_interfaces/document_repository.dart`;
  - DI, экспорт, тесты.
- `modules/plan`:
  - `domain/entities/download_bundle.dart`, `domain/entities/download_all_outcome.dart`, `domain/mime_types.dart`, `domain/usecases/download_*_use_case.dart`;
  - `presentation/bloc/*` (+ `plan_download_target.dart`), `presentation/plan_view.dart`, `di/plan_di_module.dart`;
  - `pubspec.yaml` (`archive` в dev);
  - тесты и 3 новых golden.
- `modules/ui_kit`: `lists/doc_row.dart`, `sheets/action_sheet.dart`, `ui_kit.dart`, `gallery/sections/{feedback,patterns}_section.dart`, тесты и goldens
- `modules/navigation/test/support/pump_navigation.dart`
- `mockoon/alimentgo_mock.json`, `mockoon/files/stub.docx`

## Проверка
- **`fvm dart run melos run analyze`** — чисто (analyzer, dcl, bloc_lint, l10n, `analyze:ui`).
- **`fvm dart run melos run test`:**
  - зелёные: `core_contracts` +30, `alimony_core` +46, `network` +75, `common_base` +80, `case_data` +74, `plan` +106, `reference` +25, `tokens` +35, `debug_service` +76, `situation` +96, `turn` +120, `intake` +295;
  - `navigation` +69 — зелёный после правки тестового DI (прогнан отдельно);
  - `auth` −27 и `ui_kit` −16 — golden-снимки, расхождение 0,01–0,02 %, в пакетах и секциях, которые задача не трогала. Это известный дрейф рендеринга: `badges`/`blocks` падают и на чистом `staging`. Снимки `feedback` и `patterns`, которые я переснял, проходят.
- **Сборки.**
  - `fvm flutter build ios --no-codesign --debug --dart-define=FLAVOR=dev` — собралось с `file_picker`.
  - `fvm flutter build apk --debug --dart-define=FLAVOR=dev` — **упала**: `Failed to find target with hash string 'android-37'`. Приложение требует `compileSdk = 37` (`android/app/build.gradle.kts:14`), а в SDK платформа лежит как `android-37.0`. На staging сборку не проверял.
- **Mockoon.** Через `npx @mockoon/cli` проверены `ready` со ссылкой и именем из каталога, `missing_fields`, 409 и скачивание `.docx` по ссылке (200, валидный zip). Ответ «частичный сбой» вживую не запускался.
- **На устройстве не проверено ничего** — блокер для тестировщика. Нужно пройти на обеих платформах против Mockoon, `FLAVOR=dev`:
  - SAF «Создать документ» (Android) и «Сохранить в Файлы» (iOS) для .zip и .docx;
  - отмену диалога;
  - на iOS — что в `tmp/` приложения после сохранения и отмены нет файла.
- **Харнесс** — не нужен: модель, промпт, валидатор и контракт хода не затронуты.

## Ревьюверу смотреть особо
- `FilePickerSaveService._removeExportCopy`: удаляет `Directory.systemTemp/<fileName>` на iOS. Исходим из того, что `systemTemp` = `NSTemporaryDirectory`, а имя файла у пакета совпадает с нашим. На устройстве не подтверждено.
- `PlanBloc._onDownloadRequested`: `isClosed` проверяется после await; при уходе с экрана use case бросает сборку между документами. Тест «ушли с экрана во время сборки» есть, но работу `close()` при незавершённом обработчике стоит перепроверить.
- Шаблоны Mockoon (Handlebars `switch`/`eq`) в ответе «частичный сбой» не запускались.
- Коммит `ui_kit` сам по себе не компилируется: ключ `kitDocDownloading` попал в сгенерированный словарь в следующем коммите `plan`. После squash при мерже это неважно.

## Известные ограничения / TODO
- ⏳ **продукт:** тексты sheet и тостов, включая «Документ скачан», «Для документа не хватает данных», «Не удалось скачать документ…».
- ⏳ **дизайн:** макета спиннера в строке и тоста одного документа нет. Спеки `BottomSheetScaffold` из DS в репо нет, `ActionSheet` сделан по кадру.
- `renderDocument` и `getDocumentFile` — `proposed`, ждут подтверждения бэкенда. `getDocumentFile` в коде нет, он появится в задаче S9.
- `transient_facts` не шлём (⏳ Q9): документы с паспортом, СНИЛС и реквизитами придут `missing_fields`. Статус `pending` — ⏳ Q23.
- Последовательный рендер: время растёт как N × латентность, пул запросов — потом.
- S9 — заглушка: «Дозаполнить» и «Открыть» ведут на неё.
- Android-сборка упирается в SDK окружения (см. «Проверка»).

## Исправления по ревью/тестам (итерация 1)

### Исправлено
- **Санация имени файла от бэкенда** (`04-review.md`, «Важные», п. 1). Коммит `c3a526d`.
  - Правило перенесено из `DownloadBundle.sanitizeFileName` в `common_base` как `FileNames.sanitize` (`packages/common_base/lib/src/utils/file_names.dart`, экспорт `common_base/utils.dart`). Что делает:
    - `/`, `\`, запрещённые в Windows, macOS и Android символы и управляющие (`\x00–\x1F`, `\x7F`) заменяет пробелом, схлопывает пробелы;
    - **новое:** срезает точки и пробелы по краям — `..` больше не ссылка на родителя, скрытых имён нет;
    - точки внутри имени оставляет (`ст. 5.35.1 КоАП.docx`);
    - если после санации пусто — возвращает `file`.
  - `FilePickerSaveService.save` санирует имя один раз, до вызова `file_picker`. То же имя идёт и в удаление копии в `tmp/`. Перед `delete()` добавлена проверка: удаляем, только если родитель файла — сам каталог экспорта. Защищены все вызывающие, не только S8.
  - `DownloadBundle.entryName` использует то же правило, `sanitizeFileName` удалён.
  - Тесты:
    - `file_names_test.dart` — 6 тестов: слэши, `../`, `..`, `.hidden`, точки внутри, управляющие символы, пустой результат;
    - `file_save_service_test.dart` — 2 теста:
      - имя со слэшем: в `file_picker` уходит `Жалоба ОСП.docx`, копия в каталоге экспорта удалена;
      - имя `../<соседний каталог>/victim.docx`: уходит имя без `/` и без точки в начале, файл вне каталога экспорта не тронут. На старом коде этот тест падает;
    - `download_bundle_test.dart` — `../../Жалоба/ОСП` → `01 Жалоба ОСП.docx`.
- Проверка: `fvm dart run melos run analyze` чист; `common_base` +88, domain-тесты `plan` +42 — зелёные. На устройстве не проверялось, тот же блокер, что и в основной части.

### Не исправлял в этой итерации
Задача итерации — только пункт о санации. Остальные замечания `04-review.md` не отмечены и остаются открытыми:
- тексты при `FileSaveFailure` «про интернет» (⏳ продукт);
- прерывание сборки на 401;
- правило нумерации в архиве (⏳ владелец задачи);
- номер задачи у заглушек `PlanStubAction`;
- правило 401 в Mockoon.
