import 'package:flutter/widgets.dart';

/// Переходы с шага 2 удаления аккаунта (SPEC AG-0032 §5).
abstract interface class DeleteAccountRouter {
  /// Крестик и системная «назад» — на S11 без подтверждения.
  void close(BuildContext context);

  /// «Забыли пароль?» — S1.5 поверх шага 2; после письма — назад сюда.
  void openPasswordReset(BuildContext context, {required String email});

  /// Аккаунт удалён: гостевой пустой S2 без S0 и тост «Аккаунт и данные
  /// удалены».
  void toGuestHomeAfterDelete(BuildContext context);
}
