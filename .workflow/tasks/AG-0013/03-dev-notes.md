# Заметки разработки — AG-0013

Ветка `feature/AG-0013` от `feature/AG-0012` (AG-0012 в `staging` ещё не влит, S6 опирается
на его гвард `/turn`). Восемь коммитов по шагам плана, 91 файл, +5568 / −218.

## Что сделано

1. **`packages/network` — ответ с заголовками** (шаг 1). `RestResponse<T>` (`data`, `headers`,
   `header(name)` без учёта регистра) и `RestClientService.getResponse<T>` через тот же `_request`
   и `NetworkErrorHandler`. Разбор тела вынесен в `_parse`, `get` и `getResponse` идут одним путём.
2. **`case_data` — ход в домене и данных** (шаги 2–3). `TurnUrls.turn` / `.cancel`; DTO
   `TurnResponse` + `TurnFailureResponse` (`result` и `index` не маппятся); сущности `Turn`,
   `TurnSnapshot`, `TurnStatus`, `TurnStage`, `TurnFailureCode`, sealed `TurnInput`; ошибки
   `TurnNotCancellableFailure`, `TurnNotFoundFailure`; `TurnRepository.getTurn` / `.cancelTurn`
   с разбором `409 turn_not_cancellable` и `404`; серверное время из `Date`.
3. **`ui_kit` — `PlanSkeleton`** (шаг 4): три шага геометрии карточки плана S8, третий номер
   приглушён, шиммер на `AlgColors.shimmerBase/shimmerHi`, параметр `animate`. Секция в галерее,
   widget- и golden-тест.
4. **`modules/turn` — новый модуль** (шаги 5–8): `TurnPolling` (2 с / 45 с / 3 ошибки),
   `WatchTurnUseCase`, `CancelTurnUseCase`, `RestartTurnUseCase`, `TurnBloc` с тремя состояниями,
   `TurnView`, `TurnScreen`, `TurnDiModule`, интерфейс `TurnRouter`.
5. **`navigation`** (шаг 9): `/turn` ведёт на настоящий экран, `TurnScreenWrapper`,
   `TurnRouterImpl`, заглушки S3 / S7 / S8 (`ResultStubScreen` + три враппера) на `/case`,
   `/questions`, `/plan` — все под `AuthGuard`. `TurnStubScreen` и его враппер удалены.
6. **Mockoon** (шаг 10): ключевое слово в `message` выбирает сценарий, `GET` хода отдаёт
   `processing` ×3 и итог, отмена — `200` либо `409` у гонки.
7. **Документы** (шаг 11): D52 в `docs/decisions.md`, строка состояния и структура в `CLAUDE.md`,
   §11 в `docs/followups.md`, строка `PlanSkeleton` в `docs/design.md`, Q33 и Q34
   в `docs/open-questions.md`, уточнение про `Date` в `docs/api/openapi.yaml`.

## Отклонения от плана

| Пункт плана | Что сделано вместо | Почему |
|---|---|---|
| Шаг 6: поллинг — `async*`, задержка инжектится (`Future<void> Function(Duration)`) | Цикл на `StreamController`, пауза — `Timer` + `Completer`, гасится в `onCancel` | У `async*` отмена подписки не останавливает тело: генератор доживал до следующего `yield` и успевал сделать лишний `GET` — на каждом сворачивании приложения. `Future.delayed` к тому же оставлял висящий таймер: тесты навигации падали на «A Timer is still pending». Инжекция задержки не нужна — `fake_async` двигает `Timer` сам |
| Шаг 7: поллинг — `emit.forEach` на обработчике с `restartable()` | Ручная подписка `StreamSubscription` + внутреннее событие `TurnPollReceived` | `restartable` снимает подписку только при новом событии того же типа, а паузе в фоне нужно снять её без перезапуска. `emit` вне обработчика запрещён, поэтому события стрима возвращаются в блок событием |
| Шаг 7: состояние с полем `busy` | `isBusy` + `isPaused`, ошибка разложена на `phase` + `errorKind` | `TurnPhase` (`waiting`/`slow`/`error`) отвечает за вид экрана, `TurnErrorKind` — за поведение «Повторить»; в одном поле это не совмещается |
| Шаг 4: `PlanSkeleton` по `design.md` §5.2 — скелет **и** список стадий | Только скелет | Подписей под `stage` не существует (⏳ Q33). Расхождение с документом закрыто в самом `docs/design.md`: строка `PlanSkeleton` помечена «✅ AG-0013 — только скелет» |
| — | Добавлена строка S6-err «Анкета и описание сохранены — заполнять заново не придётся» | Есть в SPEC AG-0011 §5, в анализе её не было; согласовано с владельцем до реализации |
| — | Содержимое ожидания центрируется (`LayoutBuilder` + `ConstrainedBox`) | SPEC §5 «содержимое по центру экрана»; первый снимок показал прилипание к верху |

## Ключевые решения

- **`TurnStatus` несёт `wire` и `fromWire`, а не `@JsonValue`.** Статус приходит из двух мест —
  тела ответа и `details.status` у `409 turn_not_cancellable`, и второе генератору не видно.
  В DTO он подключён через `@JsonKey(fromJson: TurnStatus.fromWire)`. У `TurnStage`
  и `TurnFailureCode` остался обычный `@JsonValue` — они разбираются только из тела.
- **`404 turn_not_found` и `404 case_not_found` — одна ошибка** `TurnNotFoundFailure`: для экрана
  разницы нет, повторять нечего в обоих случаях.
- **Любая ошибка `GET`, кроме `404` и `401`, считается «связь моргнула»** — включая `5xx`
  и `ParseFailure`: ход на сервере жив, следующий запрос его застанет. `401` пробрасывается наверх
  в общий поток истёкшей сессии.
- **«Повторить сейчас» не переиспользует обработку исхода отмены.** У «Отменить» успешная отмена
  уводит на дело, у «Повторить сейчас» — нет, поэтому исход разбирается отдельно
  (`_onRetryNowTapped`), иначе экран уезжал бы на S3 вместо запуска нового хода.
- **Незнакомый `TurnStatus.unknown` ведёт на результат, а не на ошибку**: раз статус не
  `processing`, ход кончился; в роутере `unknown` попадает на заглушку дела, где видно,
  что с ним стало.
- **Ввод для повтора хранится в состоянии** (`state.input`), пополняется из каждого ответа
  поллинга, в том числе из `TurnFinished(failed)`. Нет ввода или он `UnsupportedTurnInput` →
  `errorKind = missing`, кнопка «Повторить» не показывается.
- **Экран не отменяет ход при уходе**: `PopScope(canPop: false)` шлёт `TurnBackToCaseTapped`,
  роутер заменяет стек на `[список дел, дело]`, ход продолжается на сервере.
- **Скелет декоративен** — обёрнут в `ExcludeSemantics`: озвучивать пустые полосы нечем,
  состояние ожидания читает подпись под ним.

## Затронутые файлы

- `packages/network`: `src/rest_response.dart` (новый), `src/rest_client_service.dart`,
  `network.dart`, `test/rest_client_service_test.dart`
- `modules/case_data`: `data/turn_urls.dart`, `data/dto/turn_response.dart`,
  `data/mapper/turn_mapper.dart`, `data/data_source/turns_remote_data_source.dart`,
  `data/repository/turn_repository_impl.dart`, `domain/entities/turn*.dart`,
  `domain/failures/turn_not_*.dart`, `domain/repository_interfaces/turn_repository.dart`,
  `di/case_di_module.dart`, `case_data.dart`, тесты data source и репозитория
- `modules/ui_kit`: `cards/plan_skeleton.dart` (новый), `ui_kit.dart`,
  `gallery/sections/patterns_section.dart`, `test/patterns/*` (+ перерисованные goldens секции)
- `modules/turn`: весь модуль (новый) — domain, presentation, DI, роутер, 63 теста, 4 golden
- `modules/navigation`: `routes/app_router.dart` (+ `app_router.gr.dart`),
  `screen_wrappers/turn_screen_wrapper.dart`, `screen_wrappers/{case_hub,questions,plan}_stub_screen_wrapper.dart`,
  `stubs/result_stub_screen.dart`, `router_impls/turn_router_impl.dart`,
  `router_impls/situation_router_impl.dart`, `pubspec.yaml`, тесты графа и флоу S5.
  Удалены `stubs/turn_stub_screen.dart` и `screen_wrappers/turn_stub_screen_wrapper.dart`
- `packages/common_base/lib/localization/app_ru.arb` (+ сгенерированная локализация)
- `pubspec.yaml` (workspace и зависимость `turn`), `mockoon/alimentgo_mock.json`
- `CLAUDE.md`, `docs/decisions.md`, `docs/followups.md`, `docs/design.md`,
  `docs/open-questions.md`, `docs/api/openapi.yaml`

## Проверка

- **analyze:** `fvm dart run melos run analyze` — чист. `analyze:bloc` 0 issues / 707 файлов,
  `analyze:l10n` — генерация совпадает с ARB, `analyze:ui` — 410 файлов, хардкода цветов, шрифтов
  и голого Material нет. Новых `alg-ignore` не добавлено.
- **test:** `fvm dart run melos run test`. Зелёные: `network` 69, `case_data` 30, `turn` 63,
  `navigation` 63, `intake` 267, `situation`, `alimony_core`, `core_contracts`, `common_base`,
  `tokens`, `auth` — 270 пройдено.
  **Красные и не от этой задачи:** golden-снимки `auth` (27) и `ui_kit` (16) — пиксельные диффы
  0.00–0.02 % (14–201 пиксель). Проверено: те же тесты падают на `feature/AG-0012` без правок
  этой задачи (для `ui_kit` — через `git stash`, для `auth` — прогоном в worktree на AG-0012).
  Похоже на дрейф рендеринга в окружении; перегенерировать их в этой задаче не стал.
- **Goldens, перерисованные осознанно:** `modules/ui_kit/test/patterns/goldens/patterns_{light,dark,large_text}.png`
  — в секцию паттернов добавлен образец `PlanSkeleton`, снимки секции меняются всегда.
  Высота корпуса в этих тестах поднята (переполнение), пумп переведён на `settle: false` —
  в секции живёт бесконечный шиммер.
- **На устройстве: не прогонялось ничего.** Ни Mockoon-сценарии, ни отмена без сети, ни авиарежим,
  ни сворачивание. Для тестировщика это блокер: все пункты «Критериев готовности» плана про живое
  поведение — на нём. Моки написаны, но живьём по ним никто не ходил.
- **Харнесс:** не запускался и не требуется — задача не трогает промпт, `TurnValidator` и контракт
  (эндпоинты хода описаны в AG-0011, версия контракта не менялась).

## Ревьюверу смотреть особо

- **`WatchTurnUseCase`** (`modules/turn/lib/domain/usecases/watch_turn_use_case.dart`) — самое
  нетривиальное место: ручной `StreamController`, флаг `isCancelled`, гасимая пауза и три выхода
  из цикла. Проверки после `await` (`if (isCancelled) return`) убирают гонку «ответ пришёл после
  отмены», но глазами это стоит перечитать.
- **`TurnBloc._onRetryNowTapped` и `_restart`** — композиция «отмена → новый ход» с двумя
  разными исходами отмены и отдельной веткой на сбой создания (`restartFailed`).
- **Разбор `409` в `TurnRepositoryImpl.cancelTurn`**: `TurnNotCancellableFailure` бросается изнутри
  `_guardNotFound`, то есть проходит сквозь него как не-`ServerFailure`. Работает, но вложенность
  try/catch читается не с первого раза.
- **Серверное время**: `HttpDate.parse` ловит только `HttpException`. Если бэкенд пришлёт `Date`
  в неожиданном формате, который `HttpDate` разберёт как-то иначе, порог «дольше обычного»
  поедет молча.
- **`TurnStatus.fromWire`** — единственное место, где значение провода живёт в поле enum,
  а не в `@JsonValue`. Если это не нравится — альтернатива была: дублировать литералы.
- **Guard на заглушках S3/S7/S8**: я поставил `AuthGuard` на все три новых роута и поправил
  `app_router_test` (раньше он требовал ровно один защищённый роут). Если по задумке заглушки
  должны быть открыты — это к обсуждению.
- **Mockoon `SEQUENTIAL`**: счётчик ответов общий на всех клиентов и сбрасывается только
  перезапуском окружения. Указано в документации роутов.

## Известные ограничения / TODO

- **Пушей нет.** «Ждать и получить уведомление» просто уводит на дело, а текст обещает
  уведомление — задача пушей (`docs/followups.md` §11).
- **Ход с `answers` повторить нельзя** (`UnsupportedTurnInput`): на S6-err у такого хода остаётся
  только «Вернуться к делу» — AG-0014.
- **Возврат к идущему ходу по `CaseSummary.active_turn_id`** не реализован: `getCase`
  и `listCases` в `draft`. S6 открывается только по паре `case_id` + `turn_id`.
- **Стадий на экране нет** (⏳ Q33), **текст ошибки один на все причины** (⏳ Q34) — при
  `validation_failed` пользователю предлагается «проверить интернет», хотя сеть ни при чём.
  `errorKind` в состоянии уже есть: тексты добавятся без переделки.
- **Заглушки S3, S7 и S8** и их роуты — временные; все выходы S6 собраны в `TurnRouterImpl`.
- **Эндпоинты хода остаются `proposed`** — в `confirmed` переводит бэкенд, когда подтвердит
  в том числе `Date` как источник серверного времени и набор значений `stage`.
