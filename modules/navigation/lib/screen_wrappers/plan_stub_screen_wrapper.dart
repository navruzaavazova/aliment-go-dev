import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:common_base/localization.dart';
import 'package:flutter/widgets.dart';
import 'package:navigation/routes/app_router.dart';
import 'package:navigation/stubs/result_stub_screen.dart';

/// Враппер заглушки плана S8 — куда ведут итоги `ready` и `stop`. Экран
/// «к юристу» для `stop` тоже живёт на S8, поэтому заглушка одна.
// TODO(Javoh): заменить на враппер S8 вместе с экраном плана.
@RoutePage()
class PlanStubScreenWrapper extends StatelessWidget {
  const PlanStubScreenWrapper({required this.caseId, super.key});

  final String caseId;

  @override
  Widget build(BuildContext context) {
    final locale = context.locale;

    return ResultStubScreen(
      title: locale.stubPlanTitle,
      text: locale.stubPlanText,
      onBackToCases: () => unawaited(
        context.router.root.replaceAll(<PageRouteInfo>[const CasesStubRoute()]),
      ),
    );
  }
}
