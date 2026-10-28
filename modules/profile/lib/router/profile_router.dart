import 'package:flutter/widgets.dart';

/// Переходы с профиля S11 и S11-guest (SPEC AG-0032 §1).
abstract interface class ProfileRouter {
  /// «Назад» — на S2.
  void back(BuildContext context);

  /// Политика поверх профиля (D71).
  void openPolicy(BuildContext context);

  /// Гость: «Войти в аккаунт» — S1.1, после входа обратно на S11.
  void openLogin(BuildContext context);

  /// Гость: «Создать аккаунт» — S1.2, после регистрации обратно на S11.
  void openRegister(BuildContext context);

  /// После выхода: вход с подставленной почтой, под ним гостевой S2.
  void toLoginAfterLogout(BuildContext context, {String? email});

  /// Удаление, шаг 2 — экран с паролем.
  void openDeleteConfirm(BuildContext context, {required String email});
}
