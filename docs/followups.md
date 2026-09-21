# Отложенные задачи (followups)

Что вынесено из задач в отдельные. Каждая карточка написана так, чтобы аналитик следующей
задачи понял, что делать и откуда брать материал, не перечитывая пакет исходной задачи.
Закрытый пункт не удаляется — помечается задачей и решением: на номера разделов ссылаются
доки и код (`TODO(AG-XXXX)`, «followups §N»).

Реестр начат в AG-0001 — переносе workflow и документации из olamiz. Код в ту задачу
не входил, поэтому первые карточки — перенос каркаса.

## 1. Каркас из olamiz: FVM, workspace, пакеты ядра, статический анализ

**Статус.** Закрыто AG-0002 и AG-0003. AG-0002: FVM (Flutter 3.47.2), конфиг melos в `pubspec.yaml`,
`analysis_options.yaml` (три инструмента), точные пины dev-зависимостей. AG-0003: пакеты
`core_contracts`, `network`, `common_base` и `modules/tokens`, секция `workspace:`, урезки melos
сняты, `analyze:l10n` — свежесть генерации (D34), минимальный `app_bootstrap` и `CoreDiModule`
на `FLAVOR`, `AppDateFormat` в локальной зоне (D37), HTTP-логгер убран (D38; возвращён в AG-0004, D39).
- Остаётся открытым: ⏳ Q18 (`APP_MODE` против `FLAVOR`); урезанный bootstrap закрыт AG-0004 (§3);
  `analyze:ui` — закрыто AG-0005 (§5, D40).

**Что.** Превратить голый `flutter create` в workspace по [install.md](install.md): `.fvmrc`,
melos + pub workspaces в корневом `pubspec.yaml`, пакеты `packages/core_contracts` → `network` →
`common_base` (DI на `BaseDiModule`, base bloc, storage, локализация на русском), composition root
`lib/app_bootstrap.dart` и `CoreDiModule`, корневой `analysis_options.yaml` с тремя инструментами.
Дальше по порядку предпроекта ([CLAUDE.md](../CLAUDE.md)) — `contract/` и `modules/alimony_core`.

**Что учесть.**
- Переносится с отбором, а не «как есть»: ядро olamiz само прошло отбор из homecreditbank (D31),
  но в `lib/` у него есть своя специфика — прогрев каталога, рестарт из дебаг-меню, пресеты серверов.
- `AppDateFormat` в olamiz зашит на Asia/Tashkent фиксированным офсетом +05:00 (Узбекистан
  в одной зоне и без DST) — для РФ переделать; как учитывать часовые пояса РФ, решить в этой задаче.
- Проверка полноты словарей (`tool/check_l10n.dart`) сравнивает ru и uz — при одном языке
  не нужна (D34). Правило кита (`tool/check_ui_kit.dart`) и токены `Olz*` не переносятся (D30).
- Версии — точные пины olamiz (Flutter из его `.fvmrc`, `dart_code_linter` 4.3.0,
  `bloc_lint` 0.4.2 и остальное); совместимость проверяется сборкой, а не по changelog.
- `APP_MODE` против флейвора и дебаг-гейта olamiz — ⏳ Q18, решается здесь же.

**Откуда.** Репозиторий olamiz: `packages/`, `lib/app_bootstrap.dart`, `lib/di/`, корневые
`pubspec.yaml` (секция `melos:`) и `analysis_options.yaml`. Правила — [code_rulebook.md](code_rulebook.md),
решения — D31–D34. В olamiz это были задачи OZ-0002 (ядро), OZ-0005 (анализ), OZ-0006 (локализация).

---

## 2. Навигация: `modules/navigation` ✅ сделано в AG-0007

**Что было.** Модуль навигации на auto_route 11 по [code_rules/navigation.md](code_rules/navigation.md):
граф роутов, врапперы экранов, роутер-интерфейсы у экранов, запрет `auto_route` вне модуля
через `avoid-banned-imports`. Сплеш, вход по номеру, вкладки и шиты olamiz не переносились:
граф построен по карте экранов ([design-documentation.md](design-documentation.md)).

**Как закрыто.** AG-0007 забрала себе и шаг 9 плана AG-0006: модуль, граф (старт, S0, S1.1–S1.5,
заглушки S2 и S4.1), 7 реализаций роутер-интерфейсов, `AuthGuard` на `/intake`,
`SessionExpiredHandler` вместо логирующей заглушки в `modules/tokens`, приложение
на `MaterialApp.router`, гостевой режим (D43). `navigatorKey` остался в `CoreDiModule` —
он общий с дебагом и уходит в `AppRouter` параметром.

**Что осталось за рамками.** Дип-линки (заложены только корни путей), возврат «на то же место»
после входа, настоящий набор защищённых роутов — сейчас гвард стоит на заглушке анкеты.

**Откуда.** olamiz `modules/navigation`, D35; в olamiz — задача OZ-0009.

---

## 3. Дебаг-инструменты

**Статус.** Закрыто AG-0004 (D39): `modules/debug_service` перенесён без маскирования, за гейтом
`DebugAvailability`; bootstrap восстановлен целиком (Talker, `Bloc.observer`, обработчики ошибок, `restart()`,
прокси, дебаг-оверлей), `LogInterceptor` возвращён. Открытым остаётся ⏳ Q18: `APP_MODE`, тест
«`preproject` в release падает» и сведение секции «Данные» (`MockDataPolicy`) с `APP_MODE=mock`.

*Ниже — постановка из AG-0001 и техдолг AG-0003, сохранены как история. Условие «ПДн не попадают
ни в инспектор, ни в логи» пересмотрено D39.*

**Что (исходная постановка).** Решить ⏳ Q21 и перенести `modules/debug_service` olamiz (лента логов Talker,
HTTP-инспектор Alice, смена сервера, встроенные моки) в допустимом виде: персональные данные
не попадают ни в инспектор, ни в логи — ни в каком режиме (CLAUDE.md, запреты 2 и 8).
До решения дебаг-инструменты не переносятся.

**Откуда.** olamiz `modules/debug_service` и раздел про флейворы и дебаг-инструменты
в его `docs/install.md`; связано с Q18.

**Техдолг AG-0003.** `app_bootstrap` перенесён урезанным: без Talker (лента логов, `Bloc.observer`,
обработчики ошибок), без `restart()` и смены сервера, без прокси и дебаг-меню; вместо Talker —
консольный `Logger`, только debug. Вернуть вместе с `debug_service`. Режим — `FLAVOR=dev|prod`
как в olamiz, `APP_MODE` и тест «`preproject` в release падает» не сделаны — до решения Q18.

---

## 4. Бриф дизайнеру

**Что.** `docs/design-brief.md` — бриф для дизайна в Claude Design: экраны, состояния, тексты
состояний, ограничения по текстам. Шаг 2 порядка работ основного проекта
([product-spec.md](product-spec.md) §5.3).

**Откуда.** Карта экранов — [design-documentation.md](design-documentation.md); чего приложение
не делает — [product-spec.md](product-spec.md) §3; D22, D23. Черновик CLAUDE.md ссылался на разделы
брифа «§8–9 — экраны и состояния, §10.4 — тексты состояний»: это ожидаемая структура.

---

## 5. Дизайн-система alimentgo

**Статус.** Закрыто AG-0005 (D40): кит `modules/ui_kit` на базе Olamiz DS с префиксом `Alg*` — тема
(светлая и тёмная), базовые компоненты SPEC §4, общие блоки, тоны статусов, галерея в дебаг-меню;
`AlgTheme` в приложении; `analyze:ui` (цвет и шрифт); [design.md](design.md) и токены дизайнера
в [design/](design/). Остаётся открытым:
- доменные паттерны (`CaseCard`, `StepCard`, `DocRow`, `QuestionCard`, `PlanSkeleton`…) — в задачах фич,
  кладутся в `ui_kit` ([design.md](design.md) §5.2);
- ~~запрет голых Material-виджетов (`banMaterialWidgets` в `tool/check_ui_kit.dart`) — включить с первым
  экраном по дизайну~~ — включён в AG-0006;
- ⏳ Q23 (словарь статусов) и ⏳ Q24 (вопросы дизайнеру, сверка токенов).

*Ниже — исходная постановка AG-0001, сохранена как история.*

**Что.** После макетов — `docs/design.md` (принципы, токены, типографика, компоненты), свой кит
в `modules/ui_kit` (тема и компоненты StepCard, DocumentCard, QuestionCard, AssumptionBlock,
WarningBlock, WaitingScreen, DeadlineChip, ConditionBadge; галерея) и проверка правила кита
в `melos run analyze` (D30). Вместе с китом — пункт «Галерея кита» в дебаг-меню через `DebugMenuEntry`
(`AppBootstrap._buildApp`, как в olamiz; AG-0004). Сколько тем — светлая, тёмная — решит дизайн; от этого зависят
golden-снимки ([code_rules/golden_tests.md](code_rules/golden_tests.md)).

**Откуда.** Макеты Claude Design (после §4), [design-documentation.md](design-documentation.md);
список компонентов — [CLAUDE.md](../CLAUDE.md), «Структура репозитория».

---

## 6. API: от наброска к контракту

**Что.** В [api/openapi.yaml](api/openapi.yaml) — набросок AG-0001: все эндпоинты в `x-status: draft`.
Каждый обсуждается с аналитиком в задаче своей фичи и переходит в `proposed` — только тогда
по нему пишутся `Remote`, DTO и моки. Когда начнётся бэкенд — подтверждение (`confirmed`).
Эндпоинты входа — `proposed` с AG-0006 (D41), `POST /cases` и `PATCH /cases/{case_id}/facts` —
с AG-0009. Карточка закрывается, когда в файле не останется `draft`.

**Откуда.** Шапка `openapi.yaml` — какие идеи в наброске сверх architecture §7.9; D36; язык
бэкенда — Q16.

---

## 7. Отмена предпроекта: чистка документации

**Что.** Предпроект отменён (D41, AG-0006). Убрать его из доков и пересмотреть решения, которые
на нём стоят, — по каждому решению с владельцем, а не заменой слов. В AG-0006 поправлено только
то, что касается входа: D41, Q10, `product-spec.md` §5.1 (пометка), `CLAUDE.md` (вводный абзац, Q10).

**Что пересмотреть.**
- Решения: D4 и запрет 1 `CLAUDE.md` (ключ модели в debug-сборке `preproject`), D17 и режимы запуска
  (`preproject`, `InProcess`) — вместе с ⏳ Q18, D21 (10 шаблонов), D23 (экраны без дизайна; запрет
  голого Material из D40 уже включён в AG-0006), D24 (4 кейса как golden), D25 и `harness/` (где живёт без
  предпроекта), место `alimony_core` («в предпроекте работает внутри приложения»).
- Вопросы: Q1, Q6, Q15, Q18; риск «Расползание предпроекта».
- Доки: `product-spec.md` §5.1, §5.3 («фикстуры из предпроекта»), критерии приёмки §6;
  `design-documentation.md` §2; `CLAUDE.md` — порядок работ предпроекта, режимы запуска, таблица
  открытых решений, «Когда сомневаешься»; `README.md`, `architecture.md`, `documents-spec.md`,
  `testing.md`, `install.md`, `design.md`, `code_rules/`; комментарии в `tool/check_ui_kit.dart`,
  `modules/ui_kit/lib/theme/alg_theme.dart`, `lib/alimentgo_app.dart`.
- Личный workflow (вне git): `.workflow/roles/_project.md`.

**Откуда.** `grep -rni предпроект` — на AG-0006 19 файлов, около 70 упоминаний; D41.

---

## 8. Осиротевшие дела на сервере

**Что.** Дело создаётся анкетой отложенно, `case_id` хранит только локальный черновик (D45).
Черновик стирается на конце сессии, а прерванная анкета может не вернуться вовсе, — и дело
с ПДн остаётся на сервере без хозяина на устройстве. После повторного входа анкета начинается
заново новым делом. Нужно: вход в анкету по существующему делу из S2 (`GET /cases/{case_id}`,
сейчас `draft`), решение, что делать с пустыми и брошенными черновиками дел (удалять, показывать
в списке, сколько хранить), и кто это делает — клиент или бэкенд.

**Где.** Модуль «Дело» (`modules/cases`, S2 и S3).

**Откуда.** Ревью AG-0009; D45.

---

## Правки документации (мелочь, можно прицепом к любой задаче)

- `git_rules/` перенесены из olamiz как есть (D28): GitLab и MR, ветки `develop` /
  `release-candidate`, канал `mobile_mrs` в Discord, два апрува, лимит MR 1000 строк.
  Базовая ветка alimentgo — `staging` (уточнено в AG-0007, D28). Привести к реальному процессу,
  когда он сложится.
- Примеры в `code_rules/` частично из homecreditbank (`PasswordChangedEvent`, `otp_feature`,
  `PdfViewerScreen`, схемы в `assets/arch_pics/`) — заменять на примеры alimentgo по мере
  появления кода.
