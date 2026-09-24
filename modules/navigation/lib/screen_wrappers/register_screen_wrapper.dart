import 'package:auth/auth.dart';
import 'package:auto_route/auto_route.dart';
import 'package:flutter/widgets.dart';
import 'package:navigation/router_impls/register_router_impl.dart';

/// Враппер S1.2 — регистрации. [exit] — куда после входа (D51).
@RoutePage()
class RegisterScreenWrapper extends StatelessWidget {
  const RegisterScreenWrapper({this.exit = AuthExit.home, super.key});

  final AuthExit exit;

  @override
  Widget build(BuildContext context) =>
      RegisterScreen(router: RegisterRouterImpl(exit: exit));
}
