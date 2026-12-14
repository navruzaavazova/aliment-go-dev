# Заметки разработки — AG-0059

> Мини-задача (решение пользователя 14.12): анализ и план согласованы в чате, отдельных `01-analysis.md` и
> `02-plan.md` нет. Ветка `tech/AG-0059` от `staging` (`d88dc2a`), коммит `6c02f31`.

## Что сделано
- **Mockoon, `GET cases` (дефолтный вариант).** Условие показа 13 демо-дел `blk-*` было `MOCKOON_BLK_CASES == yes`.
  Теперь: заголовок `X-Demo-Cases: on` — показать, `off` — скрыть, заголовка нет — как переменная. Через
  `setVar`/`getVar` (уже используются в моке), без хелперов `or`/`and`/`not`, которых в файле нет. Описание варианта
  обновлено. Ветка `else` («Ждём ответа») — без изменений.
- **`debug_service`:**
  - `DebugConfig.showDemoCases` (по умолчанию `true` — как на Render), ключ `debug_show_demo_cases`, чтение и запись;
  - `DemoCasesInterceptor` — ставит `X-Demo-Cases: on|off`, выбор читает из хранилища на каждый запрос;
    `isEnabled` — дебаг доступен и флейвор `dev` (как `MockDataPolicy`): в prod заголовка нет;
  - регистрация в `DebugDiModule`, экспорт из `debug_service.dart`, подключение к основному `Dio` в `core_di_module`
    (не к `FileDownloader`: файлам заголовок не нужен);
  - секция «ДАННЫЕ»: второй свитч «Демо-дела спецблоков» с подсказкой; у обоих свитчей ключи
    (`DataSection.mocksSwitchKey`, `demoCasesSwitchKey`); `DemoCasesToggledEvent` и обработчик в `DebugBloc`.
- **Рестарт без разлогина при том же сервере.** `AppRestarter.restart({bool keepSession = false})`: `DebugBloc`
  передаёт `keepSession: true`, когда эффективный адрес черновика равен текущему (демо-дела, прокси, моки, явный
  выбор того же адреса). `AppRestarterImpl` тогда токены не чистит. Смена сервера и «Сбросить сессию»
  (`DebugSessionReset`, вызов без аргумента) — как раньше.
- **Документация:** `docs/install.md` (раздел дебаг-меню, строка `GET cases`, абзац про Render), комментарий
  в `render.yaml`, строка `debug_service` в `CLAUDE.md`, комментарий `app_bootstrap.dart`.

## Отклонения от плана
- **Номер задачи:** AG-0058 уже занят веткой другой сессии (D96, стек бэкенда) — взят AG-0059.
- **Сверх просьбы:** рестарт без очистки сессии при том же сервере — без него каждое переключение демо-дел
  разлогинивало бы. Касается и прокси, и моков; смена сервера разлогинивает по-прежнему.

## Ключевые решения
- Заголовок от устройства, а не глобальная переменная мока: переключатель не меняет список у других (у клиента на
  Render), отдельного эндпоинта мока нет.
- Заголовок важнее переменной окружения: на Render (`yes`) его можно скрыть, локально (без переменной) — показать.
- Существующий свитч «Встроенные моки» (`useMocks`) не тронут: фичи его не читают (заготовка olamiz).

## Затронутые файлы
- `mockoon/alimentgo_mock.json` (2 строки), `render.yaml`
- `modules/debug_service/lib/`: `domain/entities/debug_config.dart`, `domain/services/app_restarter.dart`,
  `data/storage/debug_storage_key.dart`, `data/storage/debug_config_storage_impl.dart`,
  `data/network/demo_cases_interceptor.dart` (новый), `di/debug_di_module.dart`, `debug_service.dart`,
  `presentation/screen/bloc/debug_{bloc,event}.dart`, `presentation/screen/widgets/data_section.dart`
- `lib/core/app_restarter_impl.dart`, `lib/di/core_di_module.dart`, `lib/app_bootstrap.dart`
- Тесты: `debug_service` — `demo_cases_interceptor_test.dart` (новый), `debug_config_test`,
  `debug_config_storage_impl_test`, `debug_bloc_test`, `data_section_test`; `test/core/app_restarter_impl_test.dart`
- `docs/install.md`, `CLAUDE.md`, `.workflow/tasks/AG-0059/`

## Проверка
- Mockoon живьём (`mockoon/cli:9.9.0` в Docker): переменная есть / нет × заголовок нет / `on` / `off` — 13 демо-дел
  или «Ждём ответа» во всех шести сочетаниях как задумано; заголовок в нижнем регистре тоже работает.
- `modules/debug_service` — 90 ✓; приложение (`fvm flutter test`) — 50 ✓; `tool/contract_test` — 42 ✓.
- `fvm dart run melos run analyze` — exit 0; `dart format` по изменённым файлам — без изменений.
- Golden дебаг-меню не изменился: секция «ДАННЫЕ» ниже кадра снимка (700 лог. px), свитч покрыт widget-тестами.
- На устройстве не прогонялось.

## Ревьюверу смотреть особо
- `DebugBloc._onApplyPressed` — сравнение адресов для `keepSession` (явный выбор адреса пресета флейвора — тот же
  сервер).
- Мок: порядок `setVar` — заголовок перекрывает переменную.

## Известные ограничения / TODO
- **Render:** кнопка заработает на Render после выкладки нового мока (мерж в `staging` и деплой); до этого Render
  отвечает старым моком и заголовок игнорирует.
- **Спека:** `spec/docs/backend/mocks.md` упоминает только `MOCKOON_BLK_CASES` — добавить заголовок следующим PR
  в репозиторий спеки.
- Тестировщику: на устройстве (dev-сборка, Mockoon) — свитч выкл → «Применить» → в «Мои дела» нет 13 дел `blk-*`,
  сессия не сброшена; вкл → дела вернулись; смена сервера по-прежнему разлогинивает.
