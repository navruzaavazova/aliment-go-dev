# Навигация

Навигация на проекте — [auto_route 11.1.0](https://pub.dev/packages/auto_route/versions/11.1.0):
граф маршрутов, вложенные флоу и в дальнейшем дип-линки. Вся она живёт в одном модуле —
`modules/navigation` (D35).

**Версия не случайна.** Генератор для auto_route 10.x требует `analyzer >=8 <10`,
а `dart_code_linter` 4.3.0 — `>=10 <15`. Один pub workspace — один резолв, конфликт
неразрешим; рабочая связка одна: `auto_route: 11.1.0` + `auto_route_generator: 10.6.0`
+ `build_runner: 2.16.1`. Все три — точный пин, как и остальные зависимости проекта.
Связка подобрана под Flutter olamiz и проверена сборкой на Flutter 3.47.2 из `.fvmrc` (AG-0007).

## Где что лежит

```
modules/navigation/lib/
  routes/          app_router.dart (+ app_router.gr.dart), navigation_motion.dart,
                   transitions/ — транзишны переходов
  screen_wrappers/ врапперы экранов с @RoutePage() (в том числе враппер флоу с AutoRouter)
  router_impls/    реализации <feature>_router-интерфейсов
  guards/          гварды роутов
  services/        сервисы, которым нужен граф: реакция на истёкшую сессию
  stubs/           временные заглушки экранов, которых ещё нет
  di/              navigation_di_module.dart
  navigation.dart  барел: DI-модуль и UrlState, не более
```

Экран и его контракт переходов остаются в своём модуле, реализация — здесь.
Модуль навигации зависит от фичевых модулей; обратные импорты запрещены.

## Конфигурация роутера

Современная форма (`$AppRouter` из старых версий больше нет):

```dart
@AutoRouterConfig(replaceInRouteName: 'ScreenWrapper,Route')
class AppRouter extends RootStackRouter {
  AppRouter({required this.authGuard, super.navigatorKey});

  final AuthGuard authGuard;

  @override
  List<AutoRoute> get routes => <AutoRoute>[
    AutoRoute(page: CasesRoute.page, path: '/', initial: true),
  ];
}
```

`replaceInRouteName` даёт имена роутов по имени враппера (`CasesScreenWrapper` → `CasesRoute`),
поэтому параметр `name:` в аннотации не нужен.

Конфиг для `MaterialApp.router` строится **один раз** и лежит в DI лениво-синглтоном:
смена темы пересобирает `MaterialApp`, а с ним делегат и весь стек маршрутов.

Кодогенерация — `fvm dart run melos run gen`; `app_router.gr.dart` коммитится в git.

## Экран не знает про auto_route

`package:auto_route/` запрещён везде, кроме `modules/navigation` — правило
`avoid-banned-imports` в корневом `analysis_options.yaml`. Барел модуля реэкспортирует
из библиотеки только `UrlState` (нужен composition root'у для `RouterConfig<UrlState>`),
поэтому обойти запрет через него нельзя.

Отсюда два следствия:
1. **Врапперы экранов.** Аннотация `@RoutePage()` ставится на враппер в `screen_wrappers/`,
   а не на сам экран.
2. **Роутер экрана.** Экран ходит только через свой интерфейс.

## Один экран — один роутер

Каждый экран имеет свой роутер, отвечающий за переходы **с** этого экрана. Интерфейс живёт
в модуле экрана, в директории `router/` на одном уровне с `data`, `domain` и `presentation`;
имя — экран плюс суффикс `_router`:

```dart
// modules/cases/lib/router/cases_router.dart
abstract interface class CasesRouter {
  void openCase(BuildContext context, String caseId);
}
```

Реализация — в `modules/navigation/lib/router_impls/`, на `context.router`:

```dart
class CasesRouterImpl implements CasesRouter {
  const CasesRouterImpl();

  @override
  void openCase(BuildContext context, String caseId) =>
      unawaited(context.router.push(CaseRoute(caseId: caseId)));
}
```

**Роутер приходит в экран из враппера, а не из DI:**

```dart
@RoutePage()
class CasesScreenWrapper extends StatelessWidget {
  const CasesScreenWrapper({super.key});

  @override
  Widget build(BuildContext context) =>
      const CasesScreen(router: CasesRouterImpl());
}
```

Регистрация роутеров в DI дала бы скрытую связь: DI-модуль экрана свою зависимость
не объявляет, и ошибка вылезала бы только в рантайме. Роутер при этом не попадает
в аргументы роута — дип-линки остаются чистыми.

Роутер не содержит полей, не используется для передачи данных на экран (для этого —
конструкторы страниц и DI-модули) и не содержит `pop` на родителя: за возврат отвечает
родительский экран. Данные с дочерних экранов возвращаются коллбэками, а не через `pop`.
Диалоги ухода с экрана — тоже часть навигации и делегируются роутеру.

## Гварды

Гвард — второй рубеж после экрана, который принял решение первым. Критерий проверки
у обоих обязан быть один, источник истины — сервис, а не собственная копия логики.
Гвард вешается на роут (`guards: <AutoRouteGuard>[...]`) и живёт в DI: ему нужны сервисы.
В граф он приходит параметром конструктора `AppRouter` — сам роутер к контейнеру не ходит.
В alimentgo это `AuthGuard` на `TokensService.hasLiveSession` — тот же источник, что у старта
(AG-0007, D43).

**Простой редирект.** Метода `resolver.redirect` в auto_route 11 нет — в 11.0.0 его
переименовали в `redirectUntil`. Увести на другой экран, не возвращая потом «на место», —
это `router.push(<роут>)` плюс `resolver.next(false)`: ровно то, что делает штатная фабрика
`AutoRouteGuard.redirect`. Защищённый роут в стек не встаёт, «назад» возвращает туда, откуда
пришли. Так сейчас работает `AuthGuard` (AG-0007).

**Редирект с возвратом на место.** `redirectUntil` в auto_route 11 ставит роут поверх и
ждёт `resolver.next()`: по `next(true)` он снимает свой роут одним движением и продолжает
исходную навигацию. Экран, на который увели, получает `resolver.next` колбэком в аргументах
роута и зовёт его по успеху; закрытие роута крестиком или системным «назад» `redirectUntil`
замечает сам и отвечает `next(false)`. Цена — новый аргумент роута и опциональный колбэк
в экране входа, поэтому в alimentgo он ждёт настоящих защищённых экранов.

## Транзишны

Вид переходов — из дизайна alimentgo. Реализация — `routes/transitions/`, тайминги —
`routes/navigation_motion.dart`.

Длительность читается из `MediaQuery.disableAnimationsOf(context)` внутри
`customRouteBuilder` — контекст там есть. Кривая задаётся через
`animation.drive(CurveTween(...))`, а не `CurvedAnimation`: последний подписывается
на родительскую анимацию и требует `dispose`, звать который в билдере роута некому.

## Вложенные флоу

Саброуты объявляются в `app_router.dart` через `children` родительского роута;
родительский экран обязан содержать `AutoRouter` (или наследника). Флоу, который
поднимается из разных мест, объявляется корневым роутом, а не ребёнком одного экрана.
Внутри флоу `context.router` — его собственный роутер: шаг вперёд и назад делаются на нём,
закрытие флоу целиком — `context.router.root.maybePop()`.

Аргументы роута — данные экрана, не роутеры: роутер по-прежнему приходит из враппера.

**Флоу, который сам решает, с какого шага начать** (анкета `/intake`, AG-0010): у детей нет
`initial`, пустой вложенный стек рисует фон темы. Корень флоу читает свои данные и командует
роутеру собрать стек одним `context.innerRouterOf<StackRouter>(<Корень>Route.name)?.replaceAll([...])` —
навигатор создаётся сразу со всеми страницами, без анимации, и «назад» идёт по ним. Вложенный
`AutoRouter` мог ещё не смонтироваться — тогда повтор после кадра. Гвард стоит на корне: мимо него
к детям не попасть. Скоуп DI открывает корень, экраны шагов делят его (скоупы считают ссылки).

## Вкладки

В карте экранов вкладок нет. Если появятся — известные ловушки:

- **Гварды на вкладках не работают.** `TabsRouter.setActiveIndex` переключает вкладку мимо
  `StackRouter._push`, где auto_route спрашивает гварды, — `guards:` на дочернем роуте вкладки
  не выстрелит ни по тапу, ни по `navigate`. Проверку перед защищённой вкладкой делает блок
  оболочки тем же сервисом, что и гвард.
- **Вкладке с несколькими экранами нужен вложенный стек:** враппер вкладки содержит
  `AutoRouter()`, экраны объявляются её `children`. Таб-бар остаётся виден, экран под верхним
  сохраняет состояние и скролл, системный «назад» снимает верхний экран вкладки, не доходя
  до `PopScope` оболочки.
- **`maintainState`** у дочернего роута вкладки по умолчанию `true`: вкладка живёт в памяти.
  Нужен свежий экран при каждом заходе — `maintainState: false`.
- Активный индекс принадлежит `TabsRouter`: враппер читает его
  (`AutoTabsRouter.of(context, watch: true).activeIndex`) и отдаёт экрану параметром.
  Своей копии индекса экран не держит.

## Модальный шит на корне

Шит, скрим которого должен закрыть всё, включая таб-бар, — роут на корне
(`context.router.root`), а не во вложенном стеке. Переход — `PageRouteBuilder`
с `opaque: false`, `barrierDismissible: true`, цветом скрима из темы и `barrierLabel`
для скринридера. Открывающий хелпер не кладёт второй такой же шит, если он уже
в `stackData` (два быстрых тапа).

- **Результат — колбэк из аргументов роута, а не значение pop.** Барьер и системный «назад»
  снимают роут с `null`, так что `push<T>` отдал бы результат только части путей закрытия.
  Колбэк зовёт один `PopScope` вида шита (`onPopInvokedWithResult`, по `didPop`).
  `canPop: false` не ставим — скрим и «назад» перестали бы закрывать шит. `PopScope` читает
  данные синхронно, в момент pop, поэтому всё, что должно уйти в результат, к этому моменту
  уже лежит в блоке.
- **Шит с шагами.** Системный «назад» на втором шаге возвращает на первый через дочерний
  `BackButtonDispatcher`, а не `PopScope`: `PopScope(canPop: false)` перехватил бы и закрытие
  скримом, которое идёт через тот же `Navigator.maybePop`.

  ```dart
  _backButton ??=
      Router.maybeOf(context)?.backButtonDispatcher
          ?.createChildBackButtonDispatcher()
        ?..addCallback(_onSystemBack)
        ..takePriority();
  ```

  Колбэк отвечает `true` только на внутреннем шаге и только пока роут шита текущий
  (`ModalRoute.isCurrent`), иначе `false`. В `dispose` колбэк снимается.
  `BackButtonListener` из Flutter для этого не годится — в тестах без `MaterialApp.router`
  он падает.
- **Корень страницы шита — прозрачный `Material`:** роут-шит не даёт материала в предках,
  а `TextField` без него падает.

## Диалоги через роутер

Диалог ухода с экрана — часть навигации: экран просит роутер
(`<Screen>Router.showXxx(context, …) → Future<Choice?>`), роутер показывает `showDialog`
с виджетом диалога из модуля экрана и отдаёт выбор. Правила диалога (закрывает ли его
скрим, что значит системный «назад») задаются в одном месте — в реализации роутера и `PopScope`
самого диалога, а экран только реагирует на результат. Голого `showDialog` в коде экранов нет.

## Что вне графа

Дебаг-инструменты в граф роутов не входят: они живут на обычном `Navigator` через общий
`GlobalKey<NavigatorState>` из DI. Дев-тул не должен попадать в продуктовую навигацию
и в дип-линки. Что перенесено и в каком виде — `modules/debug_service`, D39.

**Следствие, которое надо знать:** экраны дебага — pageless-роуты поверх текущего
page-роута, и смена page-роута их закрывает (`DefaultTransitionDelegate`: уходящий
page-роут получает `markForPop`, pageless-роут над ним — тоже). Поведение штатное
для Navigator и касается только дебаг-сборок.
