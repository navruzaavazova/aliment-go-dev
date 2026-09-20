# Заметки разработки — AG-0006

Ветка `feature/AG-0006` от `feature/AG-0005`, 15 коммитов по шагам плана, 273 файла.
Шаги 0–8 и 10 сделаны, **шаг 9 (подключение к графу навигации) не начат** — модуля нет.

## Что сделано

- **Шаг 0.** Ветка; правки доков стадии анализа (D41, контракт `auth` в `openapi.yaml`, Q25/Q26,
  followups §7); пакет дизайна побайтно в `docs/design/auth/` (`SPEC.md`, `screens.html`,
  `support.js`), ссылки из `design.md` и `design/README.md`.
- **Шаг 1.** `network`: объект `detail` с непустым `code` → `ServerFailure<ServerError>` при любом
  статусе, кроме 401. **D42** в реестре решений.
- **Шаг 2.** Кит: `ConfirmDialog` (+ показ, скрим, «назад», reduced motion), `RuleChips`, `DocRow`
  (минимальная форма), `RequirementsCard`, `TextLink`, `LinkedText`; `AppTextField` — `obscureText`
  и `readOnly`; `ScreenHeader` без «назад»; `StickyActionBar` — подпись со ссылкой; `AlgIcons.error`,
  `AlgTypography.splashWordmark/splashCaption`; секция галереи «Доменные паттерны»; `design.md` §4, §5.2.
- **Шаг 3.** `modules/auth` в workspace; domain: `Email`, `Password`, `PasswordRules`, `EmailSent`,
  `Consent` + `currentDisclaimerVersion`, `StartTarget`, `AuthConfig`; `AuthFailure` (8 кодов);
  интерфейсы репозиториев; `Clock`, `AuthLinks`, `SessionOpener`; 8 юзкейсов.
- **Шаг 4.** data: `AuthUrls` (5 путей), DTO на `json_serializable`, data source, `AuthFailureMapper`,
  `AuthRepositoryImpl`, согласие в `LocalStorage`, черновик почты в `SecureStorage`, `SystemClock`,
  `AuthLinksImpl`, `AuthLocalReset`.
- **Шаг 5.** Экраны: старт (невидимый), S0, S1.1, S1.2, S1.3, S1.4, S1.5 — блоки, виды, роутер-интерфейсы,
  `AuthDiModule`, общая обвязка (`AuthScaffold`, `AuthTitle`, поля, тосты, `AuthDialogs`, отсчёт);
  все строки — в ARB.
- **Шаг 6.** `banMaterialWidgets = true`; нарушений в `lib/`, `modules/`, `packages/` не было.
- **Шаг 7.** `DebugMenuEntry` → sealed (`.screen` / `.action`); «Сбросить сессию» = `DebugSessionReset`
  (согласие + черновик, затем рестарт с чисткой токенов); приложение зависит от `auth`, `AuthConfig`
  в `CoreDiModule`, адрес политики — заглушка до Q26.
- **Шаг 8.** `mockoon/alimentgo_mock.json` (порт 5054, 6 роутов, правила на магических значениях);
  HTTP без TLS только в debug и profile; `install.md` — запуск и таблица сценариев.
- **Шаг 10.** `design-documentation` S0/S1, `design.md`, followups §2 и §5, Q20, D40, `CLAUDE.md`.

## Отклонения от плана

| Пункт плана | Что сделано вместо | Почему |
|---|---|---|
| Кит: `ConfirmDialog`, `RuleChips`, `DocRow`, `RequirementsCard`, `obscureText` | Плюс `TextLink`, `LinkedText`, ссылка в подписи `StickyActionBar`, `readOnly` у поля, `ScreenHeader` без «назад», `AlgIcons.error` | Без них экраны по SPEC не собрать: ссылок-текстов в ките не было вовсе. Согласовано с владельцем до старта |
| `ConfirmDialog.show(context, …)` статическим методом | `ConfirmDialog(…).show(context)`, как у `Toast` | У статического `show` 6 параметров, DCL разрешает 4 |
| `DocRow` — заголовок `rowTitle` | `row` | Так в разметке референса (`.doc-t`), а пакет главнее плана |
| `RequirementsCard` — заголовок `SectionCaps` | Свой капс без отступа 4 | В карточке пакета отступа нет |
| `VerifyEmailArgs(email, resendAfter, source)` | Без `source` | Поле нигде не читается: S1.3 ведёт себя одинаково с регистрации и со входа (умолчание №7). Ответит дизайнер иначе — вернуть |
| S1.3 «Подтвердить» — `primary lg54` (пакет) | `primaryGlow lg54` | Инвариант `StickyActionBar` (SPEC §7, правило 4). Кнопка почти всегда выключена или в загрузке, а в этих состояниях варианты неразличимы |
| — | `SessionOpener` — общий хвост входа и подтверждения кода; после входа чистит и черновик регистрации | Два юзкейса делали бы одно и то же; черновик после открытия сессии бессмыслен |
| Тексты только из пакета | Добавлен черновик `authDisclaimerNotSaved` (S0: согласие не записалось) | Состояния нет ни в пакете, ни в вопросах — **новый вопрос дизайнеру №39** |
| `commonNoConnection` как был | Текст дизайнера «Нет сети. Проверьте подключение» | Одна ситуация — один текст на всё приложение (согласовано) |

## Ключевые решения

- **Пароль не печатается.** `Password` — value-объект с маской в `toString`: он лежит в стейтах,
  событиях и параметрах, а `Equatable` в debug печатает все поля. `Email.toString` — тоже маска.
- **Сбои хранилища не проходят мимо `Result`.** `AcceptDisclaimerUseCase` и `SessionOpener` ловят
  не-`AppFailure` и отдают `UnhandledFailure` + запись в лог: иначе исключение ушло бы в
  `BaseBloc.onError`, а кнопка осталась бы в загрузке навсегда.
- **Отдельного типа «сессия не сохранилась» нет** (решение владельца): общий тост и лог. Следствие
  для S1.3: повтор того же кода вернёт `code_expired` — известное ограничение.
- **Старт — невидимый экран с блоком.** Не решилось (сбой) — ведём на S0: показать дисклеймер лишний
  раз безопасно, пропустить — нет. Нет согласия совсем → чистим токены и черновик (Keychain на iOS
  переживает переустановку).
- **Отсчёты — от дедлайнов по `Clock`**, а не декрементом: свёрнутое приложение их не задерживает.
  Числа только из ответов сервера.
- **Диалоги показывает роутер** (`code_rules/navigation.md`): модуль отдаёт `AuthDialogs` и выбор,
  куда вести после выбора — решает реализация роутера. В тестах фейковые роутеры показывают
  настоящие диалоги.
- **S1.1 без кнопки «назад»**: `ScreenHeader` с `onLeadingTap: null` больше не рисует мёртвый кружок;
  высота шапки та же, заголовок не прыгает.

### Черновики текстов (ключ ARB → чей вопрос)

| Ключ | Вопрос |
|---|---|
| `authDisclaimerText`, `authDisclaimerCheckLawyer`, `authDisclaimerCheckAdult` | ⏳ Q25, клиент |
| `authDisclaimerPolicy`, `authRegisterPolicyConsent` | ⏳ Q26, клиент |
| `authDisclaimerNotSaved` | дизайнер, **новый №39** |
| `authRegisterServerError` | дизайнер №20 |
| `authVerifyCodeExpired` | дизайнер №24 |
| `authVerifyCodeLocked` (с подстановкой минут) | дизайнер №2 |
| `authVerifyServerError`, `authResendServerError` | дизайнер №27 |
| `authResetServerError` | дизайнер №34 |
| `authResetHeaderSubtitle` (текст пакета, но спорный) | дизайнер №4 |

### Умолчания до ответов дизайнера

№5 шапка S1.1 без «назад», пока некуда · №11 верх S0 ужимается, шит скроллится · №12 политика —
внешней ссылкой из `AuthConfig` · №15/36 кнопка при непустых полях, формат почты — по нажатию ·
№16 выход из S1.1-e на любой правке · №17 без «глаза» и повтора пароля · №18 на время запроса поля
`readOnly`, ссылки выключены · №19 выполненное правило — `done` с галкой, необязательное всегда
нейтральное · №21 после отсчёта — активная ссылка · №22 ошибка вместе с таймером · №23 блокировка:
поле выключено, минуты с сервера, повтор после паузы · №25 отказ в повторе — тем же таймером ·
№26 повтор без тоста · №29 `OtpField` как есть, без `scale` · №33 на S1.5 — отсчёт под кнопкой ·
№34 нет сети на S1.5 — тост, не диалог · №35 «назад» в S1.5-ok = «Перейти ко входу» ·
№38 «письмо не ушло» — тот же диалог на S1.1, S1.2, S1.3.
Своё, сверх списка: на S1.2 ошибка формата почты показывается, когда фокус ушёл из поля (кнопка
до этого просто выключена), а после `email_taken` кнопка гаснет до правки адреса.

## Затронутые файлы

- `packages/network` — `network_error_handler_impl.dart` + тесты; `packages/core_contracts` — doc-комментарии.
- `modules/ui_kit` — 6 новых компонентов, 4 правки, галерея, тесты, снимки.
- `modules/auth` — новый модуль целиком (`lib/{data,domain,presentation,router,di}`, `test/`).
- `modules/debug_service` — `DebugMenuEntry`, `debug_view`, тест.
- `packages/common_base` — ARB (69 ключей auth + 2 `kitA11y*`), генерация.
- `lib/` — `app_bootstrap`, `core_di_module`, `config/auth_config.dart`, `core/debug_session_reset.dart`,
  `debug/app_debug_entries.dart`; корневой `pubspec.yaml`.
- `tool/check_ui_kit.dart`, `mockoon/alimentgo_mock.json`, `android/app/src/{debug,profile}`.
- `docs/` — `decisions` (D42, пометка D40), `design`, `design-documentation`, `design/auth/`,
  `design/README`, `followups`, `open-questions`, `install`, `code_rules/codestyle…`, `CLAUDE.md`.

## Проверка

- `fvm dart run melos run analyze` — чисто (analyzer, DCL, bloc_lint, l10n, правило кита: 192 файла,
  голого Material нет).
- `fvm dart run melos run test` — зелено: core_contracts 30, network 65, tokens 35, common_base 54,
  debug_service 76, ui_kit 244, auth 289, приложение 47.
- Снимки: 44 новых (auth 28, кит 16), перегенерированы 15 в 6 группах кита (theme, buttons, inputs,
  blocks, feedback, navigation) — каждый открыт и сверен с референсом пакета.
- Сборка: `fvm flutter build apk --debug --dart-define=FLAVOR=dev` проходит,
  `networkSecurityConfig` в итоговом манифесте есть (проверено `aapt2 dump xmltree`).
- **На устройстве — ничего.** До шага 9 экраны входа из приложения недостижимы: граф роутов
  и `MaterialApp.router` появятся с `modules/navigation`. Mockoon не запускался: `mockoon-cli`
  на машине нет, формат окружения сверен со схемами Mockoon.app.
- Харнесс не запускался и не требуется: задача не трогает промпт, валидатор и контракт хода.

## Ревьюверу смотреть особо

- **D42 меняет поведение для всех будущих фич:** 5xx с `code` больше не `NetworkInfraFailure`,
  а значит, `RetryAttemptsUseCaseMixin` его не повторяет. Сейчас таких кодов только один
  (`mail_unavailable`).
- **`VerifyEmailBloc`** — самый сложный: две шкалы отсчёта (повтор и блокировка), один таймер,
  фазы `entering/verifying/locked`, «Подтвердить» после ошибки до правки кода.
- **`ConfirmDialog`**: системная «назад» = вторичное действие, `null` = закрытие; скрим не закрывает;
  при «уменьшить движение» — без длительности и сдвига. Правила живут в ките, а не у вызывающего.
- **Пароль виден в Alice и в логе `developer.log`** в dev-сборках — это D39 (дебаг без маскирования).
  Если это не устраивает, маскирование поля `password` — отдельная задача.
- **Новые API кита** (`TextLink`, `LinkedText`, `StickyActionBar.captionLink`, `ScreenHeader`
  без «назад») — их придётся держать; посмотреть, те ли это абстракции.
- Пакет дизайна лежит в `docs/design/auth/` побайтно: `screens.html` открывается без стилей кита
  (`_ds/` дизайнера в репозитории нет) — об этом написано в `docs/design/README.md`.

## Известные ограничения / TODO

- **Шаг 9 не сделан** (ждёт задачу навигации): роуты и врапперы входа, заглушки S2 и S4.1,
  `AuthGuard`, `SessionExpiredHandler` вместо `LoggingSessionLifecycleService`, правка
  `code_rules/navigation.md` про гварды. Что именно нужно от навигации — `docs/followups.md` §2.
- Пока шага 9 нет: **на устройстве не проверено ничего**, включая прогон по таблице Mockoon;
  для тестировщика это блокер.
- **iOS:** запрос на IP в локальной сети (`http://<IP>:5054`) на устройстве не проверялся. Не пройдёт —
  `NSAllowsLocalNetworking` в `ios/Runner/Info.plist`.
- **Нашёл по пути, решения владельца нет:** в `android/app/src/main/AndroidManifest.xml` нет
  разрешения `INTERNET` — оно только в debug и profile. Release-сборки, включая QA-сборку `dev`,
  в сеть не ходят вообще. Правка на одну строку; в эту задачу не вносил.
- Контракт `auth` в `openapi.yaml` — `proposed`: после подтверждения бэкендом сменить на `confirmed`.
- `attemptsLeft` из `code_invalid` лежит в стейте, но не показывается: текста для него в пакете нет.
- Вопрос дизайнеру №39 (S0, согласие не записалось) в `docs/questions-designer.md` не дописан —
  список передаёт владелец.

## Исправления по ревью (итерация 1)

Один коммит `a9ac646` (16-й в ветке), 11 файлов. Закрыты все шесть замечаний, осознанно
не исправленного нет.

**Важные**

1. **`INTERNET` в `android/app/src/main/AndroidManifest.xml`** — разрешение с комментарием, почему
   оно в `main`, а не в дебажных вариантах. Проверял не глазами, а слитым манифестом:
   `:app:processReleaseManifestForPackage` → разрешение есть, `networkSecurityConfig` нет (и не
   должен); `:app:processDebugManifestForPackage` → разрешение ровно одно (дубля с флаттеровским
   не возникает), `networkSecurityConfig` на месте. Закрывает пункт «Нашёл по пути…» в «Известных
   ограничениях» выше.
2. **`mail_unavailable` в моках** — три роута `mockoon/alimentgo_mock.json`: `register`
   и `email/resend` по `mailfail` в почте; `login` — правило из двух условий (`unverified`
   **и** `mailfail`, `rulesOperator: AND`), потому что письмо на входе уходит только
   неподтверждённому аккаунту, и `mailfail@…` не должен ломать обычный вход. Ответы — копия
   тела от `password/reset`, порядок: 503 первым, чтобы комбинация слов не уехала в 409/403.
   Таблица магических значений в `docs/install.md` дополнена тремя строками и абзацем про
   комбинирование слов.
3. **Вопросы дизайнеру** — в `docs/questions-designer.md` раздел «K. Всплыло на разработке»:
   №39 (S0, согласие не записалось), №40 (`authLoginInvalidCredentials` утверждает, что неверен
   именно пароль, а сервер отвечает одинаково), №41 (пароль длиннее 128 — см. пункт 4). Заодно
   описание ключа `authDisclaimerNotSaved` в ARB привязано к №39 вместо безномерного «⏳ дизайнер».
   Закрывает последний пункт «Известных ограничений».

**Незначительные**

4. **Длинный пароль на S1.2** — `AuthPasswordField` получает `errorText`, когда
   `PasswordCheck.fitsMaxLength` не выполнено: ошибка под полем, кнопка и так была выключена.
   `maxLength` у поля намеренно не ставил: обрезка молча испортит пароль из менеджера, и человек
   потом не войдёт — тест это фиксирует (`controller.text` остаётся полным). Текста в пакете
   дизайна нет, ключ `authPasswordTooLong` — черновик с пометкой «⏳ дизайнер №41».
   Снимок не добавлял: состояние черновое, покрыто виджет-тестом; появится текст — появится golden.
5. **`AuthFailureMapper._withInt`** принимает любой `num` (`900.0` → `900`): форма записи числа
   в JSON не должна стоить экрана. Строку (`"900"`) по-прежнему не принимаем — это расхождение
   с контрактом, и его лучше увидеть. Комментарий переписан под новое поведение.
6. **D40 в `docs/decisions.md`** — абзац переписан: запрет голых Material-виджетов включён в AG-0006
   вместе с экранами входа, приписки курсивом больше нет. Выключатель в скрипте остался — на нём
   держатся тесты `tool/check_ui_kit.dart`.

**Проверка.** `fvm dart run melos run analyze` — чисто; `fvm dart run melos run test` — зелено,
auth 289 → **291** (+2: длинный пароль на S1.2, дробное число в маппере), остальные пакеты без
изменений. Снимки не перегенерировались.

**Что по-прежнему не проверено** (для тестировщика ничего не изменилось): на устройстве — ничего,
экраны входа недостижимы до шага 9; Mockoon не запускался, новые правила сверены со схемой
окружения, а не прогоном запросов; iOS и локальная сеть — как было.
