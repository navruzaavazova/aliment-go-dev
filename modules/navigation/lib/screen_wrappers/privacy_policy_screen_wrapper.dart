import 'package:auth/auth.dart';
import 'package:auto_route/auto_route.dart';
import 'package:flutter/widgets.dart';
import 'package:navigation/router_impls/privacy_policy_router_impl.dart';

/// Враппер политики конфиденциальности — встроенный экран (D71).
@RoutePage()
class PrivacyPolicyScreenWrapper extends StatelessWidget {
  const PrivacyPolicyScreenWrapper({super.key});

  @override
  Widget build(BuildContext context) =>
      const PrivacyPolicyScreen(router: PrivacyPolicyRouterImpl());
}
