import 'package:auth/auth.dart';
import 'package:flutter/widgets.dart';

/// Роутеры-регистраторы: запоминают вызовы, никуда не ведут. Диалоги
/// показываются по-настоящему — как в реализации навигации: тесты проверяют
/// и содержимое, и что экран делает с выбором.
class FakeStartRouter implements StartRouter {
  final List<String> calls = <String>[];

  @override
  void goToDisclaimer(BuildContext context) => calls.add('disclaimer');

  @override
  void goToHome(BuildContext context) => calls.add('home');

  @override
  void goToSessionExpired(BuildContext context, {required String? email}) =>
      calls.add('expired:$email');
}

class FakeDisclaimerRouter implements DisclaimerRouter {
  final List<String> calls = <String>[];

  @override
  void goToStart(BuildContext context) => calls.add('start');

  @override
  void goToIntake(BuildContext context) => calls.add('intake');

  @override
  void goToLogin(BuildContext context) => calls.add('login');

  @override
  void openPrivacyPolicy(BuildContext context) => calls.add('policy');
}

class FakeLoginRouter implements LoginRouter {
  /// Есть ли куда вернуться. По умолчанию нет — вход как корень стека;
  /// в гостевом режиме (D43) под ним лежит список дел, и тест включает
  /// это сам.
  bool isBackAvailable = false;

  final List<String> calls = <String>[];
  final List<String> resetEmails = <String>[];
  final List<VerifyEmailArgs> verifyArgs = <VerifyEmailArgs>[];
  final List<MailFailedChoice> mailChoices = <MailFailedChoice>[];

  @override
  bool canGoBack(BuildContext context) => isBackAvailable;

  @override
  void goBack(BuildContext context) => calls.add('back');

  /// Вход удался: `home` или `resume` — вернуться, где кончилась сессия.
  @override
  void goToHome(BuildContext context, {required bool resumesSession}) =>
      calls.add(resumesSession ? 'resume' : 'home');

  @override
  void goToRegister(BuildContext context) => calls.add('register');

  @override
  void goToPasswordReset(BuildContext context, {required String email}) =>
      resetEmails.add(email);

  @override
  void goToVerifyEmail(BuildContext context, VerifyEmailArgs args) =>
      verifyArgs.add(args);

  @override
  Future<MailFailedChoice> showMailFailed(BuildContext context) async {
    final choice = await AuthDialogs.showMailFailed(context);
    mailChoices.add(choice);

    return choice;
  }
}

class FakeRegisterRouter implements RegisterRouter {
  int closeCalls = 0;
  int loginCalls = 0;
  int policyCalls = 0;
  final List<VerifyEmailArgs> verifyArgs = <VerifyEmailArgs>[];
  final List<MailFailedChoice> mailChoices = <MailFailedChoice>[];

  @override
  void close(BuildContext context) => closeCalls++;

  @override
  void goToLogin(BuildContext context) => loginCalls++;

  @override
  void goToVerifyEmail(BuildContext context, VerifyEmailArgs args) =>
      verifyArgs.add(args);

  @override
  Future<MailFailedChoice> showMailFailed(BuildContext context) async {
    final choice = await AuthDialogs.showMailFailed(context);
    mailChoices.add(choice);

    return choice;
  }

  @override
  void openPrivacyPolicy(BuildContext context) => policyCalls++;
}

class FakeVerifyEmailRouter implements VerifyEmailRouter {
  int closeCalls = 0;
  int createdCalls = 0;
  final List<MailFailedChoice> mailChoices = <MailFailedChoice>[];

  @override
  void close(BuildContext context) => closeCalls++;

  @override
  void goToAccountCreated(BuildContext context) => createdCalls++;

  @override
  Future<MailFailedChoice> showMailFailed(BuildContext context) async {
    final choice = await AuthDialogs.showMailFailed(context);
    mailChoices.add(choice);

    return choice;
  }
}

class FakeAccountCreatedRouter implements AccountCreatedRouter {
  int intakeCalls = 0;

  @override
  void goToIntake(BuildContext context) => intakeCalls++;
}

class FakePasswordResetRouter implements PasswordResetRouter {
  int closeCalls = 0;
  final List<String> sentEmails = <String>[];
  final List<MailFailedChoice> mailChoices = <MailFailedChoice>[];

  @override
  void close(BuildContext context) => closeCalls++;

  @override
  Future<void> showLinkSent(
    BuildContext context, {
    required String email,
  }) async {
    sentEmails.add(email);
    await AuthDialogs.showLinkSent(context, email: email);
  }

  @override
  Future<MailFailedChoice> showMailFailed(BuildContext context) async {
    final choice = await AuthDialogs.showMailFailed(context);
    mailChoices.add(choice);

    return choice;
  }
}
