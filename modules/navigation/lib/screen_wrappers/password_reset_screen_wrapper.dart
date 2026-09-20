import 'package:auth/auth.dart';
import 'package:auto_route/auto_route.dart';
import 'package:flutter/widgets.dart';
import 'package:navigation/router_impls/password_reset_router_impl.dart';

/// Враппер S1.5 — восстановления пароля. [email] — почта, введённая
/// на входе.
@RoutePage()
class PasswordResetScreenWrapper extends StatelessWidget {
  const PasswordResetScreenWrapper({required this.email, super.key});

  final String email;

  @override
  Widget build(BuildContext context) => PasswordResetScreen(
    email: email,
    router: const PasswordResetRouterImpl(),
  );
}
