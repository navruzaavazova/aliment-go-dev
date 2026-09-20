import 'dart:async';

import 'package:auth/auth.dart';
import 'package:auto_route/auto_route.dart';
import 'package:flutter/widgets.dart';
import 'package:navigation/routes/app_router.dart';

/// Переходы с S1.1.
///
/// Вход — не корень стека: в гостевом режиме (D43) на него уводит гвард
/// с защищённого роута, и под ним остаётся список дел. Поэтому «назад»
/// показывается по состоянию стека, а не константой.
class LoginRouterImpl implements LoginRouter {
  const LoginRouterImpl();

  @override
  bool canGoBack(BuildContext context) => context.router.canPop();

  @override
  void goBack(BuildContext context) => unawaited(context.router.maybePop());

  /// Вход удался — стек гостя схлопывается: назад на вход не возвращаются.
  @override
  void goToHome(BuildContext context) => unawaited(
    context.router.replaceAll(<PageRouteInfo>[const CasesStubRoute()]),
  );

  @override
  void goToRegister(BuildContext context) =>
      unawaited(context.router.push(const RegisterRoute()));

  @override
  void goToPasswordReset(BuildContext context, {required String email}) =>
      unawaited(context.router.push(PasswordResetRoute(email: email)));

  @override
  void goToVerifyEmail(BuildContext context, VerifyEmailArgs args) =>
      unawaited(context.router.push(VerifyEmailRoute(args: args)));

  /// Оба выхода диалога оставляют на входе: «вернуться ко входу» — это он
  /// и есть. Экран сам решает, что делать с выбором.
  @override
  Future<MailFailedChoice> showMailFailed(BuildContext context) =>
      AuthDialogs.showMailFailed(context);
}
