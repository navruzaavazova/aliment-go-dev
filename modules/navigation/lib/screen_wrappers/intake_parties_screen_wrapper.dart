import 'package:auto_route/auto_route.dart';
import 'package:flutter/widgets.dart';
import 'package:intake/intake.dart';
import 'package:navigation/router_impls/intake_step_router_impl.dart';

/// Враппер S4.1 «Стороны» — первого шага анкеты во вложенном стеке `/intake`.
@RoutePage()
class IntakePartiesScreenWrapper extends StatelessWidget {
  const IntakePartiesScreenWrapper({super.key});

  @override
  Widget build(BuildContext context) => const PartiesScreen(
    router: IntakeStepRouterImpl(IntakeStep.parties),
  );
}
