import 'dart:async';

import 'package:auth/auth.dart';
import 'package:auto_route/auto_route.dart';
import 'package:flutter/widgets.dart';
import 'package:navigation/routes/app_router.dart';

/// Переходы с S0. Согласие принято — решает заново старт, а не экран:
/// ветвление живёт в одном месте (`ResolveStartTargetUseCase`).
class DisclaimerRouterImpl implements DisclaimerRouter {
  const DisclaimerRouterImpl();

  @override
  void goToStart(BuildContext context) =>
      unawaited(context.router.replace(const StartRoute()));
}
