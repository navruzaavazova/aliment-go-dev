import 'package:auth/auth.dart';
import 'package:auto_route/auto_route.dart';
import 'package:flutter/widgets.dart';
import 'package:navigation/router_impls/verify_email_router_impl.dart';

/// Враппер S1.3 — подтверждения почты кодом. [args] — куда ушёл код
/// и когда можно просить новый: данные экрана, а не роутера.
@RoutePage()
class VerifyEmailScreenWrapper extends StatelessWidget {
  const VerifyEmailScreenWrapper({required this.args, super.key});

  final VerifyEmailArgs args;

  @override
  Widget build(BuildContext context) =>
      VerifyEmailScreen(args: args, router: const VerifyEmailRouterImpl());
}
