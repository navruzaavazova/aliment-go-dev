import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:cases/cases.dart';
import 'package:documents/documents.dart';
import 'package:flutter/widgets.dart';
import 'package:navigation/routes/app_router.dart';
import 'package:situation/situation.dart';

/// Выходы с S2 (D68). Всё — поверх S2: «назад» возвращает на список, а он
/// сам перечитывает дела, когда снова наверху.
class CasesRouterImpl implements CasesRouter {
  const CasesRouterImpl();

  @override
  void openCase(BuildContext context, {required String caseId}) =>
      unawaited(context.router.push(CaseHubRoute(caseId: caseId)));

  @override
  void openTurn(
    BuildContext context, {
    required String caseId,
    required String turnId,
  }) =>
      unawaited(context.router.push(TurnRoute(caseId: caseId, turnId: turnId)));

  @override
  void openPlan(
    BuildContext context, {
    required String caseId,
    required String turnId,
  }) =>
      unawaited(context.router.push(PlanRoute(caseId: caseId, turnId: turnId)));

  /// Жалоба со шагом плана — S9 «в плане», иначе — шаблон каталога.
  @override
  void openComplaint(BuildContext context, ComplaintTarget target) {
    final step = target.step;

    unawaited(
      context.router.push(
        step == null
            ? DocumentRoute(
                caseId: target.caseId,
                templateId: target.templateId,
                turnId: target.turnId,
                entry: DocumentEntry.catalog,
              )
            : DocumentRoute(
                caseId: target.caseId,
                templateId: target.templateId,
                stepNumber: step.number,
                stepTitle: step.title,
                deadline: step.deadline,
                planCreatedAt: step.planCreatedAt,
                turnId: target.turnId,
              ),
      ),
    );
  }

  @override
  void openSituation(
    BuildContext context, {
    required String caseId,
    required String caseTitle,
  }) => unawaited(
    context.router.push(
      SituationRoute(
        args: SituationArgs.existing(caseId: caseId, caseTitle: caseTitle),
      ),
    ),
  );

  /// Профиль — и гостю, и вошедшему (D71).
  @override
  void openProfile(BuildContext context) =>
      unawaited(context.router.push(const ProfileRoute()));

  /// Анкета сама решает, с какого шага открыться (D55).
  @override
  void openIntake(BuildContext context) =>
      unawaited(context.router.push(const IntakeFlowRoute()));

  @override
  void openLogin(BuildContext context) =>
      unawaited(context.router.push(LoginRoute()));
}
