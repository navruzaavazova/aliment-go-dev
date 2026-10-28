import 'package:flutter/widgets.dart';

/// Переходы с S0.
abstract interface class DisclaimerRouter {
  /// Согласие принято повторно (новая версия текста) — старт решается
  /// заново и ведёт на список дел: вход на старте не требуется.
  void goToStart(BuildContext context);

  /// Первое согласие — сразу анкета S4.1, под ней список дел (D51):
  /// пустой список дел новому человеку ни к чему.
  void goToIntake(BuildContext context);

  /// «У меня уже есть аккаунт» — вход S1.1, после него список дел (D51).
  void goToLogin(BuildContext context);

  /// «Политика конфиденциальности» — встроенный экран поверх S0: отметки
  /// остаются, «назад» возвращает к ним (D71).
  void openPrivacyPolicy(BuildContext context);
}
