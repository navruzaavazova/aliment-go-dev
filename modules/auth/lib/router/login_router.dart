import 'package:auth/presentation/shared/auth_dialogs.dart';
import 'package:auth/presentation/verify_email/verify_email_args.dart';
import 'package:flutter/widgets.dart';

/// Переходы с S1.1.
abstract interface class LoginRouter {
  /// Есть ли куда вернуться: на вход приходят и как на корень стека,
  /// и по редиректу гварда с защищённого экрана (D43). Кнопка «назад» —
  /// только когда путь назад есть (⏳ дизайнер №5).
  bool canGoBack(BuildContext context);

  void goBack(BuildContext context);

  /// Вход удался — список дел; назад на вход не возвращаются.
  /// [resumesSession] — тот же человек после 401 в течение суток: туда,
  /// где кончилась сессия, если роутер это место помнит (D70).
  void goToHome(BuildContext context, {required bool resumesSession});

  /// «Создать аккаунт» — S1.2 поверх входа.
  void goToRegister(BuildContext context);

  /// «Забыли пароль?» — S1.5 с почтой, введённой на входе.
  void goToPasswordReset(BuildContext context, {required String email});

  /// Почта не подтверждена, код уже ушёл — S1.3 поверх входа.
  void goToVerifyEmail(BuildContext context, VerifyEmailArgs args);

  /// «Письмо не отправилось» (⏳ дизайнер №38). На входе оба выхода
  /// оставляют на экране: «ко входу» — это он и есть.
  Future<MailFailedChoice> showMailFailed(BuildContext context);
}
