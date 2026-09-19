import 'dart:developer' as developer;

import 'package:common_base/src/flavor_config.dart';

/// Предупреждение о нарушении контракта: в prod — тишина, в dev — лог и
/// (по умолчанию) [StateError], чтобы баг заметили сразу.
/// Это ошибка программиста, а не бизнес-ошибка — поэтому не `AppFailure`.
void printWarning(String message, {Object? error, bool throwIfDev = true}) {
  if (FlavorConfig.isProd) return;

  developer.log(message, name: 'app.warning', error: error);

  if (throwIfDev && FlavorConfig.isDev) throw StateError(message);
}
