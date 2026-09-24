# План реализации — AG-0013

## Подход
S6 — новый фичевый модуль `modules/turn` (там же позже S7, AG-0014) вместо заглушки
`TurnStubRoute`. API хода (`createTurn`, `getTurn`, `cancelTurn`) — `proposed` (AG-0011),
контракт не меняется.

- **Данные хода** — в доменном модуле `case_data` (D46): `getTurn`, `cancelTurn`, сущность
  `Turn`. `result` не разбирается — S7/S8 заглушки, им нужен только статус; разбор — AG-0014
  и задача плана.
- **Поллинг — domain-юзкейс со стримом** (`WatchTurnUseCase`), а не таймеры в BLoC: логика
  тестируется на `fake_async` без виджетов, «Повторить» и новый `turn_id` — перезапуск подписки
  (`restartable`), пригодится хабу S3 для идущего хода. Альтернатива «таймеры в BLoC» — меньше
  файлов, но смешивает сеть, счётчик ошибок и UI.
- **Серверное время — `RestResponse<T>(data, headers)`** из нового `RestClientService.getResponse`;
  репозиторий отдаёт `TurnSnapshot(turn, serverNow)` из заголовка `Date`. Альтернатива —
  интерцептор `ServerClock` со смещением — отвергнута: глобальное изменяемое состояние ради
  одного экрана, хуже тестируется.
- **Повтор по `Turn.input`** — sealed `TurnInput`: `MessageTurnInput` | `UnsupportedTurnInput`
  (`answers` — AG-0014). При `Unsupported` повтор недоступен — только «Вернуться к делу».
- **Скелет плана** — `PlanSkeleton` в `ui_kit` (доменный паттерн — в кит), шиммер свой на
  токенах `AlgColors`, без новых пакетов.
- **Выходы** — один `TurnRouter`; все выходы S6 заменяют S6 в стеке (`[Cases, S3|S7|S8]`).

Константы клиента: `TurnPolling.interval = 2 с`, `slowThreshold = 45 с`, `maxConsecutiveErrors = 3`.

## Шаги
1. **`packages/network` — ответ с заголовками.**
   `RestResponse<T>` (`data`, `headers`) и `RestClientService.getResponse<T>` через тот же `_request`
   и `NetworkErrorHandler`; экспорт в `network.dart`. Unit-тест: заголовки прокидываются, ошибки
   маппятся как у `get`.

2. **`case_data` — DTO и data source.**
   - `TurnUrls.turn(caseId, turnId)`, `TurnUrls.cancel(caseId, turnId)`; обновить комментарий файла.
   - `TurnResponse` (`json_serializable`, `FieldRename.snake`): `id`, `case_id`, `input`
     (`Map<String, dynamic>`), `status`, `stage`, `failure.code`, `created_at`, `completed_at`.
     Enum'ы с `@JsonValue` и `unknown` (`unknownEnumValue`). `result` не маппится.
   - `TurnsRemoteDataSource.getTurn` → `RestResponse<TurnResponse>` (через `getResponse`),
     `cancelTurn` → `TurnResponse`.

3. **`case_data` — домен и репозиторий.**
   - `Turn` (`id`, `caseId`, `status`, `stage`, `input`, `failureCode`, `createdAt`),
     `TurnSnapshot(turn, serverNow)`, `TurnStatus`, `TurnStage`, `TurnFailureCode`,
     sealed `TurnInput` (`MessageTurnInput(message)`, `UnsupportedTurnInput` с `TODO(AG-0014)`).
     Всё — `equatable`.
   - Failures: `TurnNotCancellableFailure(status)` (`409 turn_not_cancellable`, статус из
     `details.status`), `TurnNotFoundFailure` (`404 turn_not_found` / `case_not_found`).
   - `TurnRepository`: `Future<TurnSnapshot> getTurn({caseId, turnId})`,
     `Future<Turn> cancelTurn({caseId, turnId})`. Разбор кодов — в `TurnRepositoryImpl`,
     как у `409 turn_in_progress`; прочее пробрасывается (D42).
   - `serverNow` — `HttpDate.parse(headers['date'])`; нет или битый заголовок →
     `DateTime.now().toUtc()` + `logger.warning`.
   - Маппер `TurnResponse` → `Turn`; экспорты в `case_data.dart`.
   - Тесты data source и репозитория: 200, 404 (оба кода), 409 `turn_not_cancellable`,
     нет `Date`, `input` с `answers` → `UnsupportedTurnInput`, неизвестный `status`/`stage` → `unknown`.

4. **`ui_kit` — `PlanSkeleton`.**
   `GlassPanel`, три строки «номер + полосы шиммера», третий номер приглушён; геометрия — под
   карточку плана S8 (SPEC AG-0011 §5). Шиммер — свой `AnimationController` + градиент на
   `AlgColors` (база/блик шиммера). Параметр `animate` (по умолчанию `true`) — в тестах
   `false`. Секция в галерее, widget- и golden-тест.

5. **`modules/turn` — каркас модуля.**
   `pubspec` (`case_data`, `common_base`, `core_contracts`, `ui_kit`, `equatable`; dev —
   `flutter_test`, `bloc_test`, `fake_async`, `mocktail`), `analysis_options.yaml`,
   `flutter_test_config.dart`; подключить в pub workspace / melos корня и в зависимости
   `navigation`. Образец — `modules/situation`.

6. **`turn` — domain.**
   - `TurnPolling` — константы (см. «Подход»).
   - `WatchTurnUseCase({caseId, turnId})` → `Stream<TurnPollEvent>`:
     - `TurnProgress(snapshot, isSlow)` — `processing`; `isSlow = serverNow − createdAt ≥ 45 с`;
     - `TurnFinished(turn)` — любой другой статус, стрим закрывается;
     - `TurnConnectionLost` — 3 сетевые ошибки подряд, стрим закрывается; успешный ответ
       сбрасывает счётчик;
     - `TurnMissing` — `TurnNotFoundFailure`, стрим закрывается.
     Первый `GET` — сразу, дальше через `interval`. Задержка инжектится
     (`Future<void> Function(Duration)`), отмена подписки останавливает цикл.
   - `CancelTurnUseCase` → `CancelOutcome`: `TurnCancelled` | `TurnAlreadyFinished(status)`;
     сеть — `Result.failure(NoConnectionFailure)`.
   - `RestartTurnUseCase({caseId, input})` → новый `turnId`: `MessageTurnInput` →
     `createTurn` с новым `Idempotency-Key` (`UuidGenerator`); `TurnInProgressFailure` → его
     `turnId`. Для `UnsupportedTurnInput` не вызывается (BLoC прячет «Повторить»).
   - «Повторить сейчас» — в BLoC как композиция: `cancel` → (`AlreadyFinished` → результат)
     → `RestartTurnUseCase`; сбой создания после успешной отмены → S6-err с `input` отменённого
     хода, «Повторить» создаёт ход.
   - Unit-тесты на всё, поллинг — на `fake_async`: интервал 2 с, сброс счётчика, порог по
     серверному времени (в т. ч. сразу `isSlow` у старого хода), 404, отмена подписки.

7. **`turn` — presentation.**
   - `TurnBloc` (`BaseBloc`), sealed-события: `TurnStarted`, `TurnPaused`, `TurnResumed`,
     `TurnCancelTapped`, `TurnRetryTapped`, `TurnRetryNowTapped`, `TurnWaitTapped`,
     `TurnBackToCaseTapped` + внутреннее событие поллинга. Поллинг — `emit.forEach` на
     обработчике с `restartable()`; пауза отменяет подписку, возобновление перезапускает
     (первый `GET` сразу).
   - Состояние: `caseId`, `turnId`, `phase` (`waiting` | `slow` | `error`), `errorKind`
     (`failed` | `connection` | `missing` | `restartFailed`), `lastInput`, `busy`.
   - Разовые действия — команды, как `situation_command.dart`: `openResult(status)`,
     `openCase`, `showNoConnection`.
   - «Повторить» на S6-err: `failed`/`restartFailed` → новый ход по `lastInput`;
     `connection` → поллинг того же хода; `missing` — кнопки нет.
   - «Отменить»: без диалога; `TurnCancelled` → S3; `TurnAlreadyFinished` → результат по
     статусу; нет сети → тост `commonNoConnection`, поллинг идёт.
   - `TurnView` — три состояния: S6 (`PlanSkeleton`, подпись, «Отменить» `text`), S6-slow
     (заголовок, текст, `primary` «Ждать и получить уведомление», `secondary` «Повторить
     сейчас», «Отменить»), S6-err (`EmptyState` offline, «Повторить» + «Вернуться к делу»;
     при `missing` — только вторая). Без `StepProgress` и стадий (⏳ Q33).
   - `TurnScreen` (`_screen.dart`): BLoC из DI, `AppLifecycleListener` (`paused`/`hidden` →
     `TurnPaused`, `resumed` → `TurnResumed`), `PopScope` — системная «назад» → S3, ход не трогаем.
   - ARB: тексты из SPEC AG-0011 §7 (подпись S6, таймаут, текст таймаута, ошибка) и подписи
     кнопок из §5; удалить `stubTurn*`. Новых формулировок нет.
   - Тесты: `blocTest` на каждую ветку; widget-тесты на каждое состояние; golden S6,
     S6-slow, S6-err, S6-err 404 (светлая тема, D48).

8. **`turn` — DI и роутер.**
   `TurnDiModule` со скоупом экрана (`docs/code_rules/di.md`). `TurnRouter`:
   `openResult(context, {caseId, status})` (`ready`/`stop` → S8, `need_info` → S7,
   `cancelled` → S3), `openCase(context, {caseId})`.

9. **`navigation`.**
   - `TurnScreenWrapper` (`@RoutePage`, `caseId`, `turnId`) на `/turn` с `AuthGuard`;
     удалить `TurnStubScreen`/`TurnStubScreenWrapper`.
   - Заглушки S3 `CaseHubStub` (`TODO` фичи `cases`), S7 `QuestionsStub` (`TODO(AG-0014)`),
     S8 `PlanStub` (`TODO` задачи плана); тексты черновые, в ARB; у каждой выход на `/cases`.
   - `TurnRouterImpl` — все выходы `replace` S6 (стек `[Cases, S3|S7|S8]`), выходы на S3 —
     в одном методе.
   - `SituationRouterImpl.openTurn` → `TurnRoute`; регенерация `app_router.gr.dart`,
     регистрация `TurnDiModule`/роутера.

10. **Mockoon (`mockoon/alimentgo_mock.json`).**
    - `POST …/turns`: ключевое слово в `message` → `turn_id` сценария: `need_info` →
      `mock-need-info`, `stop` → `mock-stop`, `failed` → `mock-failed`, `slow` → `mock-slow`,
      `gone` → `mock-gone`, `race` → `mock-race`, иначе `mock-ready`. Существующие `busy`
      и `invalid` не трогаем.
    - `GET …/turns/mock-*` — отдельный роут на сценарий, `responseMode: SEQUENTIAL`:
      `processing` ×3 → итог. `mock-slow` — `created_at` шаблоном на −60 с; `mock-gone` — 404
      `turn_not_found`; `mock-race` — `processing`, пока не нажата отмена.
    - `POST …/cancel`: по умолчанию 200 `cancelled`; `mock-race` → 409 `turn_not_cancellable`
      со `status: ready`.
    - Сценарии — в лейблах роутов.

11. **Документы.**
    - `docs/decisions.md` — D52: серверное время из `Date` через `RestResponse`, поллинг —
      domain-юзкейс со стримом, `UnsupportedTurnInput` до AG-0014.
    - `docs/code_rules/*` — если описан `RestClientService`, добавить `getResponse`.
    - `CLAUDE.md` — строка состояния: «экран ожидания S6 `modules/turn` — AG-0013».
    - `docs/followups.md` — пуши о готовности («Ждать»), `answers` в `TurnInput` (AG-0014).

## Затрагиваемые модули и файлы
- `packages/network/lib/src/rest_client_service.dart`, новый `rest_response.dart`, `network.dart`
- `modules/case_data`: `data/turn_urls.dart`, `data/dto/turn_response.dart`,
  `data/data_source/turns_remote_data_source.dart`, `data/mapper/turn_mapper.dart`,
  `data/repository/turn_repository_impl.dart`, `domain/entities/turn*.dart`,
  `domain/failures/turn_*_failure.dart`, `domain/repository_interfaces/turn_repository.dart`,
  `di/case_di_module.dart`, `case_data.dart`, тесты
- `modules/ui_kit`: `cards/plan_skeleton.dart`, галерея, `ui_kit.dart`, тесты
- `modules/turn` — новый модуль целиком
- `modules/navigation`: `routes/app_router.dart`, `screen_wrappers/turn_screen_wrapper.dart`,
  `router_impls/turn_router_impl.dart`, `router_impls/situation_router_impl.dart`, `stubs/*`,
  `di/navigation_di_module.dart`, `pubspec.yaml`
- `packages/common_base/lib/localization/app_ru.arb`
- корневой `pubspec.yaml` (workspace, melos), `lib/app_bootstrap.dart` / `lib/di/` — если модуль
  регистрируется там
- `mockoon/alimentgo_mock.json`
- `docs/decisions.md`, `docs/followups.md`, `CLAUDE.md`

## Вне scope
- Разбор `result`, экраны S7 (AG-0014) и S8, хаб S3 (фича `cases`), чтение `active_turn_id`
  (`getCase`/`listCases` в `draft`).
- Пуши и фоновое ожидание — «Ждать» просто уводит на S3.
- Подписи стадий, `StepProgress`, «ШАГ N ИЗ 3» (⏳ Q33); тексты ошибок по `failure.code` (⏳ Q34).
- Вариант `answers` в `TurnInput` и в `createTurn` — AG-0014.
- Замена полос скелета текстом плана на месте — появится с S8.
- Перевод эндпоинтов хода в `confirmed` — после подтверждения бэкенда.

## Риски и запасные варианты
- **Один текст ошибки** вводит в заблуждение при `validation_failed`/`model_unavailable` —
  принято до ответа на Q34; `errorKind` в состоянии уже есть, тексты добавятся без переделки.
- **Бэкенд не отдаёт `Date` или отдаёт с прокси** — запасной путь на часах устройства с warning;
  при расхождении — вопрос бэкенду, openapi уже фиксирует `Date`.
- **Набор `stage` может поменяться** — `unknown` вместо падения, на экран не выводится.
- **Mockoon `SEQUENTIAL`** — счётчик общий для всех клиентов и не сбрасывается между прогонами;
  сброс — перезапуск окружения, указать в лейблах.
- **Шиммер ломает `pumpAndSettle` и golden** — `animate: false` в тестах.
- **`AppLifecycleListener` и `restartable`** — гонка паузы с ответом в полёте: ответ после
  паузы не эмитится (подписка отменена); покрыть `blocTest`.
- **Заглушки S3/S7/S8** переделываются в задачах `cases`, AG-0014 и плана — выходы собраны
  в `TurnRouterImpl`, правка в одном месте.

## Критерии готовности
- На Mockoon проходит S5 → S6 → итог по каждому ключевому слову: `ready`/`stop` → S8,
  `need_info` → S7, `failed` → S6-err → «Повторить» → новый ход, `slow` → S6-slow сразу,
  `gone` → S6-err только с «Вернуться к делу», `race` + «Отменить» → результат, а не S3.
- На устройстве: «Отменить» → S3; системная «назад» → S3 без отмены хода; авиарежим → S6-err
  после ~6 с, «Повторить» возобновляет тот же ход; «Отменить» без сети → тост, остаёмся на S6;
  сворачивание → запросов нет, возврат → `GET` сразу.
- Unit-тесты: `getResponse`, data source, репозиторий, маппер, `WatchTurnUseCase`
  (`fake_async`), `CancelTurnUseCase`, `RestartTurnUseCase`; `blocTest` на каждую ветку `TurnBloc`.
- Widget + golden: S6, S6-slow, S6-err, S6-err 404, `PlanSkeleton`.
- `fvm dart run melos run analyze` и `fvm dart run melos run test` зелёные, `analyze:ui` без
  новых `alg-ignore` без причины.
- D52 в `docs/decisions.md`, `CLAUDE.md` и `docs/followups.md` обновлены.
