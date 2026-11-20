import 'package:auto_route/auto_route.dart';
import 'package:flutter/widgets.dart';
import 'package:intake/intake.dart';
import 'package:navigation/router_impls/intake_flow_router_impl.dart';

/// Враппер анкеты `/intake` — один роут, шаги меняются внутри экрана
/// анкеты (D55). [target] — новое дело (все входы, кроме S8) или анкета
/// готового дела со сменой статуса с S8 (D84).
@RoutePage()
class IntakeFlowScreenWrapper extends StatelessWidget {
  const IntakeFlowScreenWrapper({
    this.target = IntakeTarget.newCase,
    super.key,
  });

  final IntakeTarget target;

  @override
  Widget build(BuildContext context) => IntakeFlowScreen(
    router: IntakeFlowRouterImpl(target: target),
    target: target,
  );
}
