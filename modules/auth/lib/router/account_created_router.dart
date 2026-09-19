import 'package:flutter/widgets.dart';

/// Переходы с S1.4.
abstract interface class AccountCreatedRouter {
  /// «Заполнить анкету» — S4.1; назад на S1.4 не возвращаются.
  void goToIntake(BuildContext context);
}
