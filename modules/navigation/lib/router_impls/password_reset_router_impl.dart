import 'dart:async';

import 'package:auth/auth.dart';
import 'package:auto_route/auto_route.dart';
import 'package:flutter/widgets.dart';
import 'package:navigation/routes/app_router.dart';

/// Переходы с S1.5. Экран открыт поверх входа: и «назад», и оба диалога
/// возвращают туда же.
class PasswordResetRouterImpl implements PasswordResetRouter {
  const PasswordResetRouterImpl();

  @override
  void close(BuildContext context) => unawaited(context.router.maybePop());

  /// Ссылка ушла — выход один: закрыли диалог, вернулись на вход.
  @override
  Future<void> showLinkSent(
    BuildContext context, {
    required String email,
  }) async {
    await AuthDialogs.showLinkSent(context, email: email);

    if (context.mounted) context.router.popUntilRouteWithName(LoginRoute.name);
  }

  @override
  Future<MailFailedChoice> showMailFailed(BuildContext context) async {
    final choice = await AuthDialogs.showMailFailed(context);

    if (choice == MailFailedChoice.backToLogin && context.mounted) {
      context.router.popUntilRouteWithName(LoginRoute.name);
    }

    return choice;
  }
}
