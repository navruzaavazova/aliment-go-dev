# Анализ — AG-0003

## Суть задачи
Перенести из olamiz инфраструктурные пакеты `packages/core_contracts`, `packages/network`,
`packages/common_base` и модуль `modules/tokens`. Закрыть остаток каркаса из
`docs/followups.md` §1: подключить workspace, вернуть урезанные команды melos, добавить
`analyze:l10n`, минимальный `app_bootstrap` и `CoreDiModule`. После задачи `analyze` и `test`
должны быть зелёными на всём workspace.

## Требования
### Функциональные
- `core_contracts` и `network` переносятся как есть, вместе с тестами.
- `common_base` переносится с тестами, кроме локализации:
  - механика l10n остаётся: `l10n.yaml`, `AppLocale`, `localization_extension`, `AppDateFormat`;
  - ARB — только `app_ru.arb` с общими ключами (`commonRetry`, `commonNoConnection`,
    `commonSomethingWentWrong` и подобные). Ключи фич и кита olamiz (`kit*`, `auth*`, `splash*`…)
    не берём. Локаль `uz` удаляем;
  - `FlavorConfig` и `MockDataPolicy` переносятся как есть.
- `modules/tokens` переносится с тестами: хранение пары токенов, single-flight refresh по 401,
  `AuthInterceptor`, заглушка `LoggingSessionLifecycleService`.
- Контракт refresh — [docs/api/openapi.yaml](../../../docs/api/openapi.yaml) `/api/v1/auth/refresh`,
  `x-status: proposed`. 401 отдаёт `Error` с `code: refresh_invalid`. Описание `bearerAuth` уточнено.
- Корневой `pubspec.yaml`:
  - секция `workspace:` со всеми пакетами;
  - `test` снова `test:dart && test:flutter`;
  - `analyze:dcl` запускается на `lib test packages modules`;
  - добавлен `analyze:l10n` (только ru, D34);
  - сняты `TODO(AG-0003)`.
- `lib/app_bootstrap.dart` + `lib/di/core_di_module.dart`, порядок старта:
  1. `FlavorConfig.resolve` (`--dart-define=FLAVOR=dev|prod`, как в olamiz);
  2. `AppDateFormat.ensureInitialized`;
  3. `CoreDiModule` (network, storage, tokens);
  4. `runApp` с пустым `MaterialApp`, локализация ru.
- Реализация `Logger` — простой консольный логгер, работает только в debug.

### Нефункциональные / ограничения
- Токены, паспорт, СНИЛС, ИНН и реквизиты не логируются ни в каком режиме, это касается и консольного логгера.
- Зависимости — точные пины как в olamiz, Flutter 3.47.2 через FVM.
- `*.iml` не переносим. В `description` пакетов убираем упоминания uz и токенов дизайн-системы.
- `AcceptLanguageInterceptor` остаётся и всегда шлёт `ru`.
- `common_base` без фич, зависимости строго вниз: `tokens` → `common_base` → `network` → `core_contracts`.

## Сценарии
### Основной путь
- Клонировали репо → `fvm dart run melos run analyze` и `melos run test` зелёные по всем пакетам
  → `fvm flutter run` поднимает пустой `MaterialApp` через bootstrap.
- Запрос получает 401 → single-flight refresh → запрос повторяется с новой парой токенов.

### Edge cases и ошибки
- Refresh вернул 401 (`refresh_invalid`) → secure storage очищается, вызывается
  `SessionLifecycleService.onSessionExpired`. Пока это только запись в лог, экрана входа нет (Q10).
- Несколько параллельных 401 → refresh выполняется один раз, остальные запросы ждут его результата.
- Тело ошибки в неизвестном формате → `ServerError.tryParse` возвращает `null`, исключения нет.

## Принятые решения
| Вопрос | Решение | Почему |
|---|---|---|
| ARB olamiz | Только ru, общие ключи; uz удалён | У alimentgo один язык; тексты берутся из `design-documentation.md` |
| `tokens` сейчас | Переносим | Бэкенд будет с тем же `/api/v1/auth/refresh` |
| Формат 401 refresh | `Error {detail:{code: refresh_invalid, message}}` | Единый формат ошибок `openapi.yaml`; `ServerError` его разбирает |
| Сроки жизни и ротация токенов | Как в olamiz: JWT, access ~30 мин, refresh 60 дн, ротация | Согласовано, статус `proposed` |
| Флейвор / режим | `FLAVOR=dev\|prod` как в olamiz; `APP_MODE` не вводим | Осознанное решение пользователя: сейчас отходим от CLAUDE.md (запрет 1, режимы запуска) |
| Bootstrap | Минимальный: без Talker, `restart()`, прокси, дебаг-меню | Q21, навигации и кита ещё нет; вырезанное — техдолг `followups.md` §3 |
| Хвосты followups §1 | Все в этой задаче | Итог — зелёный `analyze`/`test` на всём workspace |

## Открытые вопросы
- Контракт `/api/v1/auth/refresh` ждёт подтверждения бэкендом, после подтверждения
  `x-status` меняется на `confirmed`.
- Q18 (`APP_MODE` и `FLAVOR`) остаётся открытым, решается с первыми `Mock*` / `InProcess` (мы).
- Q10 — способ входа. От него зависит, что делает `onSessionExpired` (мы + клиент).

## Риски
- **Расхождение с CLAUDE.md:** нет `APP_MODE` и нет теста «preproject в release падает на старте» (запрет 1).
  Ревьюер может вернуть задачу. Нужно либо поправить CLAUDE.md и install.md под `FLAVOR`
  до решения Q18, либо явно сослаться на это решение.
- Консольный логгер без Talker — легко случайно залогировать токен или ПДн. Нужна проверка на ревью.
- Вычистка ARB затронет тесты `common_base` на локализацию: они могут опираться на ключи olamiz.
