# Анализ — AG-0002

## Суть задачи
Перевести голый `flutter create` на инфраструктуру olamiz: FVM на версии olamiz, melos + pub workspaces
в корневом `pubspec.yaml`, общий `analysis_options.yaml` с тремя инструментами (analyzer + `flutter_lints`,
`dart_code_linter`, `bloc_lint`). Это первая часть карточки `docs/followups.md` §1; пакеты ядра — не здесь.

## Требования
### Функциональные
- **FVM:** `.fvmrc` — Flutter `3.47.2` (как в olamiz вместо текущего `3.41.9`); `environment.sdk` — `^3.13.2`.
  Недостающее в настройке FVM (`.gitignore`, IDE-настройки) — доделать.
- **Melos:** конфиг в секции `melos:` корневого `pubspec.yaml` (отдельного `melos.yaml` нет), `sdkPath: .fvm/flutter_sdk`.
  Скрипты olamiz: `analyze` (= `analyze:dart` + `analyze:dcl` + `analyze:bloc`), `format`, `test`
  (`test:dart`, `test:flutter`, корень), `gen`, `l10n`. **Без** `analyze:l10n` и `analyze:ui`.
- **Workspace:** секция `workspace:` появляется с первым пакетом; пустые `packages/` / `modules/` не заводим.
  Если pub не принимает пустой список — секцию не добавляем.
- **Анализ:** `analysis_options.yaml` — правила olamiz 1:1: `include` flutter_lints + bloc_lint, плагин DCL
  с severity, `analyzer` (strict-режимы, exclude, `errors`), `linter.rules`, секция `dart_code_linter`
  (правила, метрики, `avoid-banned-imports` для слоёв / DI / auto_route), `bloc: prefer_bloc`.
  Комментарий-шапка — «единственный источник правил, пакеты подключают через `include`».
- **Выкинуть olamiz-специфику:** исключения на `olz_colors.dart`, `range_slider_field.dart`, `catalog_filters.dart`,
  `noop_http_inspector.dart`, `ui_kit/lib/gallery/**`; исключения на файлы, которых у нас ещё нет, — не переносить заранее.
- **dev_dependencies — точные пины olamiz:** `flutter_lints` 6.0.0, `dart_code_linter` 4.3.0, `bloc_lint` 0.4.2,
  `bloc_tools` 0.1.0-dev.24, `melos` 8.6.0 (и пины остального, что понадобится для этих скриптов).
- Дефолтный код `flutter create` (`lib/main.dart`, `test/widget_test.dart`) привести под линтеры.
- Сделанное пометить в `docs/followups.md` §1; остаток и отложенные скрипты — см. решения.

### Нефункциональные / ограничения
- Версии — точные пины, один `pubspec.lock`; совместимость проверяется сборкой на 3.47.2, а не по changelog.
- Правила анализа живут только в корневом файле; пакеты своих правил не заводят (D32–D33, `code_rules/codestyle_and_instruments.md`).
- Подавление DCL-правил — только `exclude` внутри правила с причиной.

## Сценарии
### Основной путь
- `fvm install` → `fvm flutter pub get` → `fvm dart run melos run analyze` зелёный → `fvm dart run melos run test` зелёный.
### Edge cases и ошибки
- Пустой workspace: `test:dart` / `test:flutter` без пакетов не должны падать — `test` гоняет только корень.
- Нарушение в коде → `melos run analyze` падает на любом info/warning (`--fatal-infos`, `--fatal-*`).
- `flutter analyze` плагины не запускает — в доках и шапке конфига анализ только через melos.
- Пины olamiz не сошлись на 3.47.2 → стоп и вопрос, не подбирать версии молча.

## Принятые решения
| Вопрос | Решение | Почему |
|---|---|---|
| Scope | Только FVM, workspace, melos, анализ; пакеты ядра, `app_bootstrap`/`CoreDiModule`, `AppDateFormat` (TZ РФ), Q18 — остаток §1, AG-0003+ | Задача атомарная, инфраструктура отдельно от кода |
| Версия Flutter | 3.47.2, как в olamiz | Пины и D35 проверены на ней; followups §1 требует версию olamiz |
| Перенос конфига | Правила 1:1, olamiz-специфику — вон | «С отбором, а не как есть» (followups §1) |
| `analyze:l10n` | Не сейчас; добавить при появлении ARB в `common_base`, без сравнения ru/uz | Словарь один (D34) |
| `analyze:ui` | Не сейчас; добавить вместе с китом (followups §5) | Кита нет (D30) |
| Пустые `packages/`, `modules/` | Не заводим | Шум; появятся с первым пакетом |
| Готовность | `melos run analyze` и `melos run test` зелёные на текущем `lib/` и `test/` | Договорились |
| followups §1 | Пометить закрытую часть AG-0002, остаток открыт; строкой — отложенные `analyze:l10n` / `analyze:ui` | Карточка не удаляется, на неё ссылаются |

## Открытые вопросы
- Нет.

## Риски
- Пины olamiz могут не сойтись с `pubspec.lock` alimentgo (зависимости `flutter create` другие) — проверяется `pub get`.
- `avoid-banned-imports` описывает пути, которых ещё нет (`modules/navigation`, `di/`) — правило работает вхолостую до появления модулей; это ожидаемо.
- Репозиторий пока не git — ветка `tech/AG-0002` и коммиты по `docs/git.md` недоступны, пока его не инициализируют.
