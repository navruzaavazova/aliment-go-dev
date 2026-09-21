import 'package:auto_route/auto_route.dart';
import 'package:flutter/widgets.dart';
import 'package:intake/intake.dart';
import 'package:navigation/router_impls/intake_step_router_impl.dart';

/// Враппер S4.2 «Дети».
@RoutePage()
class IntakeChildrenScreenWrapper extends StatelessWidget {
  const IntakeChildrenScreenWrapper({super.key});

  @override
  Widget build(BuildContext context) => const ChildrenScreen(
    router: IntakeStepRouterImpl(IntakeStep.children),
  );
}
