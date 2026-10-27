import 'package:flutter/widgets.dart';

/// Переходы со старта — невидимого первого экрана (SPEC §2). Старт уходит
/// из стека: назад к нему не возвращаются.
///
/// Входа среди них нет (D43): приложение открывается гостем, на вход уводит
/// гвард с защищённого экрана.
abstract interface class StartRouter {
  /// Нет согласия с текущим текстом — S0.
  void goToDisclaimer(BuildContext context);

  /// Согласие есть — список дел: и гость, и вошедший.
  void goToHome(BuildContext context);

  /// Сессия истекла и ждёт входа (D70) — S1.1 с почтой и тостом, без
  /// гостевого режима.
  void goToSessionExpired(BuildContext context, {required String? email});
}
