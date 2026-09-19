import 'package:auth/presentation/shared/auth_dialogs.dart';
import 'package:auth/presentation/verify_email/verify_email_args.dart';
import 'package:flutter/widgets.dart';

/// Переходы с S1.2.
abstract interface class RegisterRouter {
  /// «Назад» и «Уже есть аккаунт? Войти» — обратно на вход.
  void close(BuildContext context);

  /// Код ушёл — S1.3 поверх регистрации: «назад» вернёт сюда с полями
  /// (SPEC §2).
  void goToVerifyEmail(BuildContext context, VerifyEmailArgs args);

  /// «Письмо не отправилось» (⏳ дизайнер №38). «Вернуться ко входу»
  /// закрывает регистрацию — это решает реализация роутера.
  Future<MailFailedChoice> showMailFailed(BuildContext context);
}
