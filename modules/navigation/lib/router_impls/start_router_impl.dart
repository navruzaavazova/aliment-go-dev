import 'dart:async';

import 'package:auth/auth.dart';
import 'package:auto_route/auto_route.dart';
import 'package:flutter/widgets.dart';
import 'package:navigation/routes/app_router.dart';
import 'package:navigation/routes/session_expiry.dart';

/// Переходы со старта. `replace` и `replaceAll`, а не `push`: невидимый
/// стартовый экран уходит из стека — назад к нему не возвращаются.
class StartRouterImpl implements StartRouter {
  const StartRouterImpl();

  @override
  void goToDisclaimer(BuildContext context) =>
      unawaited(context.router.replace(const DisclaimerRoute()));

  @override
  void goToHome(BuildContext context) =>
      unawaited(context.router.replaceAll(<PageRouteInfo>[const CasesRoute()]));

  /// Процесс перезапустился после 401 (D70): стека нет, только вход —
  /// после него на список дел.
  @override
  void goToSessionExpired(BuildContext context, {required String? email}) =>
      unawaited(
        context.router.replaceAll(<PageRouteInfo>[
          LoginRoute(expiry: SessionExpiry(email: email)),
        ]),
      );
}
