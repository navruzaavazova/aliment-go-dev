import 'package:auth/auth.dart';
import 'package:auto_route/auto_route.dart';
import 'package:flutter/widgets.dart';
import 'package:navigation/router_impls/register_router_impl.dart';

/// Враппер S1.2 — регистрации.
@RoutePage()
class RegisterScreenWrapper extends StatelessWidget {
  const RegisterScreenWrapper({super.key});

  @override
  Widget build(BuildContext context) =>
      const RegisterScreen(router: RegisterRouterImpl());
}
