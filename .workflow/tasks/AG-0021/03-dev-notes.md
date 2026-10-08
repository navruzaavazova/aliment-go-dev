# Заметки разработки — AG-0021

## Что сделано
- **Шаг 0.** Ветка `feature/AG-0021` от `staging`, 9 коммитов. Правка аналитика в `docs/api/openapi.yaml` ушла в коммит `contract:`.
- **Шаг 1, контракт (`8a9bcf3`).** В `openapi.yaml` у `CatalogItem` четыре новых поля: `purpose`, `how_to_submit`, `response_term`, `when_to_submit`. Последние два — `string | null`. Плюс правка аналитика: `MissingField`, `transient_facts`, `field_messages`. Запись **D61** в `decisions.md`, по D44 — без `contract_version`.
- **Шаг 2, Mockoon (`ccf9ded`, `ba500d0`):**
  - каталог `v4`: у всех документов паспорт-заглушка, добавлен `req_open_enforcement` с шаблоном;
  - `missing_fields` приходят объектами. `pet_arrest_accounts_property` отдаёт обязательное поле и необязательное с `affects_paragraph`. После `PATCH facts` с `debtor_profile.known_property` по этому делу рендер отдаёт `ready`, а план `mock-ready` снимает с документа «Нужны данные»;
  - `req_open_enforcement`: без `transient_facts` — 4 реквизита в двух группах, с ними — `ready`. СНИЛС `000-000-000 00` даёт 422 с `field_messages`;
  - `PATCH facts` со значением `0000` даёт 422 — с `field_messages` или без, в зависимости от поля;
  - новый маршрут `GET /documents/{id}/file` (404 и 409);
  - в `GET case` добавлен `enforcement`: пристав и ОСП для адресата;
  - в план `mock-ready` добавлен шаг 5 с `req_open_enforcement`, иначе до S9-pii на моке не дойти;
  - сценарии записаны в таблицу `docs/install.md`;
  - пути реквизитов — как в `documents-spec.md` §4.
- **Шаг 3, `reference` и `case_data` (`d81de41`):**
  - `CatalogItem` получил паспорт, все четыре поля nullable;
  - добавлены `MissingField` и `MissingFieldKind` (неизвестный вид → `unknown`). `RenderedDocumentReady` теперь несёт `documentId` и `file`, `RenderedDocumentMissingFields` — список `fields`;
  - `render(transientFacts: FactsPatch)`; новый метод `fileLink(documentId)`, ошибки `DocumentNotReadyFailure` и `DocumentNotFoundFailure`;
  - `FieldValidationFailure` — для 422 и у рендера, и у `patchFacts`;
  - `FactsPatch.fromPaths` собирает вложенный патч из точечных путей;
  - `MimeTypes` перенесён из `plan` в `common_base/utils`.
- **Шаг 4, `common_base` (`7448471`).** `ShareFileService` и `TempShareFileService`: файл пишется в `<tmp>/share/`, затем открывается share sheet. `delete()` убирает последний файл, `purge()` — всю папку. Сбой → `ShareFailure`. Сервис зарегистрирован фабрикой в `CoreDiModule`.
- **Шаг 5, `modules/documents` (`076dff4`).** Новый пакет:
  - домен: `LoadDocumentUseCase`, `SaveFieldsUseCase`, `RenderDocumentUseCase`, `FetchDocumentFileUseCase`, `SaveDocumentUseCase`, `ShareDocumentUseCase`; проверка полей — `DocumentFields`;
  - `DocumentBloc` с фазами `loading`, `loadError`, `wait`, `fill`, `building`, `ready`;
  - `DocumentView` с виджетами паспорта и формы;
  - DI-модуль экрана и `DocumentRouter`;
  - 31 строка в ARB, у временных пометка ⏳ Q50.
- **Шаги 7–8, `navigation` и `plan` (`738b0a6`):**
  - роут `/document` под `authGuard`;
  - `PlanRouter.openDocument` передаёт шаг и возвращает `Future<bool>`. Шаг находится по первому вхождению документа — одна точка для строки, тоста «Открыть» и «Дозаполнить»;
  - строка «шаблон готовится» нажимается и ведёт на S9-wait;
  - `PlanRefreshRequested` вместе с `LoadPlanUseCase.forget()` перечитывают план без скелета;
  - добавлен flow-тест.
- **Шаг 9 — тесты**, счётчики — в разделе «Проверка».
- **Шаг 10 — документация (`341dcb7`):**
  - `design-documentation.md` — S9 и ссылки на него из S8;
  - `documents-spec.md` — новый §5;
  - `open-questions.md` — Q50–Q52, обновлён Q9;
  - `followups.md` — §16;
  - `design.md` — `DocRow`;
  - сноска D61 в D21;
  - `CLAUDE.md`.

## Отклонения от плана
| Пункт плана | Что сделано вместо | Почему |
|---|---|---|
| `BuildDocumentUseCase`: patch → render → байты одним юзкейсом | Два юзкейса, `SaveFields` и `RenderDocument`; последовательность ведёт BLoC и помнит отправленный снимок (`sent`) | Только BLoC знает, что `PATCH` уже прошёл: повтор после упавшего рендера шлёт только рендер |
| После сборки сразу скачать байты | Байты качаются при первом «Скачать» или «Поделиться», и для документа, открытого сразу готовым, тоже | Нет лишнего запроса; свежесть ссылки проверяется в момент, когда она нужна |
| Новая ссылка только при `expiresAt < now` | И при `403` от хранилища | Если часы устройства и сервера расходятся, ссылка может протухнуть раньше срока |
| `share({…, mimeType, …})` | Без `mimeType` | `ShareService.shareFiles` принимает только пути, тип определяется по `.docx` |
| `ButtonPair` в S9-ready | `StickyActionBar` с `companion` | У панели кита сопровождающая кнопка уже есть |
| Выключенная «Сформировать» — `primary` (SPEC §4) | `primaryGlow` с `onTap: null` | В ките `assert`: главное действие `StickyActionBar` бывает только `primaryGlow` (правило 4). Выключенный вид рисует кит |
| `InfoBanner` «Шаблона пока нет» | `GlassPanel` с заголовком и текстом | Так в макете (`#s9wait`) |
| В S9-ready полей нет | После сборки поля остаются; если документ открылся сразу готовым — полей нет | Иначе нельзя «правка поля в ready → S9-filled» |
| Поля «Серия и номер» + «Дата выдачи» в строку (макет) | Столбиком | В `MissingField` нет признака пары, ⏳ Q51 |
| `DocumentRouter.back` через `maybePop` | `pop` | У S9 `PopScope(canPop: false)`: `maybePop` снова вызывал «назад», приложение зависало в бесконечном цикле (нашёл flow-тест) |
| Шаг 1 в плане — только `reference` и `case_data` | Ещё правка в `intake` | Ветка `catch` для `FieldValidationFailure` в `IntakeSyncServiceImpl`: 422 от `patchFacts` теперь приходит этим типом, без неё анкета понизила бы «наш баг» с `error` до `info` |
| — | Шаг 5 в плане `mock-ready` | Без него до S9-pii на моке не дойти |

## Ключевые решения
- **N в пилюле «НУЖНЫ ДАННЫЕ · N ПОЛЕЙ»** — число обязательных полей из ответа бэкенда. Пока документ не собран, N не убывает. Так на кадре S9-filled: поле заполнено, а пилюля всё ещё «1 ПОЛЕ».
- **`ShareFileService` — один экземпляр на экран.** DI-модуль отдаёт один и тот же сервис `ShareDocumentUseCase` и блоку: юзкейс пишет файл, блок удаляет его в `close()`. В корне сервис зарегистрирован фабрикой, потому что помнит путь последнего файла.
- **Маскирование ПДн.** `toString` у `DocumentState`, `DocumentFieldChanged`, `SaveFieldsParams`, `RenderDocumentParams` и `DocumentBytes` печатает только пути, счётчики и размеры, но не значения. Значения всех полей тоже скрыты, не только реквизитов: в обычных полях тоже ПДн (место работы и т. п.). `props` значения содержат — иначе BLoC не перерисует экран.
- **Параллельная загрузка в `LoadDocumentUseCase`.** Сделана через `_settle` (значение или `AsyncError`), а не через `.wait` с `ParallelWaitError`, потому что `avoid_catching_errors` запрещает ловить `Error`. Если упали и дело, и рендер, наверх уходит ошибка дела.
- **Значения в `facts`:** дата — ISO через `DateOnlyJson.formatDate`, число — `int`, текст — `trim`. Пустое необязательное поле не отправляется вообще.
- **Ответ 422 от `PATCH` или рендера** превращается в `FieldRejected(text | null)` у каждого пути из `fields` и `field_messages`. Тоста нет, рендер после 422 от `PATCH` не вызывается.
- **Мок `pet_arrest_accounts_property`** запоминает `PATCH` глобальной переменной Mockoon (`setGlobalVar` / `getGlobalVar`) по `case_id`. Флаг ставится только при `bodyRaw 'debtor_profile.known_property'`: хелпер `body` возвращает `SafeString`, который в `#if` всегда истинен, а `includes (bodyRaw)` не работает.

## Затронутые файлы
- Контракт и документация: `docs/api/openapi.yaml`, `docs/decisions.md` (D61, сноска в D21), `docs/design-documentation.md`, `docs/design.md`, `docs/documents-spec.md` (§5), `docs/open-questions.md` (Q9, Q50–Q52), `docs/followups.md` (§16), `docs/install.md`, `CLAUDE.md`.
- `mockoon/alimentgo_mock.json`.
- `modules/reference`: `data/dto/catalog_response.dart` (+ `.g`), `data/mapper/catalog_mapper.dart`, `domain/entities/catalog.dart`, тесты, `test/support/catalog_fixture.dart`.
- `modules/case_data`:
  - сущности: `domain/entities/{missing_field,rendered_document,facts_patch}.dart`;
  - ошибки: `domain/failures/{field_validation,document_not_ready,document_not_found}_failure.dart`;
  - интерфейсы: `domain/repository_interfaces/{document,case}_repository.dart`;
  - DTO и мапперы: `data/dto/document_response.dart` (+ `.g`), `data/mapper/{document_mapper,field_validation_mapper}.dart`;
  - источники и URL: `data/data_source/documents_remote_data_source.dart`, `data/document_urls.dart`;
  - репозитории: `data/repository/{document,case}_repository_impl.dart`;
  - `case_data.dart`, тесты (новый `test/domain/facts_patch_test.dart`).
- `modules/intake`: `data/service/intake_sync_service_impl.dart` и его тест.
- `packages/common_base`: `src/services/share_file_service.dart` (новый), `services.dart`, `src/utils/mime_types.dart` (перенесён из `plan`), `utils.dart`, `localization/app_ru.arb` и сгенерированная локализация, тест `test/services/share_file_service_test.dart`; `lib/di/core_di_module.dart` приложения.
- `modules/documents/**` — новый пакет; корневой `pubspec.yaml` (workspace и зависимость).
- `modules/navigation`: `routes/app_router.dart` (+ `.gr`), `screen_wrappers/document_screen_wrapper.dart`, `router_impls/{document,plan}_router_impl.dart`, `pubspec.yaml`, `test/routes/{plan_flow,app_router}_test.dart`, `test/support/pump_navigation.dart`.
- `modules/plan`:
  - роутер и BLoC: `router/plan_router.dart`, `presentation/bloc/plan_{bloc,command,event}.dart`;
  - экран: `presentation/plan_view.dart`;
  - домен: `domain/usecases/{load_plan,download_document,download_plan_documents}_use_case.dart`, `domain/entities/plan_screen_data.dart`;
  - тесты и `test/support/plan_harness.dart`.

## Проверка
- **`fvm dart run melos run analyze`** — чисто: analyzer, dcl, bloc_lint, l10n; проверка кита — 562 файла.
- **`fvm dart run melos run test`:**

  | Пакет | Тестов | Итог |
  |---|---|---|
  | `core_contracts` | 30 | зелёный |
  | `alimony_core` | 47 | зелёный |
  | `network` | 75 | зелёный |
  | `case_data` | 88 | зелёный |
  | `reference` | 34 | зелёный |
  | `documents` | 68 | зелёный |
  | `common_base` | 95 | зелёный |
  | `debug_service` | 76 | зелёный |
  | `tokens` | 35 | зелёный |
  | `plan` | 119 | зелёный |
  | `navigation` | 79 | зелёный |
  | `situation` | 115 | зелёный |
  | `turn` | 120 | зелёный |
  | `intake` | 411 | зелёный |
  | `auth` | −27 | известный дрейф golden-снимков |
  | `ui_kit` | −16 | известный дрейф golden-снимков |

  - **`navigation`:** два падения в общем прогоне — тест графа маршрутов без `/document`, исправлен; пакет перепроверен отдельно — 79 зелёных.
  - **`auth`, `ui_kit`:** задача эти пакеты не трогала, на чистом `staging` те же 16 падений `ui_kit`. В общем прогоне в `ui_kit` падали и не-golden тесты, в изоляции они зелёные: похоже на флак параллельного запуска.
- **`documents`, разбивка:**
  - домен — 30: проверка полей, загрузка, свежесть ссылки, юзкейсы действий;
  - BLoC — 21;
  - widget — 12: 8 состояний SPEC, а также 422, ошибка открытия, правка в ready, системная «назад»;
  - golden — 5: `missing`, `pii`, `ready`, `wait`, `narrow_doubled` 360 × 640 с удвоенным текстом; светлая тема (D48), снимки сверил с кадрами макета глазами.
- **Mockoon:** все новые сценарии прогнаны curl-запросами против `@mockoon/cli@9.9.0` (та же версия, что в Dockerfile): каталог v4, S9-pii с телом и без, оба 422, флаг `pet_arrest` по делу, план до и после, `getDocumentFile` 200/404/409.
- **На устройстве — не прогнано.** Для тестировщика это блокер. Не проверено:
  - системный «Сохранить» на iOS и Android;
  - share sheet и якорь на iPad;
  - удаление временного файла на реальной ФС;
  - вёрстка на 360 × 640 на живом устройстве;
  - сквозной сценарий против Mockoon в `FLAVOR=dev`.
- **Харнесс** не нужен: промпт, валидатор и контракт хода задача не трогает.

## Ревьюверу смотреть особо
- **Реквизиты, запрет 2.** Проверить, что `transient` уходят только в `RenderDocumentParams.transientValues` и никогда в `SaveFieldsParams`: `DocumentFields.values(transient: …)` и тест «реквизиты — только в transient_facts». И что `toString` везде маскирует значения. Тела запросов логирует только `LogInterceptor` при `config.isDebug` (D39).
- **`DocumentBloc._onBuildTapped`** — порядок `PATCH` → рендер и снимок `sent`; `isClosed` после каждого `await`.
- **`DocumentRouterImpl.back` через `pop`** обходит `PopScope` намеренно. Во время сборки «назад» не пускает сам BLoC.
- **`FetchDocumentFileUseCase`** обновляет ссылку и при `403` (`NetworkFailure.statusCode`): хранилище без кода ошибки отдаёт `UnauthorizedFailure(403)`.
- **`intake`** — новая ветка `on FieldValidationFailure` в `IntakeSyncServiceImpl`.
- **Отступления от SPEC:** `primaryGlow` у выключенной кнопки; поля остаются видны после сборки; N в пилюле не убывает по мере ввода.

## Известные ограничения / TODO
- На устройстве не проверено (см. «Проверка»).
- Тексты-черновики S9 ждут продукта — Q50. Виды ввода и пары полей — Q51. Подтверждение бэкенда и `transient_facts` без логов — Q52.
- Отложено в `followups.md` §16:
  - подписка на шаблон (S9-wait-subscribed);
  - S9-submitted и «Отметить» — AG-0022;
  - превью и «Приложите»;
  - реакция S8 на `Plan.stale`.
- Флаг в моке `pet_arrest_accounts_property` живёт до перезапуска Mockoon. На общем QA-сервере (D57) после первой сборки документ этого дела у всех `ready`.
- Старый кэш каталога (до v4) показывает паспорт без «Зачем», «Как подать» и срока, пока не истечёт TTL кэша. Это ожидаемо: поля nullable.
- Временный файл «Поделиться» удаляется при уходе с экрана и при следующем открытии S9. Если приложение убили, а S9 больше не открывали, файл лежит в `tmp/`, пока его не почистит ОС.
