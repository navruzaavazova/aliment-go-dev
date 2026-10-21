import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:flutter/widgets.dart';
import 'package:navigation/routes/app_router.dart';

/// Возврат после сворачивания (D68, SPEC AG-0029 §6): меньше [threshold]
/// в фоне — тот же экран; [threshold] и больше — старт заново, незаконченная
/// анкета остаётся черновиком.
///
/// Время ухода в фон — в памяти: выгрузка системой и так даёт холодный
/// старт. Регистрируется в composition root ([attach]) и снимается при
/// сбросе DI ([detach]).
class BackgroundResetObserver with WidgetsBindingObserver {
  BackgroundResetObserver({
    required this.router,
    required this.clock,
    this.threshold = const Duration(hours: 24),
  });

  final AppRouter Function() router;
  final AppClock clock;
  final Duration threshold;

  DateTime? _pausedAt;

  void attach() => WidgetsBinding.instance.addObserver(this);

  void detach() => WidgetsBinding.instance.removeObserver(this);

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.paused:
        _pausedAt ??= clock.now();
      case AppLifecycleState.resumed:
        final pausedAt = _pausedAt;
        _pausedAt = null;
        if (pausedAt == null) return;
        if (clock.now().difference(pausedAt) < threshold) return;

        unawaited(router().replaceAll(<PageRouteInfo>[const StartRoute()]));
      case AppLifecycleState.detached ||
          AppLifecycleState.inactive ||
          AppLifecycleState.hidden:
        break;
    }
  }
}
