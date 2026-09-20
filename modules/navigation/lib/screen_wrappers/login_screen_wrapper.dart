import 'package:auth/auth.dart';
import 'package:auto_route/auto_route.dart';
import 'package:flutter/widgets.dart';
import 'package:navigation/router_impls/login_router_impl.dart';

/// Враппер S1.1 — входа по e-mail и паролю.
@RoutePage()
class LoginScreenWrapper extends StatelessWidget {
  const LoginScreenWrapper({super.key});

  @override
  Widget build(BuildContext context) =>
      const LoginScreen(router: LoginRouterImpl());
}
