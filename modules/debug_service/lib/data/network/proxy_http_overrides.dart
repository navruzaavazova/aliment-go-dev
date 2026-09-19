import 'dart:io';

import 'package:debug_service/domain/entities/debug_config.dart';

/// Весь трафик процесса — через прокси (Charles), с отключённой проверкой
/// сертификата: иначе HTTPS через подменный CA не пройдёт.
///
/// Ставится только там, где доступен дебаг — см. [apply].
class ProxyHttpOverrides extends HttpOverrides {
  ProxyHttpOverrides(this.proxyAddress);

  final String proxyAddress;

  /// Единственная точка включения прокси. В сборке без дебага (и при
  /// выключенном/невалидном прокси) глобальные overrides сбрасываются —
  /// проверка TLS должна работать штатно.
  ///
  /// Известное ограничение: `Image.network` держит свой `HttpClient`, созданный
  /// один раз на процесс. Смена прокси действует на все запросы `Dio`, но не
  /// на уже созданный клиент картинок — для них нужен реальный перезапуск
  /// приложения, in-process рестарта мало.
  static void apply(DebugConfig config, {required bool isDebugAvailable}) {
    final isProxyActive =
        isDebugAvailable && config.isProxyEnabled && config.isValidProxyAddress;

    HttpOverrides.global = isProxyActive
        ? ProxyHttpOverrides(config.proxyAddress)
        : null;
  }

  /// Значение для `HttpClient.findProxy`. Отдельным методом, потому что
  /// само свойство write-only — проверить установленное значение нельзя.
  String findProxyFor(Uri _) => 'PROXY $proxyAddress';

  @override
  HttpClient createHttpClient(SecurityContext? context) =>
      super.createHttpClient(context)
        ..findProxy = findProxyFor
        // Скобки обязательны: без них каскад уедет внутрь лямбды.
        ..badCertificateCallback = ((_, _, _) => true);
}
