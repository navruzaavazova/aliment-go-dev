import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:common_base/localization.dart';
import 'package:flutter/widgets.dart';
import 'package:navigation/routes/app_router.dart';
import 'package:navigation/stubs/result_stub_screen.dart';

/// Враппер заглушки уточняющих вопросов S7 — куда ведёт итог `need_info`.
// TODO(AG-0014): заменить на враппер S7.
@RoutePage()
class QuestionsStubScreenWrapper extends StatelessWidget {
  const QuestionsStubScreenWrapper({required this.caseId, super.key});

  final String caseId;

  @override
  Widget build(BuildContext context) {
    final locale = context.locale;

    return ResultStubScreen(
      title: locale.stubQuestionsTitle,
      text: locale.stubQuestionsText,
      onBackToCases: () => unawaited(
        context.router.root.replaceAll(<PageRouteInfo>[const CasesStubRoute()]),
      ),
    );
  }
}
