import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter/widgets.dart';
import 'package:navigation/routes/app_router.dart';
import 'package:plan/plan.dart';
import 'package:situation/situation.dart';

/// Выходы с S8. Стек заменяется на `[список дел, дело, …]`: на S6 и S7
/// закончившегося хода не возвращаются (AG-0015).
///
/// S9 и «Как найти юриста» пока заглушки: экрана документа ещё нет
/// (AG-0016), куда вести к юристу — ⏳ Q40.
class PlanRouterImpl implements PlanRouter {
  const PlanRouterImpl({required this.caseId});

  final String caseId;

  @override
  void openCase(BuildContext context) => unawaited(
    context.router.root.replaceAll(<PageRouteInfo>[
      const CasesStubRoute(),
      CaseHubStubRoute(caseId: caseId),
    ]),
  );

  /// S5 поверх дела: «назад» с S5 — к делу, а не на стоп.
  @override
  void editSituation(
    BuildContext context, {
    required String caseTitle,
    String? previousText,
  }) => unawaited(
    context.router.root.replaceAll(<PageRouteInfo>[
      const CasesStubRoute(),
      CaseHubStubRoute(caseId: caseId),
      SituationRoute(
        args: SituationArgs.existing(
          caseId: caseId,
          caseTitle: caseTitle,
          previousText: previousText,
        ),
      ),
    ]),
  );

  @override
  void openDocument(BuildContext context, {required String templateId}) {
    // TODO(Javoh): S9 — вместе с экраном документа (AG-0016).
  }

  @override
  void findLawyer(BuildContext context) {
    // TODO(Javoh): «Как найти юриста» — по ответу на Q40.
  }
}
