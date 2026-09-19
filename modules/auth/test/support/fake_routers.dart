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
  void goToLogin(BuildContext context) => calls.add('login');

  @override
  void goToHome(BuildContext context) => calls.add('home');
}

class FakeDisclaimerRouter implements DisclaimerRouter {
  int startCalls = 0;

  @override
  void goToStart(BuildContext context) => startCalls++;
}
