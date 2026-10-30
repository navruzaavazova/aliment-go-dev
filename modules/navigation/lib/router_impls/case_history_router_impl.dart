import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter/widgets.dart';
import 'package:history/history.dart';
import 'package:navigation/routes/app_router.dart';

/// Выходы с S10 (AG-0033). S8, S8 в архиве и «Мои подачи» — поверх S10:
/// «назад» возвращает в журнал.
class CaseHistoryRouterImpl implements CaseHistoryRouter {
  const CaseHistoryRouterImpl({required this.caseId});

  final String caseId;

  @override
  void openPlanVersion(
    BuildContext context, {
    required int version,
    int? currentVersion,
    String? currentTurnId,
  }) => unawaited(
    context.router.push(
      PlanArchiveRoute(
        caseId: caseId,
        version: version,
        currentVersion: currentVersion,
        currentTurnId: currentTurnId,
      ),
    ),
  );

  @override
  void openCurrentPlan(BuildContext context, {required String turnId}) =>
      unawaited(
        context.router.push(
          PlanRoute(caseId: caseId, turnId: turnId, overHistory: true),
        ),
      );

  @override
  void openSubmissions(
    BuildContext context, {
    required String caseTitle,
    String? turnId,
  }) => unawaited(
    context.router.push(
      MySubmissionsRoute(caseId: caseId, caseTitle: caseTitle, turnId: turnId),
    ),
  );

  @override
  void back(BuildContext context) => unawaited(context.router.maybePop());

  @override
  void toCases(BuildContext context) => unawaited(
    context.router.root.replaceAll(<PageRouteInfo>[const CasesRoute()]),
  );
}
