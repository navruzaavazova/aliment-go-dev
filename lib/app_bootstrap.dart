import 'package:alimentgo/alimentgo_app.dart';
import 'package:alimentgo/di/core_di_module.dart';
import 'package:common_base/di.dart';
import 'package:common_base/localization.dart';
import 'package:common_base/utils.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:network/network.dart';

/// Composition root приложения: флейвор → даты → DI → корень.
/// Вместе с `_screen.dart` — единственные места, где обращаются к DI-контейнеру
/// (см. `docs/code_rules/di.md`).
///
/// Минимальный (AG-0003): без Talker, `restart()`, прокси и дебаг-меню —
/// вернутся с `debug_service` (`docs/followups.md` §3). Режим — `FLAVOR`,
/// а не `APP_MODE`, до решения ⏳ Q18.
abstract final class AppBootstrap {
  /// Флейвор сборки: `--dart-define=FLAVOR=dev|prod`.
  static const String _flavorDefine = String.fromEnvironment('FLAVOR');

  /// Адрес бэкенда: `--dart-define=API_BASE_URL=https://...`. Бэкенда пока
  /// нет — по умолчанию пусто.
  static const String _apiBaseUrlDefine = String.fromEnvironment(
    'API_BASE_URL',
  );

  static Future<void> start() async {
    WidgetsFlutterBinding.ensureInitialized();

    FlavorConfig.current = FlavorConfig.resolve(
      define: _flavorDefine,
      isReleaseMode: kReleaseMode,
    );

    // DateFormat с явной локалью падает без символов, а первый экран может
    // показать дату раньше, чем кто-либо это заметит.
    await AppDateFormat.ensureInitialized();

    final coreModule = CoreDiModule(
      apiBaseUrl: _apiBaseUrlDefine,
      isLoggingEnabled: kDebugMode,
    );
    await BaseDiModule.initDi(coreModule);

    coreModule.get<Logger>().info(
      'Старт: flavor=${FlavorConfig.current.name}, '
      'baseUrl=${coreModule.get<NetworkConfig>().baseUrl}',
    );

    runApp(const AlimentgoApp());
  }
}
