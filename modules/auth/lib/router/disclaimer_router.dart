import 'package:flutter/widgets.dart';

/// Переходы с S0.
abstract interface class DisclaimerRouter {
  /// Согласие принято — старт решается заново: сессии нет — вход,
  /// жива (новая версия текста при живой сессии, ⏳ дизайнер №9) — список дел.
  void goToStart(BuildContext context);
}
