import 'package:common_base/src/services/app_info.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:package_info_plus/package_info_plus.dart';

/// Читает версию из сборки (D71). Интерфейс — чтобы мокать в тестах.
abstract interface class AppInfoService {
  /// `null` — платформа не ответила: строка «Версия» остаётся без значения.
  Future<AppInfo?> read();
}

/// Через `package_info_plus`: версия та же, что в магазине, и без
/// `--dart-define` из CI, который легко забыть.
class PackageInfoAppInfoService implements AppInfoService {
  PackageInfoAppInfoService({required this._logger});

  final Logger _logger;

  /// Версия за процесс не меняется — читаем один раз.
  AppInfo? _cached;

  @override
  Future<AppInfo?> read() async {
    final cached = _cached;
    if (cached != null) return cached;

    try {
      final info = await PackageInfo.fromPlatform();

      return _cached = AppInfo(version: info.version, build: info.buildNumber);
    } on Object catch (error, stackTrace) {
      _logger.error(error, stackTrace, message: 'Версия сборки не прочитана');

      return null;
    }
  }
}
