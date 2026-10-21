import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:cases/cases.dart';
import 'package:flutter/widgets.dart';
import 'package:navigation/routes/app_router.dart';
import 'package:situation/situation.dart';

/// Выходы с S3 (D68). S8, S5 и анкета — поверх S3: «назад» возвращает
/// на хаб, а он перечитывает дело. Ход с S5 сам схлопывает стек (D58).
class CaseHubRouterImpl implements CaseHubRouter {
  const CaseHubRouterImpl({required this.caseId});

  final String caseId;

  @override
  void openPlan(
    BuildContext context, {
    required String caseId,
    required String turnId,
  }) =>
      unawaited(context.router.push(PlanRoute(caseId: caseId, turnId: turnId)));

  @override
  void openSituation(
    BuildContext context, {
    required String caseId,
    required String caseTitle,
    String? previousText,
  }) => unawaited(
    context.router.push(
      SituationRoute(
        args: SituationArgs.existing(
          caseId: caseId,
          caseTitle: caseTitle,
          previousText: previousText,
        ),
      ),
    ),
  );

  @override
  void openIntake(BuildContext context) =>
      unawaited(context.router.push(const IntakeFlowRoute()));

  @override
  void back(BuildContext context) => unawaited(context.router.maybePop());

  @override
  void toCases(BuildContext context) => unawaited(
    context.router.root.replaceAll(<PageRouteInfo>[const CasesRoute()]),
  );
}
