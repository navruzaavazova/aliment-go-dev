import 'package:auth/auth.dart';
import 'package:auto_route/auto_route.dart';
import 'package:flutter/widgets.dart';
import 'package:navigation/router_impls/disclaimer_router_impl.dart';

/// Враппер S0 — дисклеймера первого входа.
@RoutePage()
class DisclaimerScreenWrapper extends StatelessWidget {
  const DisclaimerScreenWrapper({super.key});

  @override
  Widget build(BuildContext context) =>
      const DisclaimerScreen(router: DisclaimerRouterImpl());
}
