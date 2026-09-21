import 'package:auto_route/auto_route.dart';
import 'package:flutter/widgets.dart';
import 'package:intake/intake.dart';
import 'package:navigation/router_impls/intake_step_router_impl.dart';

/// Враппер S4.4 «Производство и долг».
@RoutePage()
class IntakeEnforcementScreenWrapper extends StatelessWidget {
  const IntakeEnforcementScreenWrapper({super.key});

  @override
  Widget build(BuildContext context) => const EnforcementScreen(
    router: IntakeStepRouterImpl(IntakeStep.enforcement),
  );
}
