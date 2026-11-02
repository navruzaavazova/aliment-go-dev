import 'dart:async';

import 'package:alimony_core/alimony_core.dart';

import 'package:auto_route/auto_route.dart';
import 'package:cases/cases.dart';
import 'package:flutter/widgets.dart';
import 'package:navigation/router_impls/situation_hints_of.dart';
import 'package:navigation/routes/app_router.dart';
import 'package:situation/situation.dart';

/// Выходы с S3 (D68). S8, S5, S6 идущего хода и анкета — поверх S3: «назад» возвращает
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
    EnforcementStatus? enforcementStatus,
  }) => unawaited(
    context.router.push(
      SituationRoute(
        args: SituationArgs.existing(
          caseId: caseId,
          caseTitle: caseTitle,
          hints: situationHintsOf(enforcementStatus),
        ),
      ),
    ),
  );

  /// S6 поверх S3: ход сам решит, куда дальше, — его выходы заменяют
  /// стек на `[список дел, результат]`.
  @override
  void openTurn(
    BuildContext context, {
    required String caseId,
    required String turnId,
  }) =>
      unawaited(context.router.push(TurnRoute(caseId: caseId, turnId: turnId)));

  @override
  void openIntake(BuildContext context) =>
      unawaited(context.router.push(const IntakeFlowRoute()));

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

  /// S10 поверх S3 (AG-0033): «назад» — на хаб.
  @override
  void openHistory(BuildContext context, {required String caseTitle}) =>
      unawaited(
        context.router.push(
          CaseHistoryRoute(caseId: caseId, caseTitle: caseTitle),
        ),
      );

  @override
  void back(BuildContext context) => unawaited(context.router.maybePop());

  @override
  void toCases(BuildContext context) => unawaited(
    context.router.root.replaceAll(<PageRouteInfo>[const CasesRoute()]),
  );
}
