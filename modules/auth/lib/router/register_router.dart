import 'package:auth/presentation/shared/auth_dialogs.dart';
import 'package:auth/presentation/verify_email/verify_email_args.dart';
import 'package:flutter/widgets.dart';

/// Переходы с S1.2.
abstract interface class RegisterRouter {
  /// «Назад» — туда, откуда открыли регистрацию: вход или S5 со стены.
  void close(BuildContext context);

  /// «Уже есть аккаунт? Войти» — на вход (S1.1). Регистрацию открыли
  /// со стены, входа под ней нет — он открывается с той же целью (D51).
  void goToLogin(BuildContext context);

  /// Код ушёл — S1.3 поверх регистрации: «назад» вернёт сюда с полями
  /// (SPEC §2).
  void goToVerifyEmail(BuildContext context, VerifyEmailArgs args);

  /// «Письмо не отправилось» (⏳ дизайнер №38). «Вернуться ко входу»
  /// ведёт на вход, как [goToLogin], — это решает реализация роутера.
  Future<MailFailedChoice> showMailFailed(BuildContext context);

  /// Ссылка в отметке согласия — политика поверх S1.2: поля и отметка
  /// остаются (D71).
  void openPrivacyPolicy(BuildContext context);
}
