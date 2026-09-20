# План реализации — AG-0001

## Подход
Три части со стопом на просмотр владельцем после каждой: workflow (от доков не зависит) →
продуктовые доки и вход → инженерный блок. Общее из olamiz переносится как есть,
проектное переписывается. v0.1 режется по разделам без правки содержания.

## Шаги
1. **Workflow.** `.workflow/` (README, `roles/` с новым `_project.md`, `templates/`, пустые
   `tasks/` и `reviews/`) и `.claude/commands/` по olamiz, проектное — под alimentgo. Шаблон
   dev-notes синхронизировать с форматом роли разработчика (раздел «Проверка» — в olamiz
   его в шаблоне нет). `.gitignore` — `.workflow/`, `.claude/`, `.env*`. Исходники v0.1
   и ALIMENTGO_CLAUDE — в `docs/` задачи.
2. **Продуктовые доки и вход.** Разбиение v0.1:

   | v0.1 | Куда |
   |---|---|
   | §0 — легенда статусов, источник истины | `README.md`, `CLAUDE.md`, шапки доков |
   | §1, §2, §8, §10 | `docs/product-spec.md` §1–4, §5, §6, §7 |
   | §3, §4 | `docs/architecture.md` §1–6, §7 (4.x → 7.x) |
   | §5 | `docs/documents-spec.md` §1–4 |
   | §6 | `docs/design-documentation.md` §1–2 |
   | §7.1 | `docs/architecture.md` §8 |
   | §7.2–7.3 | `docs/testing.md` |
   | §9 | `docs/open-questions.md`, Q1–Q16 + риски |
   | решения ✅ по тексту | `docs/decisions.md`, D1… |

   `CLAUDE.md` — из ALIMENTGO_CLAUDE: стек и раскладка — как в olamiz, ссылки
   `project.md §N` — на новые файлы. `README.md` — индекс по образцу olamiz. Карта
   разбиения — `docs/source-map.md` этой задачи.
3. **Инженерный блок.** Из olamiz с адаптацией: `code_rulebook.md` + `code_rules/`
   (без `feature_flags.md` — в olamiz это задел из HCB без механизма), `testing.md` (слить
   с §7.2–7.3 v0.1), `git.md` + `git_rules/`, `install.md` (заново), `followups.md`,
   `docs/client/`, `docs/assets/arch_pics/`. Дизайн не переносится (D30): ни кит, ни
   `design.md`, ни `ui-kit-naming.md`. Инженерные решения olamiz — в `decisions.md`
   с пометкой происхождения (D31–D35).
4. **Проверка.** Все относительные ссылки и картинки в `README.md`, `CLAUDE.md`, `docs/`,
   `.workflow/` живые; контрольный grep на olamiz-специфику (`Olz`, `OZ-`, uz, сделки,
   прокатчики) — только осознанные упоминания; grep на `project.md` — пусто.

## Затрагиваемые модули и файлы
- Новые: `.workflow/`, `.claude/commands/`, `docs/`, `CLAUDE.md`. Перезапись: `README.md`.
  Правка: `.gitignore`.
- Код (`lib/`, `test/`, `pubspec.yaml`, платформы) не трогаем.

## Вне scope
- Перенос кода: FVM и melos, ядро (`core_contracts` → `network` → `common_base`), статанализ,
  локализация, кит, навигация, `alimony_core` — задачи AG-0002+.
- `git init` и хостинг репозитория.
- `docs/design-brief.md` (бриф дизайнеру) — отдельная задача по порядку работ основного проекта.
- Материалы клиента в `docs/client/` — кладёт владелец.

## Риски и запасные варианты
- Потеря связности v0.1 при разрезании — карта `source-map.md`, перекрёстные ссылки, проверка шага 4.

## Критерии готовности
- Файлы шагов 1–3 на месте, проверка шага 4 чистая.
- Роли ссылаются только на существующие файлы docs.
- В `CLAUDE.md` нет Riverpod, go_router, very_good_analysis и ссылок на `project.md`.
