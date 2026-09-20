import 'package:flutter/widgets.dart';

/// Переходы с S0.
abstract interface class DisclaimerRouter {
  /// Согласие принято — старт решается заново и ведёт на список дел
  /// (D43: вход на старте не требуется).
  void goToStart(BuildContext context);
}
