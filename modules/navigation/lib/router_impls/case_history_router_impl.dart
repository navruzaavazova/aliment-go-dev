import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:documents/documents.dart';
import 'package:flutter/widgets.dart';
import 'package:history/history.dart';
import 'package:navigation/routes/app_router.dart';

/// Выходы с S10 (AG-0033). S8, S8 в архиве, «Мои подачи» и S9 (AG-0046) —
/// поверх S10: «назад» возвращает в журнал.
class CaseHistoryRouterImpl implements CaseHistoryRouter {
  const CaseHistoryRouterImpl({required this.caseId});

  final String caseId;

  @override
  void openPlanVersion(
    BuildContext context, {
    required int version,
    String? currentTurnId,
  }) => unawaited(
    context.router.push(
      PlanArchiveRoute(
        caseId: caseId,
        version: version,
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

  /// S9 «в плане» — вход как со строки S8 (шаг, срок, день плана);
  /// иначе «из каталога» (D63). Итог S9 журналу не нужен.
  @override
  void openDocument(
    BuildContext context, {
    required String templateId,
    required HistoryDocumentPlace place,
  }) => unawaited(
    context.router.push(switch (place) {
      HistoryDocumentInStep(
        :final number,
        :final title,
        :final deadline,
        :final planCreatedAt,
        :final turnId,
      ) =>
        DocumentRoute(
          caseId: caseId,
          templateId: templateId,
          stepNumber: number,
          stepTitle: title,
          deadline: deadline,
          planCreatedAt: planCreatedAt,
          turnId: turnId,
        ),
      HistoryDocumentInPlan(:final planCreatedAt, :final turnId) =>
        DocumentRoute(
          caseId: caseId,
          templateId: templateId,
          planCreatedAt: planCreatedAt,
          turnId: turnId,
        ),
      HistoryDocumentFromCatalog(:final turnId) => DocumentRoute(
        caseId: caseId,
        templateId: templateId,
        turnId: turnId,
        entry: DocumentEntry.catalog,
      ),
    }),
  );

  @override
  void back(BuildContext context) => unawaited(context.router.maybePop());

  @override
  void toCases(BuildContext context) => unawaited(
    context.router.root.replaceAll(<PageRouteInfo>[const CasesRoute()]),
  );
}
