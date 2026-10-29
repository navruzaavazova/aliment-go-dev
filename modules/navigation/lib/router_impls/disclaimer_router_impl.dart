import 'dart:async';

import 'package:auth/auth.dart';
import 'package:auto_route/auto_route.dart';
import 'package:flutter/widgets.dart';
import 'package:navigation/routes/app_router.dart';

/// Переходы с S0. Повторное согласие — решает заново старт, а не экран:
/// ветвление живёт в одном месте (`ResolveStartTargetUseCase`). Первое
/// согласие и «У меня уже есть аккаунт» ведут дальше сами (D51): под ними
/// список дел — корень стека, куда вернёт «назад».
class DisclaimerRouterImpl implements DisclaimerRouter {
  const DisclaimerRouterImpl();

  @override
  void goToStart(BuildContext context) =>
      unawaited(context.router.replace(const StartRoute()));

  @override
  void goToIntake(BuildContext context) => unawaited(
    context.router.replaceAll(<PageRouteInfo>[
      const CasesRoute(),
      const IntakeFlowRoute(),
    ]),
  );

  @override
  void goToLogin(BuildContext context) => unawaited(
    context.router.replaceAll(<PageRouteInfo>[
      const CasesRoute(),
      LoginRoute(),
    ]),
  );

  @override
  void openPrivacyPolicy(BuildContext context) =>
      unawaited(context.router.push(const PrivacyPolicyRoute()));
}
