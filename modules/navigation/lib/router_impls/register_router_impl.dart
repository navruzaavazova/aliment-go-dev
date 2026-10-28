import 'dart:async';

import 'package:auth/auth.dart';
import 'package:auto_route/auto_route.dart';
import 'package:flutter/widgets.dart';
import 'package:navigation/router_impls/auth_exits.dart';
import 'package:navigation/routes/app_router.dart';

/// Переходы с S1.2. Регистрация открыта поверх входа или поверх S5
/// со стены аккаунта (D51): «назад» снимает её, «ко входу» — на вход
/// с той же целью [exit].
class RegisterRouterImpl implements RegisterRouter {
  const RegisterRouterImpl({this.exit = AuthExit.home});

  final AuthExit exit;

  @override
  void close(BuildContext context) => unawaited(context.router.maybePop());

  @override
  void goToLogin(BuildContext context) => context.router.backToLogin(exit);

  @override
  void goToVerifyEmail(BuildContext context, VerifyEmailArgs args) =>
      unawaited(context.router.push(VerifyEmailRoute(args: args, exit: exit)));

  /// «Вернуться ко входу» — это решает роутер, экран только показывает
  /// диалог и отдаёт выбор дальше.
  @override
  Future<MailFailedChoice> showMailFailed(BuildContext context) async {
    final choice = await AuthDialogs.showMailFailed(context);

    if (choice == MailFailedChoice.backToLogin && context.mounted) {
      goToLogin(context);
    }

    return choice;
  }

  @override
  void openPrivacyPolicy(BuildContext context) =>
      unawaited(context.router.push(const PrivacyPolicyRoute()));
}
