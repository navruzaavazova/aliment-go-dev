import 'dart:async';

import 'package:alimony_core/alimony_core.dart';
import 'package:auto_route/auto_route.dart';
import 'package:flutter/widgets.dart';
import 'package:navigation/routes/app_router.dart';
import 'package:plan/plan.dart';
import 'package:situation/situation.dart';

/// Выходы с S8. К делу — со сменой стека на `[список дел, дело]`: на S6
/// и S7 закончившегося хода не возвращаются (AG-0015). S5 — поверх S8:
/// «назад» с S5 возвращает на план, а ход с S5 сам схлопывает стек (D58).
///
/// S9 — поверх S8, назад с флагом изменений (D61). «Как найти юриста» —
/// заглушка: куда вести — ⏳ Q40.
class PlanRouterImpl implements PlanRouter {
  const PlanRouterImpl({required this.caseId, required this.turnId});

  final String caseId;

  /// Ход плана — S9 и «Мои подачи» открывают с ним выходы «в плане».
  final String turnId;

  @override
  void openCase(BuildContext context) => unawaited(
    context.router.root.replaceAll(<PageRouteInfo>[
      const CasesStubRoute(),
      CaseHubStubRoute(caseId: caseId),
    ]),
  );

  /// S5 поверх S8 — со всех трёх входов, в том числе со стопа (D58).
  @override
  void editSituation(
    BuildContext context, {
    required String caseTitle,
    String? previousText,
    String? disputedAssumption,
  }) => unawaited(
    context.router.root.push(
      SituationRoute(
        args: SituationArgs.existing(
          caseId: caseId,
          caseTitle: caseTitle,
          previousText: previousText,
          disputedAssumption: disputedAssumption,
        ),
      ),
    ),
  );

  @override
  Future<bool> openDocument(
    BuildContext context, {
    required String templateId,
    int? stepNumber,
    String? stepTitle,
    Deadline? deadline,
    DateTime? planCreatedAt,
  }) async =>
      await context.router.push<bool>(
        DocumentRoute(
          caseId: caseId,
          templateId: templateId,
          stepNumber: stepNumber,
          stepTitle: stepTitle,
          deadline: deadline,
          planCreatedAt: planCreatedAt,
          turnId: turnId,
        ),
      ) ??
      false;

  /// «Мои подачи» поверх S8 (AG-0023); `true` — план перечитать.
  @override
  Future<bool> openSubmissions(
    BuildContext context, {
    required String caseTitle,
  }) async =>
      await context.router.push<bool>(
        MySubmissionsRoute(
          caseId: caseId,
          caseTitle: caseTitle,
          turnId: turnId,
        ),
      ) ??
      false;

  @override
  void findLawyer(BuildContext context) {
    // TODO(Javoh): «Как найти юриста» — по ответу на Q40.
  }
}
