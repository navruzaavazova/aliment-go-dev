import 'package:auto_route/auto_route.dart';
import 'package:flutter/widgets.dart';
import 'package:navigation/router_impls/plan_router_impl.dart';
import 'package:plan/plan.dart';

/// Враппер S8 в архиве (AG-0033, D72) поверх S10: прежняя версия [version]
/// плана, только чтение. [currentTurnId] — ход текущей версии для плашки
/// с «Открыть» и «К текущему плану»; версию и дело экран читает с сервера.
@RoutePage()
class PlanArchiveScreenWrapper extends StatelessWidget {
  const PlanArchiveScreenWrapper({
    required this.caseId,
    required this.version,
    this.currentTurnId,
    super.key,
  });

  final String caseId;
  final int version;
  final String? currentTurnId;

  @override
  Widget build(BuildContext context) => PlanScreen(
    target: PlanTarget.version(
      caseId: caseId,
      version: version,
      currentTurnId: currentTurnId,
    ),
    router: PlanRouterImpl(caseId: caseId, turnId: null, overHistory: true),
  );
}
