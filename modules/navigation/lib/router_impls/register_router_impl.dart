import 'dart:async';

import 'package:auth/auth.dart';
import 'package:auto_route/auto_route.dart';
import 'package:flutter/widgets.dart';
import 'package:navigation/routes/app_router.dart';

/// Переходы с S1.2. Регистрация открыта поверх входа, поэтому «назад»
/// и «вернуться ко входу» — это снятие экрана, а не новый роут.
class RegisterRouterImpl implements RegisterRouter {
  const RegisterRouterImpl();

  @override
  void close(BuildContext context) => unawaited(context.router.maybePop());

  @override
  void goToVerifyEmail(BuildContext context, VerifyEmailArgs args) =>
      unawaited(context.router.push(VerifyEmailRoute(args: args)));

  /// «Вернуться ко входу» закрывает регистрацию — это решает роутер,
  /// экран только показывает диалог и отдаёт выбор дальше.
  @override
  Future<MailFailedChoice> showMailFailed(BuildContext context) async {
    final choice = await AuthDialogs.showMailFailed(context);

    if (choice == MailFailedChoice.backToLogin && context.mounted) {
      context.router.popUntilRouteWithName(LoginRoute.name);
    }

    return choice;
  }
}
