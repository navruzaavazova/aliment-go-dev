# План реализации — AG-0002

## Подход
Переносим корневую инфраструктуру olamiz (`.fvmrc`, секция `melos:` в `pubspec.yaml`, `analysis_options.yaml`)
почти 1:1, выкидывая olamiz-специфику. Отклонения от olamiz — только там, где его конфиг физически
не запускается на пустом workspace (проверено в песочнице на Flutter 3.47.2 / melos 8.6.0 / DCL 4.3.0):

| Факт | Следствие |
|---|---|
| melos 8.6.0 работает без секции `workspace:`, корень пакетом не считает | секцию `workspace:` не заводим (как в анализе) |
| `exec`-скрипты с `packageFilters` без подходящих пакетов падают `NoPackageFoundScriptException` | `test` пока = только `fvm flutter test`; `test:dart` / `test:flutter` объявлены, но в цепочку не входят |
| `dart_code_linter:metrics analyze … packages modules` падает: `packages doesn't exist` | `analyze:dcl` пока по `lib test` |

Обе урезки помечаются `# TODO(AG-0003): …` в конфиге и строкой в followups §1; полная цепочка
возвращается с первым пакетом (`core_contracts`, чистый Dart — сразу даёт и `test:dart`, и `packages`).

Отвергнуто: `|| true` / обёртки «если папка есть» — глушат настоящие падения ради временной асимметрии
на одну задачу; фиктивный пакет — шум.

Принятые по умолчанию (вопросы из обсуждения, ответа не было — взяты предложения планировщика):
- путь SDK в `.vscode/settings.json` — `.fvm/flutter_sdk` (симлинк, не устаревает при смене версии),
  а не `.fvm/versions/3.47.2`, как в olamiz;
- `bloc_test`, `mocktail` сейчас не добавляем — придут с первым блоком / моком.

## Шаги
1. **FVM.** `fvm use 3.47.2` → `.fvmrc` = `{"flutter": "3.47.2"}`, `.fvm/flutter_sdk` указывает на 3.47.2.
   `.gitignore` уже содержит `.fvm/` — не трогаем. `.vscode/settings.json`:
   `"dart.flutterSdkPath": ".fvm/flutter_sdk"`. `.idea` в `.gitignore` — путь SDK там правится локально, в план поставки не входит.
2. **`pubspec.yaml` корня** (образец — olamiz `pubspec.yaml`):
   - `description` — осмысленное описание по-русски (по образцу olamiz), комментарии `flutter create` убрать;
   - `environment.sdk: ^3.13.2`;
   - `dependencies`: `flutter`, `cupertino_icons: 1.0.9` (точный пин);
   - `dev_dependencies` — точные пины: `flutter_test` (sdk), `flutter_lints: 6.0.0`, `dart_code_linter: 4.3.0`,
     `bloc_lint: 0.4.2`, `bloc_tools: 0.1.0-dev.24`, `melos: 8.6.0`;
   - без секции `workspace:`;
   - секция `melos:` — `sdkPath: .fvm/flutter_sdk` и скрипты olamiz **без** `analyze:l10n`, `analyze:ui`:
     - `analyze` = `analyze:dart && analyze:dcl && analyze:bloc`;
     - `analyze:dart` — `fvm dart analyze --fatal-infos .`;
     - `analyze:dcl` — `fvm dart run dart_code_linter:metrics analyze lib test --fatal-warnings --fatal-style --fatal-performance --no-congratulate` + `# TODO(AG-0003): добавить packages modules с первым пакетом — несуществующая папка роняет CLI`;
     - `analyze:bloc` — `fvm dart run bloc_tools:bloc lint .`;
     - `format`, `gen`, `l10n` — 1:1 из olamiz (включая комментарий про `--delete-conflicting-outputs`);
     - `test:dart`, `test:flutter` — 1:1 из olamiz;
     - `test` — `fvm flutter test` + `# TODO(AG-0003): вернуть test:dart && test:flutter — на пустом workspace melos падает NoPackageFoundScriptException`.
   - `pubspec.lock` удалить и собрать заново `fvm flutter pub get` (он от 3.41.9).
3. **`analysis_options.yaml`** — копия olamiz, затем:
   - шапка-комментарий 1:1 (единственный источник правил, пакеты — через `include`, `flutter analyze` плагины не запускает);
   - `metrics-exclude`: убрать `olz_colors.dart`, `range_slider_field.dart`, `catalog_filters.dart` (с их комментариями);
   - `no-empty-block.exclude`: оставить только `"**/test/**"`; убрать `base_di_module.dart`, `noop_http_inspector.dart`, `ui_kit/lib/gallery/**`;
   - `list-all-equatable-fields`: без `exclude` (файла `app_failure.dart` ещё нет — вернётся в AG-0003);
   - `avoid-banned-imports` — целиком, как есть (паттерны по путям, на пустом репо вхолостую);
   - остальное (plugins/diagnostics, analyzer, linter.rules, `bloc: prefer_bloc`) — 1:1.
   - Комментарий «Severity зеркально HCB» — оставить: это происхождение правил, D32–D33.
4. **Код `flutter create` под линтеры.**
   - `lib/main.dart` — минимальный `MaterialApp` с пустым экраном-заглушкой (без счётчика и туториальных комментариев); строк UI не вводить (ARB ещё нет) — `title` не задавать или `Scaffold` без текста;
   - `test/widget_test.dart` — один smoke-тест: приложение собирается и рендерит `MaterialApp`/`Scaffold`;
   - `fvm dart run melos run format`.
5. **Прогон:** `fvm flutter pub get` → `fvm dart run melos run analyze` → `fvm dart run melos run test`; оба зелёные.
   Первый `analyze:dart` долгий (компиляция плагина) — это нормально.
   Если какой-то пин не резолвится на 3.47.2 — стоп и вопрос, версии не подбирать.
6. **Документы.**
   - `docs/followups.md` §1: пометить закрытую часть «FVM, melos, анализ — AG-0002»; строками — временные урезки
     `test` и `analyze:dcl` (вернуть в AG-0003) и отложенные `analyze:l10n` (с ARB в `common_base`, без сравнения ru/uz, D34) / `analyze:ui` (с китом, followups §5). Остаток карточки открыт.
   - `docs/install.md` §«Скрипты melos»: сноска, что до первого пакета `test` гоняет только корень, а `analyze:dcl` — `lib test`.
   - `README.md` / `CLAUDE.md` — не трогаем (описывают целевое состояние, противоречия нет).
   - `docs/decisions.md` — новой записи не нужно: решения D32–D35 не меняются.

## Затрагиваемые модули и файлы
- `.fvmrc`, `.vscode/settings.json`
- `pubspec.yaml`, `pubspec.lock` (пересборка)
- `analysis_options.yaml`
- `lib/main.dart`, `test/widget_test.dart`
- `docs/followups.md` (§1), `docs/install.md` (скрипты melos)
- Образец (только чтение): `../olamiz/pubspec.yaml`, `../olamiz/analysis_options.yaml`, `../olamiz/.vscode/settings.json`

## Вне scope
- Пакеты `packages/core_contracts`, `network`, `common_base`; пустые папки `packages/`, `modules/`; секция `workspace:`.
- `lib/app_bootstrap.dart`, `CoreDiModule`, `APP_MODE` (Q18), `AppDateFormat` с TZ РФ — остаток followups §1, AG-0003+.
- `analyze:l10n`, `analyze:ui`, `tool/`.
- `bloc_test`, `mocktail`, `build_runner` и прочие зависимости, не нужные для скриптов этой задачи.
- Git: репозиторий не инициализирован — ветка `tech/AG-0002` и коммиты по `docs/git.md` не делаются в этой задаче.
- Проверка на устройстве не требуется (UI не меняется по смыслу).

## Риски и запасные варианты
- **Пины не сойдутся на 3.47.2 с зависимостями `flutter create`.** В olamiz тот же набор резолвится на 3.47.2; в песочнице `melos` + `dart_code_linter` поднялись. Если упадёт — стоп и вопрос.
- **Урезанные скрипты забудут вернуть.** Смягчение: `TODO(AG-0003)` в конфиге + строка в followups §1; критерий готовности AG-0003 — полная цепочка olamiz.
- **`avoid-banned-imports` работает вхолостую** до появления `di/`, `modules/navigation` — ожидаемо.
- **Анализатор в IDE не подхватит плагин** после смены конфига — перезапуск Dart Analysis Server (есть в install.md).
- **`.fvm/flutter_sdk` вместо пути olamiz** — если VS Code/плагин Dart не подхватит симлинк, запасной вариант — `.fvm/versions/3.47.2`, как в olamiz.

## Критерии готовности
- `fvm flutter --version` в корне → 3.47.2 (Dart 3.13.2).
- `fvm flutter pub get` без ошибок, `pubspec.lock` пересобран; все dev-зависимости — точные пины из шага 2.
- `fvm dart run melos run analyze` зелёный (все три инструмента); контрольная проверка — временно внести нарушение (например, двойные кавычки или `dynamic`) → `analyze` падает, затем откатить.
- `fvm dart run melos run test` зелёный (smoke-тест корня).
- `fvm dart run melos run format` не даёт диффа.
- В `analysis_options.yaml` нет упоминаний olamiz-файлов (`olz_`, `range_slider`, `catalog_filters`, `noop_http_inspector`, `gallery`, `base_di_module`, `app_failure`).
- Обе урезки помечены `TODO(AG-0003)`; followups §1 и install.md обновлены.
