import 'dart:async';

import 'package:auth/auth.dart';
import 'package:auto_route/auto_route.dart';
import 'package:flutter/widgets.dart';
import 'package:navigation/router_impls/auth_exits.dart';
import 'package:navigation/routes/app_router.dart';

/// Переходы с S1.1.
///
/// Вход — не корень стека: в гостевом режиме (D43) на него уводит гвард
/// с защищённого роута, и под ним остаётся список дел. Поэтому «назад»
/// показывается по состоянию стека, а не константой.
///
/// [exit] — куда после входа: список дел или S5 со стены (D51). Регистрация
/// и подтверждение почты открываются с той же целью.
///
/// [resumeTo] — стек на момент истёкшей сессии (D70): тот же человек
/// в течение суток возвращается туда. Регистрация и подтверждение почты
/// его не наследуют: новый аккаунт в чужую сессию не возвращается.
class LoginRouterImpl implements LoginRouter {
  const LoginRouterImpl({
    this.exit = AuthExit.home,
    this.resumeTo = const <PageRouteInfo>[],
  });

  final AuthExit exit;
  final List<PageRouteInfo> resumeTo;

  @override
  bool canGoBack(BuildContext context) => context.router.canPop();

  @override
  void goBack(BuildContext context) => unawaited(context.router.maybePop());

  /// Вход удался — на список дел, стек схлопывается; со стены — на S5
  /// с текстом; после 401 тот же человек — на экран, где кончилась сессия.
  /// Экраны стека создаются заново и сами перечитывают данные. Назад
  /// на вход не возвращаются.
  @override
  void goToHome(BuildContext context, {required bool resumesSession}) {
    if (resumesSession && resumeTo.isNotEmpty) {
      unawaited(context.router.replaceAll(resumeTo));

      return;
    }

    context.router.finishAuth(exit);
  }

  @override
  void goToRegister(BuildContext context) =>
      unawaited(context.router.push(RegisterRoute(exit: exit)));

  @override
  void goToPasswordReset(BuildContext context, {required String email}) =>
      unawaited(context.router.push(PasswordResetRoute(email: email)));

  @override
  void goToVerifyEmail(BuildContext context, VerifyEmailArgs args) =>
      unawaited(context.router.push(VerifyEmailRoute(args: args, exit: exit)));

  /// Оба выхода диалога оставляют на входе: «вернуться ко входу» — это он
  /// и есть. Экран сам решает, что делать с выбором.
  @override
  Future<MailFailedChoice> showMailFailed(BuildContext context) =>
      AuthDialogs.showMailFailed(context);
}
