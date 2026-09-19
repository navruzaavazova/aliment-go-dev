import 'package:auth/presentation/shared/auth_dialogs.dart';
import 'package:flutter/widgets.dart';

/// Переходы с S1.3.
abstract interface class VerifyEmailRouter {
  /// «Назад» — на предыдущий экран: S1.2 с полями или вход (SPEC §2,
  /// ⏳ дизайнер №7).
  void close(BuildContext context);

  /// Верный код — S1.4; назад с неё пути нет (SPEC §2).
  void goToAccountCreated(BuildContext context);

  /// «Письмо не отправилось» при повторе кода (⏳ дизайнер №38).
  /// «Вернуться ко входу» уводит на вход — это решает реализация роутера.
  Future<MailFailedChoice> showMailFailed(BuildContext context);
}
