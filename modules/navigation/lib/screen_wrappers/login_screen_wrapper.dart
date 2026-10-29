import 'package:auth/auth.dart';
import 'package:auto_route/auto_route.dart';
import 'package:flutter/widgets.dart';
import 'package:navigation/router_impls/login_router_impl.dart';
import 'package:navigation/routes/session_expiry.dart';

/// Враппер S1.1 — входа по e-mail и паролю. [exit] — куда после входа
/// (D51): аргумент роутера, экран его не видит. [expiry] — на вход увела
/// истёкшая сессия (D70): экрану — почта и тост, роутеру — куда вернуться.
/// [email] — подставить без тоста: вход после выхода из аккаунта (D71).
@RoutePage()
class LoginScreenWrapper extends StatelessWidget {
  const LoginScreenWrapper({
    this.exit = AuthExit.home,
    this.expiry,
    this.email,
    super.key,
  });

  final AuthExit exit;
  final SessionExpiry? expiry;
  final String? email;

  @override
  Widget build(BuildContext context) {
    final expiry = this.expiry;

    return LoginScreen(
      router: LoginRouterImpl(
        exit: exit,
        resumeTo: expiry?.stack ?? const <PageRouteInfo>[],
      ),
      initialEmail: expiry?.email ?? email,
      isSessionExpired: expiry != null,
    );
  }
}
