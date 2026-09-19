# common_base

Flutter-инфраструктура приложения: DI (`get_it` + `BaseDiModule` + `DiScopeWidget`),
`BaseBloc`/`FetchBloc`/`UiCommands`, `LocalStorage`/`SecureStorage`/`FileStorage`,
`ShareService`/`UuidGenerator`/`AppUrlLauncher`, `Flavor`, локализация (ARB, ru).

Дизайна здесь нет: тема и компоненты появятся в `modules/ui_kit` вместе с макетами (D30).

**Правило: `common_base` не содержит фич.** Общая фича — отдельный модуль в `modules/`.
Пакет знает Flutter, но не знает домен.

Зависимости: `common_base` → `core_contracts`. От `network` пакет не зависит; обратных нет.
