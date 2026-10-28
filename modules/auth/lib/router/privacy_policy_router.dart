import 'package:flutter/widgets.dart';

/// Переходы с экрана политики конфиденциальности (D71).
abstract interface class PrivacyPolicyRouter {
  /// «Назад» — туда, откуда открыли: S0, S1.2 или профиль S11.
  void back(BuildContext context);
}
