import 'dart:async';

import 'package:auth/auth.dart';
import 'package:auto_route/auto_route.dart';
import 'package:flutter/widgets.dart';

/// Переходы с S1.5. Экран открыт поверх входа или поверх шага 2 удаления
/// аккаунта (D71): и «назад», и оба диалога снимают S1.5 и возвращают туда,
/// откуда пришли. Появится вход на S1.5 не поверх них — пересмотреть.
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

    if (context.mounted) unawaited(context.router.maybePop());
  }

  @override
  Future<MailFailedChoice> showMailFailed(BuildContext context) async {
    final choice = await AuthDialogs.showMailFailed(context);

    if (choice == MailFailedChoice.backToLogin && context.mounted) {
      unawaited(context.router.maybePop());
    }

    return choice;
  }
}
