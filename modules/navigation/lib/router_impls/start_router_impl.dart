import 'dart:async';

import 'package:auth/auth.dart';
import 'package:auto_route/auto_route.dart';
import 'package:flutter/widgets.dart';
import 'package:navigation/routes/app_router.dart';

/// Переходы со старта. `replace` и `replaceAll`, а не `push`: невидимый
/// стартовый экран уходит из стека — назад к нему не возвращаются.
class StartRouterImpl implements StartRouter {
  const StartRouterImpl();

  @override
  void goToDisclaimer(BuildContext context) =>
      unawaited(context.router.replace(const DisclaimerRoute()));

  @override
  void goToLogin(BuildContext context) =>
      unawaited(context.router.replace(const LoginRoute()));

  @override
  void goToHome(BuildContext context) => unawaited(
    context.router.replaceAll(<PageRouteInfo>[const CasesStubRoute()]),
  );
}
