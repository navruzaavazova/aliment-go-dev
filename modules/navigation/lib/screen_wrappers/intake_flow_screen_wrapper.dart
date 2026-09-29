import 'package:auto_route/auto_route.dart';
import 'package:flutter/widgets.dart';
import 'package:intake/intake.dart';
import 'package:navigation/router_impls/intake_flow_router_impl.dart';

/// Враппер анкеты `/intake` — один роут, шаги меняются внутри экрана
/// анкеты (D55).
@RoutePage()
class IntakeFlowScreenWrapper extends StatelessWidget {
  const IntakeFlowScreenWrapper({super.key});

  @override
  Widget build(BuildContext context) =>
      const IntakeFlowScreen(router: IntakeFlowRouterImpl());
}
