import 'dart:async';

import 'package:auth/auth.dart';
import 'package:auto_route/auto_route.dart';
import 'package:flutter/widgets.dart';
import 'package:navigation/routes/app_router.dart';
import 'package:profile/profile.dart';

/// Переходы с профиля S11 (D71). Вход и регистрация гостя — с целью
/// [AuthExit.profile]: после них человек снова на S11, уже вошедшим.
class ProfileRouterImpl implements ProfileRouter {
  const ProfileRouterImpl();

  @override
  void back(BuildContext context) => unawaited(context.router.maybePop());

  @override
  void openPolicy(BuildContext context) =>
      unawaited(context.router.push(const PrivacyPolicyRoute()));

  @override
  void openLogin(BuildContext context) =>
      unawaited(context.router.push(LoginRoute(exit: AuthExit.profile)));

  @override
  void openRegister(BuildContext context) =>
      unawaited(context.router.push(RegisterRoute(exit: AuthExit.profile)));

  /// Сессии больше нет: стек — гостевой S2 и вход над ним с почтой;
  /// крестик входа возвращает на S2.
  @override
  void toLoginAfterLogout(BuildContext context, {String? email}) => unawaited(
    context.router.replaceAll(<PageRouteInfo>[
      const CasesRoute(),
      LoginRoute(email: email),
    ]),
  );

  @override
  void openDeleteConfirm(BuildContext context, {required String email}) =>
      unawaited(context.router.push(DeleteAccountRoute(email: email)));
}
