import 'package:auth/presentation/shared/auth_dialogs.dart';
import 'package:flutter/widgets.dart';

/// Переходы с S1.5.
abstract interface class PasswordResetRouter {
  /// «Назад» — на вход.
  void close(BuildContext context);

  /// S1.5-ok «Ссылка отправлена»; после него — на вход. Системная «назад»
  /// в диалоге значит то же (⏳ дизайнер №35).
  Future<void> showLinkSent(BuildContext context, {required String email});

  /// S1.5-err «Письмо не отправилось». «Попробовать ещё раз» — остаться
  /// на экране, «Вернуться ко входу» — на вход (это решает реализация).
  Future<MailFailedChoice> showMailFailed(BuildContext context);
}
