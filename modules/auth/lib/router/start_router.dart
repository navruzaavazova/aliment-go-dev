import 'package:flutter/widgets.dart';

/// Переходы со старта — невидимого первого экрана (SPEC §2). Старт уходит
/// из стека: назад к нему не возвращаются.
abstract interface class StartRouter {
  /// Нет согласия с текущим текстом — S0.
  void goToDisclaimer(BuildContext context);

  /// Согласие есть, сессии нет — S1.1.
  void goToLogin(BuildContext context);

  /// Сессия жива — список дел.
  void goToHome(BuildContext context);
}
