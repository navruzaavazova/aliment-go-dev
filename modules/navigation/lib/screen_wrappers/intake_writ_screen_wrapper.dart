import 'package:auto_route/auto_route.dart';
import 'package:flutter/widgets.dart';
import 'package:intake/intake.dart';
import 'package:navigation/router_impls/intake_step_router_impl.dart';

/// Враппер S4.3 «Исполнительный документ».
@RoutePage()
class IntakeWritScreenWrapper extends StatelessWidget {
  const IntakeWritScreenWrapper({super.key});

  @override
  Widget build(BuildContext context) =>
      const WritScreen(router: IntakeStepRouterImpl(IntakeStep.writ));
}
