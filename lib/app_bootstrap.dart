import 'dart:async';

import 'package:alimentgo/alimentgo_app.dart';
import 'package:alimentgo/config/store_links.dart';
import 'package:alimentgo/core/debug_session_reset.dart';
import 'package:alimentgo/debug/app_debug_entries.dart';
import 'package:alimentgo/di/core_di_module.dart';
import 'package:app_update/app_update.dart';
import 'package:auth/auth.dart';
import 'package:case_data/case_data.dart';
import 'package:common_base/bloc.dart';
import 'package:common_base/di.dart';
import 'package:common_base/localization.dart';
import 'package:common_base/services.dart';
import 'package:common_base/storage.dart';
import 'package:common_base/utils.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:debug_service/debug_service.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:navigation/navigation.dart';
import 'package:network/network.dart';
import 'package:ui_kit/ui_kit.dart';

/// Composition root приложения: флейвор → логи → DI → прокси → корень.
/// Вместе с `_screen.dart` — единственные места, где обращаются к DI-контейнеру
/// (см. `docs/code_rules/di.md`).
///
/// Сборка — по флейвору `FLAVOR=dev|prod`: отдельного режима с прямым вызовом
/// модели нет, модель вызывает только бэкенд (D4, D17, Q18 закрыт в AG-0055).
abstract final class AppBootstrap {
  /// Флейвор сборки: `--dart-define=FLAVOR=dev|prod`. Отдельных entry point'ов
  /// пока нет, QA получают release-сборку с `FLAVOR=dev`.
  static const String _flavorDefine = String.fromEnvironment('FLAVOR');

  static late final bool _isDebugAvailable;

  /// Единственный Talker процесса: создаётся до DI и переживает рестарт —
  /// на него ссылаются глобальные `Bloc.observer` и обработчики ошибок,
  /// а история логов не должна теряться при смене сервера.
  static late final Talker _talker;

  static late CoreDiModule _coreModule;

  /// Удаление с отменой уходит, когда приложение уходит в фон (AG-0031):
  /// тост «Отменить» в фоне никто не нажмёт, а процесс могут убить.
  static AppLifecycleListener? _removalFlush;

  static Future<void> start() async {
    WidgetsFlutterBinding.ensureInitialized();

    FlavorConfig.current = FlavorConfig.resolve(
      define: _flavorDefine,
      isReleaseMode: kReleaseMode,
    );
    _isDebugAvailable = DebugAvailability.resolve(
      isDebugMode: kDebugMode,
      flavor: FlavorConfig.current,
    );

    _talker = createAppTalker(isDebugAvailable: _isDebugAvailable);
    attachTalkerErrorHandlers(_talker, isDebugAvailable: _isDebugAvailable);
    if (_isDebugAvailable) {
      Bloc.observer = createTalkerBlocObserver(_talker);
    }

    // DateFormat с явной локалью падает без символов, а первый экран может
    // показать дату раньше, чем кто-либо это заметит.
    await AppDateFormat.ensureInitialized();

    await _initDi();

    runApp(_buildApp());
  }

  /// Рестарт из дебаг-меню: чистое дерево, новый DI, новые baseUrl и прокси.
  /// Токены при смене сервера чистит [AppRestarter] до вызова — здесь только
  /// пересборка.
  static Future<void> restart() async {
    final app = Completer<Widget>();

    // Другой ключ у корня — старое дерево гарантированно размонтируется,
    // и `DiScopeWidget`и успевают запустить `popScope` до сброса DI.
    // Кадр ждёт только размонтирование; завершения самих дропов (диспозеры
    // блоков и сервисов асинхронные) ждёт `resetDi`.
    runApp(AppRoot(key: UniqueKey(), app: app.future));
    await WidgetsBinding.instance.endOfFrame;

    try {
      await BaseDiModule.resetDi();
      await _initDi();
      app.complete(_buildApp());
    } on Object catch (error, stackTrace) {
      // Иначе пустой экран навсегда: дерево уже выброшено, а нового не будет.
      _talker.handle(error, stackTrace, 'Рестарт не удался');
      app.completeError(error, stackTrace);
    }
  }

  static Future<void> _initDi() async {
    _coreModule = CoreDiModule(
      talker: _talker,
      isDebugAvailable: _isDebugAvailable,
      restartApp: restart,
    );
    await BaseDiModule.initDi(_coreModule);

    // Возврат в приложение (D68): сброс на старт после 24 ч в фоне
    // и отметка «открыто» у дела из анкеты. Снимает их сброс DI.
    _coreModule.get<BackgroundResetObserver>().attach();
    _coreModule.get<CreatedCaseVisitMarker>().attach();
    // Вердикт сервера о версии контракта помнится между запусками (D70).
    _coreModule.get<UpgradeRequirementImpl>().attach();
    _removalFlush?.dispose();
    final removals = _coreModule.get<CaseRemovalQueue>();
    _removalFlush = AppLifecycleListener(
      onHide: () {
        // Тост «Отменить» снимается вместе с отправкой: после возврата
        // в приложение отменять уже нечего.
        Toast.dismissCurrent();
        unawaited(removals.flush());
      },
    );

    // Сохранённый конфиг существует только для дебаг-сборок: в prod его
    // не читаем вовсе, а `HttpOverrides.global` в свежем процессе и так null.
    final debugConfig = _isDebugAvailable
        ? _coreModule.get<DebugConfigStorage>().read()
        : null;
    if (debugConfig != null) {
      // Прокси — до первого запроса.
      ProxyHttpOverrides.apply(debugConfig, isDebugAvailable: true);
    }

    _logStartup(debugConfig);
  }

  /// Первая запись в ленте: с каким сервером и прокси работает эта сборка.
  /// Повторяется на каждом рестарте — «на каком я сервере» видно сразу.
  static void _logStartup(DebugConfig? debugConfig) {
    final proxy = debugConfig != null && debugConfig.isProxyEnabled
        ? debugConfig.proxyAddress
        : 'выкл';

    _coreModule.get<Logger>().info(
      'Старт: flavor=${FlavorConfig.current.name}, '
      'дебаг=${_isDebugAvailable ? 'доступен' : 'выключен'}, '
      'baseUrl=${_coreModule.get<NetworkConfig>().baseUrl}, '
      'прокси=$proxy',
    );
  }

  /// «Сбросить сессию» из дебаг-меню — собирается здесь, из хранилищ
  /// корневого скоупа: у модуля auth в этот момент своего скоупа может
  /// не быть.
  static Future<void> _resetSession() => DebugSessionReset(
    authReset: AuthLocalReset(
      localStorage: _coreModule.get<LocalStorage>(),
      secureStorage: _coreModule.get<SecureStorage>(),
    ),
    localData: _coreModule.get<List<LocalDataReset>>(),
    restarter: _coreModule.get<AppRestarter>(),
    logger: _coreModule.get<Logger>(),
  )();

  static Widget _buildApp() {
    // Ключ нужен только дебаг-оверлею: продуктовая навигация ходит через
    // конфиг роутера, внутри которого лежит этот же ключ.
    final navigatorKey = _coreModule.get<GlobalKey<NavigatorState>>();
    final routerConfig = _coreModule.get<RouterConfig<UrlState>>();

    // Блок обновления — над навигатором (D70), дебаг-оверлей — снаружи,
    // как и был. Снять блок в dev — выключить `426` в Mockoon: первый же
    // ответ, принявший версию, его снимает.
    Widget gated(Widget? child) => UpgradeGate(
      requirement: _coreModule.get<UpgradeRequirement>(),
      links: appStoreLinks,
      urlLauncher: _coreModule.get<AppUrlLauncher>(),
      backButtonDispatcher: routerConfig.backButtonDispatcher,
      child: child ?? const SizedBox.shrink(),
    );

    return AlimentgoApp(
      routerConfig: routerConfig,
      builder: _isDebugAvailable
          ? (context, child) => DebugOverlay(
              navigatorKey: navigatorKey,
              entries: appDebugEntries(onResetSession: _resetSession),
              child: gated(child),
            )
          : (context, child) => gated(child),
    );
  }
}
