# Заметки разработки — AG-0002

## Что сделано
- **Шаг 1, FVM.** `fvm use 3.47.2 --force`: `.fvmrc` = `{"flutter": "3.47.2"}`, `.fvm/flutter_sdk` → 3.47.2 (Dart 3.13.2).
  `.gitignore` уже содержал `.fvm/` — не трогал.
- **Шаг 2, `pubspec.yaml`.** Описание по-русски, комментарии `flutter create` убраны, `sdk: ^3.13.2`,
  точные пины: `cupertino_icons 1.0.9`, `flutter_lints 6.0.0`, `dart_code_linter 4.3.0`, `bloc_lint 0.4.2`,
  `bloc_tools 0.1.0-dev.24`, `melos 8.6.0`. Секция `melos:` из olamiz без `analyze:l10n` / `analyze:ui`;
  `analyze:dcl` → `lib test`, `test` → `fvm flutter test`, обе с `TODO(AG-0003)`. `workspace:` нет.
  `pubspec.lock` удалён и пересобран: все пины разрезолвились в точные версии olamiz.
- **Шаг 3, `analysis_options.yaml`.** Копия olamiz; убраны исключения `metrics-exclude` (3 файла),
  `list-all-equatable-fields.exclude` (+ комментарий про `ParseFailure`), в `no-empty-block` оставлен только `**/test/**`
  (комментарий про `BaseDiModule` / `NoopHttpInspector` убран). Остальное 1:1.
- **Шаг 4, код.** `lib/main.dart` — только `runApp(const AlimentgoApp())`; `lib/alimentgo_app.dart` — `MaterialApp(home: Scaffold())`
  без строк UI; `test/widget_test.dart` — smoke-тест (есть `MaterialApp` и `Scaffold`).
- **Шаг 5, прогон** — см. «Проверка».
- **Шаг 6, docs.** `docs/followups.md` §1 — блок «Статус»: закрытое AG-0002, остаток, временные урезки, отложенные
  `analyze:l10n` / `analyze:ui`. `docs/install.md` §«Скрипты melos» — сноска про урезки до первого пакета.
  `README.md`, `CLAUDE.md`, `decisions.md` не трогал (как в плане).

## Отклонения от плана
| Пункт плана | Что сделано вместо | Почему |
|---|---|---|
| `.vscode/settings.json` → `.fvm/flutter_sdk` | Оставлен `.fvm/versions/3.47.2`, как пишет FVM (и как в olamiz) | `fvm use` сам переписывает `dart.flutterSdkPath` при каждой смене версии — путь не устаревает, а наш симлинк FVM перетёр бы |
| Шаг 4: заглушка в `lib/main.dart` | Виджет вынесен в `lib/alimentgo_app.dart`, в `main.dart` только `runApp` | `prefer-match-file-name` требует совпадения класса с именем файла; тот же шаблон, что `olamiz_app.dart` |

## Ключевые решения
- Урезки скриптов — без `|| true` и проверок «если папка есть»: глушили бы настоящие падения (как в плане).
- `test:dart` / `test:flutter` / `gen` / `l10n` объявлены, но вне цепочек: на пустом workspace `exec`-скрипты падают
  `NoPackageFoundScriptException`. Проверено: прямой `melos run test:dart` / `test:flutter` печатает это исключение
  и usage, но **выходит с кодом 0** — в цепочке `&&` прогон не прервался бы, а только красился бы ошибкой в логе.
  Урезку `test` оставил: шум `NoPackageFound…` в зелёном прогоне хуже, чем временная асимметрия.
  `analyze:dcl` с `packages modules` падает честно (exit 64, «doesn't exist»).
- `cSpell.words` из olamiz `.vscode/settings.json` не переносили — согласовано с пользователем.

## Затронутые файлы
- `.fvmrc`, `.fvm/` (локально, в `.gitignore`), `.vscode/settings.json`
- `pubspec.yaml`, `pubspec.lock` (пересобран)
- `analysis_options.yaml`
- `lib/main.dart`, `lib/alimentgo_app.dart` (новый), `test/widget_test.dart`
- `docs/followups.md` (§1), `docs/install.md` (§«Скрипты melos»)

## Проверка
- `fvm flutter --version` → Flutter 3.47.2, Dart 3.13.2.
- `fvm dart run melos run analyze` → exit 0: `analyze:dart` «No issues found!», `analyze:dcl` чисто, `analyze:bloc` «0 issues, 3 files».
- Контроль: в `lib/alimentgo_app.dart` временно `dynamic probe(dynamic x) => "x$x";` → `dart analyze` 3 issues
  (2× `avoid-dynamic` error через плагин DCL, `prefer_single_quotes` info), DCL CLI — exit 3; `melos run analyze` с нарушением — exit 1.
  Откатил, повторный `analyze` — exit 0.
- `fvm dart run melos run test` → 1/1 passed (корень).
- `fvm dart format --set-exit-if-changed .` → 0 changed.
- `fvm dart run melos bootstrap` → SUCCESS, 0 packages bootstrapped (на пустом workspace не падает).
- На устройстве: не запускалось — план не требует, UI — пустой `Scaffold` без смысловых изменений.
- Харнесс: не относится (задача не трогает модель, промпт, контракт).

## Ревьюверу смотреть особо
- Диф `analysis_options.yaml` против `../olamiz/analysis_options.yaml` — должны отличаться только вырезанные исключения
  (`diff ../olamiz/analysis_options.yaml analysis_options.yaml`).
- Скрипты `melos:` против olamiz — отличия только в `analyze` (без l10n/ui), `analyze:dcl` и `test` с `TODO(AG-0003)`.
- melos 8.6.0 глотает `NoPackageFoundScriptException` с exit 0 (см. «Ключевые решения»): в AG-0003 при возврате полной
  цепочки `test` убедиться, что `test:dart` реально находит пакет, а не «зелёный» по этой причине.
- `bloc_lint` проверен только на «0 issues»: блоков в коде нет, срабатывание `prefer_bloc` не проверено — появится с первым блоком.

## Известные ограничения / TODO
- `TODO(AG-0003)`: вернуть `test:dart && test:flutter` в `test` и `packages modules` в `analyze:dcl` с первым пакетом.
- `avoid-banned-imports` работает вхолостую, пока нет `di/`, `domain/`, `presentation/`, `modules/navigation`.
- Git не инициализирован — ветки `tech/AG-0002` и коммитов нет; при инициализации закоммитить одним `[AG-0002] …`
  или по шагам.
- `melos bootstrap` генерирует IntelliJ-файлы в `.idea/` — он в `.gitignore`, на репо не влияет.
