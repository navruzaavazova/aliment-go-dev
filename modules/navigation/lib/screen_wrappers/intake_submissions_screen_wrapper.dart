import 'package:auto_route/auto_route.dart';
import 'package:flutter/widgets.dart';
import 'package:intake/intake.dart';
import 'package:navigation/router_impls/intake_step_router_impl.dart';

/// Враппер S4.5 «Что уже подавалось» — после него ситуация (S5).
@RoutePage()
class IntakeSubmissionsScreenWrapper extends StatelessWidget {
  const IntakeSubmissionsScreenWrapper({super.key});

  @override
  Widget build(BuildContext context) => const SubmissionsScreen(
    router: IntakeStepRouterImpl(IntakeStep.submissions),
  );
}
