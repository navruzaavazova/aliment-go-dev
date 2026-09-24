import 'package:auth/auth.dart';
import 'package:auto_route/auto_route.dart';
import 'package:flutter/widgets.dart';
import 'package:navigation/router_impls/login_router_impl.dart';

/// Враппер S1.1 — входа по e-mail и паролю. [exit] — куда после входа
/// (D51): аргумент роутера, экран его не видит.
@RoutePage()
class LoginScreenWrapper extends StatelessWidget {
  const LoginScreenWrapper({this.exit = AuthExit.home, super.key});

  final AuthExit exit;

  @override
  Widget build(BuildContext context) =>
      LoginScreen(router: LoginRouterImpl(exit: exit));
}
