import 'package:auto_route/auto_route.dart';
import 'package:flutter/widgets.dart';
import 'package:navigation/router_impls/plan_router_impl.dart';
import 'package:plan/plan.dart';

/// Враппер S8 «План». [caseId] и [turnId] — ход `ready` или `stop`: план,
/// стоп и дело экран перечитывает с сервера, а не берёт из аргументов —
/// так он переживает перезапуск (AG-0015).
@RoutePage()
class PlanScreenWrapper extends StatelessWidget {
  const PlanScreenWrapper({
    required this.caseId,
    required this.turnId,
    super.key,
  });

  final String caseId;
  final String turnId;

  @override
  Widget build(BuildContext context) => PlanScreen(
    target: PlanTarget(caseId: caseId, turnId: turnId),
    router: PlanRouterImpl(caseId: caseId, turnId: turnId),
  );
}
