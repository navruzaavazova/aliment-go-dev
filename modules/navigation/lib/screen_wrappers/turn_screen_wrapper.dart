import 'package:auto_route/auto_route.dart';
import 'package:flutter/widgets.dart';
import 'package:navigation/router_impls/turn_router_impl.dart';
import 'package:turn/turn.dart';

/// Враппер S6 «Ожидание разбора». [caseId] и [turnId] — ход, который экран
/// поллит: после `202` с S5, после `409 turn_in_progress` и, когда придёт
/// фича дел, по `CaseSummary.active_turn_id`.
@RoutePage()
class TurnScreenWrapper extends StatelessWidget {
  const TurnScreenWrapper({
    required this.caseId,
    required this.turnId,
    super.key,
  });

  final String caseId;
  final String turnId;

  @override
  Widget build(BuildContext context) => TurnScreen(
    target: TurnTarget(caseId: caseId, turnId: turnId),
    router: TurnRouterImpl(caseId: caseId),
  );
}
