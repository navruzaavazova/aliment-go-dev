# Dependency injection

DI на проекте — [get_it](https://pub.dev/packages/get_it) плюс ручной `BaseDiModule`
из `package:common_base/di.dart`. Кодогенерации (injectable) нет: она лечит только бойлерплейт
регистраций, скоупы всё равно пишутся руками, а два механизма рядом — худший из миров (D31).

DI-модули решают две задачи: инъекция зависимостей и **ограничение области видимости** — каждый
экран/фича живёт в своём скоупе get_it, который создаётся при входе и дропается при выходе.

## Два вида модулей

- **`CoreDiModule`** (`lib/di/core_di_module.dart`) — инфраструктура, общая для всех фич:
  `Logger`, `Dio`/`RestClientService`, хранилища, сервисы. Регистрируется один раз
  в `AppBootstrap` (`lib/app_bootstrap.dart`): `await BaseDiModule.initDi(coreModule)`.
  **Фичи сюда не добавляются** — исключение одно: корневая часть фичи через `dependencies`
  (раздел ниже).
- **Модуль экрана/фичи** — в папке `di/` фичи, на одном уровне с `data`, `domain`, `presentation`.
  Имя — название фичи + суффикс `DiModule`, файл `<feature>_di_module.dart`.

![feature_structure](../assets/arch_pics/feature_structure.png)

Реализацию интерфейса выбирает регистрация в DI-модуле, а не экран и не блок. Сейчас у интерфейсов
одна реализация — HTTP к серверу; до бэкенда сервер — Mockoon (D17, D41).

## Корневая часть фичевого модуля

Иногда части фичи нужно жить дольше её экранов: одно значение на всё приложение или кэш,
который наполняется ещё до первого экрана фичи. Тогда у фичи появляется второй модуль —
**корневая часть** `<Feature>SharedDiModule` в той же папке `di/`. Своего скоупа у неё нет:
её перечисляют в `CoreDiModule.dependencies`, и она регистрируется в корне через `init()`,
как любой модуль из `dependencies`.

- В корень уходит **только то, что обязано пережить экраны фичи или понадобиться раньше них.**
  Юзкейсы экранов и блоки остаются в модуле фичи и её скоупе.
- Код остаётся в модуле фичи: Core только перечисляет корневую часть в `dependencies`
  и о её содержимом не знает.
- Регистрации скоупа фичи берут корневые, обратное запрещено: корень не видит скоуп экранов.
- Фабрика или синглтон — по времени жизни значения, а не по месту регистрации. Кэши
  и значения на всё приложение — `registerLazySingleton`; то, что собирается из текущих
  настроек (источник данных по режиму запуска), — `registerFactory`.
- Тесты, которые поднимают экраны фичи на настоящем DI (граф навигации, приложение),
  регистрируют корневую часть сами поверх своих моков: `const <Feature>SharedDiModule().init()`
  в обвязке теста.

Пример — `IntakeSharedDiModule` (AG-0012, D51): отправка черновика анкеты живёт весь процесс,
потому что её делят анкета, перенос дела после входа и S5. Один `IntakeSyncServiceImpl`
регистрируется под двумя интерфейсами — `IntakeSyncService` для анкеты и доменным
`PendingCaseService` (`case_data`) для ситуации: две регистрации одного класса дали бы две
отправки и гонку за ключ идемпотентности. Домен дела (`CaseDiModule`) ради этого тоже стоит
в `CoreDiModule.dependencies`, а не в зависимостях модулей фич.

### Списки обработчиков в корне

Когда инфраструктуре нужно оповестить фичи о событии, она знает интерфейс из `common_base`,
а список реализаций собирает `CoreDiModule`: `List<LocalDataReset>` — конец сессии
(AG-0009), `List<SessionOpenedListener>` — начало сессии (AG-0012). Тот, кто зовёт
(`SessionExpiredHandler`, `SessionOpener`), о фичах не знает; сбой одного обработчика
остальных не останавливает.

### Модуль, которому нужен чужой

Модуль может объявлять интерфейс, а реализацию к нему давать другой модуль: `modules/tokens`
объявляет `SessionLifecycleService`, а регистрирует его `NavigationDiModule` — увести на вход
умеет только тот, кто знает граф роутов (AG-0007).

Связь односторонняя и в коде не видна: `getIt<TokensService>()` без поднятого
`NavigationDiModule` упадёт в рантайме на резолве `SessionLifecycleService`. Правила:

- **Оба модуля перечислены в `CoreDiModule.dependencies`** — и в том порядке, в котором
  реализация приезжает не позже первого обращения. Все регистрации ленивые, поэтому
  достаточно, чтобы к первому резолву оба модуля были проинициализированы.
- **Doc-комментарий в обоих местах:** у интерфейса — кто его регистрирует, у модуля-владельца
  интерфейса — что он этого не делает.
- **Тест, который поднимает только один модуль, обязан зарегистрировать недостающее сам**
  (`modules/tokens/test` подставляет свой `SessionLifecycleService`).
- Модулей с такой связью держим считанные единицы: каждая — место, где DI падает
  не там, где ошиблись.

## Как экран получает зависимости

Экземпляр модуля создаётся в конструкторе экрана дефолтным значением параметра `module`,
скоуп держит `DiScopeWidget`, зависимости берутся через `module.get<T>()`.

``` dart
class PdfViewerScreen extends StatelessWidget {
  const PdfViewerScreen({
    required this.model,
    this.module = const PdfViewerDiModule(),
    super.key,
  });

  final PdfViewerModel model;
  final PdfViewerDiModule module;

  @override
  Widget build(BuildContext context) => DiScopeWidget<PdfViewerDiModule>(
        module: module,
        builder: (context, module) => BlocProvider(
          create: (_) => module.get<PdfViewerBloc>(),
          child: const PdfViewerView(),
        ),
      );
}
```

**Вызов DI-контейнера — только в `_screen.dart`.** Блоки, use case'ы, репозитории и data source'ы
получают зависимости через конструктор. `GetIt.I<T>()` «из любого места», статические
геттеры-локаторы (старый `DiGetter`) — запрещены: они прячут зависимости и ломают тесты.

Единственное исключение — **composition root** `lib/app_bootstrap.dart`: он владеет жизненным циклом
DI (`initDi`, `resetDi` при рестарте из дебаг-меню) и собирает корневой виджет, поэтому берёт
из контейнера `GlobalKey<NavigatorState>` и конфиг дебага. Резолвит он через `DiResolver`
core-модуля (`module.get<T>()`), а не через `GetIt.I` напрямую. Новые обращения к контейнеру
из других мест — это ошибка, а не «ещё одно исключение».

## Структура модуля

Регистрации — в `initModule(GetIt getIt)`, сгруппированные по слоям с аннотацией-комментарием.
Синтаксическим сахаром get_it не злоупотребляем — читаемость важнее.

``` dart
class PdfViewerDiModule extends BaseDiModule {
  const PdfViewerDiModule();

  @override
  void initModule(GetIt getIt) {
    getIt

      ///
      /// Data
      ..registerFactory<PdfRemoteDataSource>(
        () => PdfRemoteDataSourceImpl(restClient: getIt<RestClientService>()),
      )
      ..registerFactory<PdfViewerRepository>(
        () => PdfViewerRepositoryImpl(
          remoteDataSource: getIt<PdfRemoteDataSource>(),
          fileStorage: getIt<FileStorage>(),
        ),
      )

      ///
      /// Domain
      ..registerFactory<DownloadPdfUseCase>(
        () => DownloadPdfUseCase(repository: getIt<PdfViewerRepository>()),
      )

      ///
      /// Presentation
      ..registerFactory<PdfViewerBloc>(
        () => PdfViewerBloc(downloadPdfUseCase: getIt<DownloadPdfUseCase>()),
      );
  }
}
```

Модуль, которому нужны регистрации другого модуля в том же скоупе, объявляет его
в `dependencies` — они инициализируются первыми:

``` dart
const PlanDiModule() : super(dependencies: const [DocumentsDiModule()]);
```

## API `BaseDiModule`

| Член | Что делает |
|---|---|
| `initModule(GetIt)` | регистрации модуля — единственный обязательный метод |
| `dependencies` | модули, инициализируемые в том же скоупе перед этим |
| `init()` / `initAsync()` | регистрация в **текущем** скоупе без создания нового (core-модуль, `dependencies`); `initAsync` дополнительно ждёт `allReady()` |
| `pushScope()` / `pushScopeAsync()` | создать скоуп модуля и зарегистрировать всё; повторный push того же модуля только увеличивает счётчик ссылок |
| `popScope()` | уменьшить счётчик; на последней ссылке — `onPopScope` и `dropScope` |
| `onPopScope(GetIt)` | хук перед реальным дропом скоупа (вызывается один раз, не на каждый pop) |
| `scopeName` | имя скоупа, по умолчанию — имя класса модуля |
| `get<T>()` / `isRegistered<T>()` | контракт `DiResolver` для `_screen.dart` |
| `static initDi(module)` | точка входа приложения: `init()` core-модуля + `allReady()` |
| `static resetDi()` | полный сброс: регистрации, скоупы и счётчики. Только рестарт приложения из дебаг-меню; после него обязателен новый `initDi`. Перед сбросом дожидается незавершённых `dropScope` (см. ниже) |

## Скоупы: что важно помнить

- Скоупы считают ссылки: N × `pushScope` → N × `popScope`. Два экрана с одним модулем в стеке
  делят скоуп, он дропается при закрытии последнего. Для стековой навигации это корректно.
- `GetIt.dropScope(name)` в get_it 9 дропает **только именованный скоуп**, без каскада
  (каскадное поведение было в 7.x). Свой скоуп на таб технически допустим. Но общие для
  табов / `IndexedStack` зависимости регистрирует родительский экран (родительский модуль
  или `dependencies`): у табов общий lifetime, и владелец общего скоупа должен быть один.
- Асинхронные синглтоны (`registerSingletonAsync`, `registerSingletonWithDependencies`)
  доступны после `pushScopeAsync()` / `initAsync()` — они ждут `allReady()`.
- **Дроп скоупа асинхронный, и `resetDi` обязан его дождаться.** `DiScopeWidget.dispose`
  синхронный и запускает `popScope` без `await`, а `GetIt.reset()` внутри идёт по своему
  списку скоупов по индексам, с `await` между обращениями: скоуп, покинувший список в этот
  момент, роняет сброс `RangeError (length)` — на устройстве так падал рестарт из дебаг-меню.
  Поэтому `BaseDiModule` держит незавершённые дропы и ждёт их в `resetDi`; одного
  `await endOfFrame` перед сбросом недостаточно — кадр не ждёт асинхронные диспозеры.

## DI и тестирование

В unit- и widget-тестах создаём моковые модули, регистрирующие моки слоёв, — компоненты не пойдут
в сеть и не тронут платформенные каналы. Состояние get_it и счётчики скоупов сбрасываем перед
каждым тестом:

``` dart
setUp(() async {
  await GetIt.instance.reset();
  BaseDiModule.resetLaunchedScopes();
  await BaseDiModule.initDi(const TestCoreDiModule());
});
```

Пример появится с переносом ядра — `packages/common_base/test/di/` и `test/widget_test.dart` в корне.
