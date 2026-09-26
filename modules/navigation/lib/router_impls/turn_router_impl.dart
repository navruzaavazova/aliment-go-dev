import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:case_data/case_data.dart';
import 'package:flutter/widgets.dart';
import 'package:navigation/routes/app_router.dart';
import 'package:turn/turn.dart';

/// Выходы с S6. Все они заменяют стек на `[список дел, экран результата]`:
/// назад к ожиданию закончившегося хода не возвращаются, а под результатом
/// лежит список дел — выход есть всегда.
///
/// Экран S3 пока заглушка, поэтому все выходы собраны здесь: когда он
/// появится, правится один файл.
class TurnRouterImpl implements TurnRouter {
  const TurnRouterImpl({required this.caseId});

  final String caseId;

  @override
  void openResult(
    BuildContext context, {
    required String turnId,
    required TurnStatus status,
  }) {
    final PageRouteInfo result = switch (status) {
      // Уточняющие вопросы — S7 по этому ходу.
      TurnStatus.needInfo => QuestionsRoute(caseId: caseId, turnId: turnId),
      // План и «к юристу» — S8 по этому ходу.
      TurnStatus.ready ||
      TurnStatus.stop => PlanRoute(caseId: caseId, turnId: turnId),
      // Отменённый ход и всё незнакомое — дело: там видно, что с ним стало.
      TurnStatus.cancelled ||
      TurnStatus.failed ||
      TurnStatus.processing ||
      TurnStatus.unknown => CaseHubStubRoute(caseId: caseId),
    };

    _replaceWith(context, result);
  }

  @override
  void openCase(BuildContext context) =>
      _replaceWith(context, CaseHubStubRoute(caseId: caseId));

  void _replaceWith(BuildContext context, PageRouteInfo route) => unawaited(
    context.router.root.replaceAll(<PageRouteInfo>[
      const CasesStubRoute(),
      route,
    ]),
  );
}
