import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:common_base/localization.dart';
import 'package:flutter/widgets.dart';
import 'package:navigation/routes/app_router.dart';
import 'package:navigation/stubs/result_stub_screen.dart';

/// Враппер заглушки хаба дела S3 — куда ведут отмена, «Ждать» и «Вернуться
/// к делу» с S6.
///
/// [caseId] заглушка только принимает: настоящий экран будет читать по нему
/// дело.
// TODO(Javoh): заменить на враппер S3 вместе с фичей `cases`.
@RoutePage()
class CaseHubStubScreenWrapper extends StatelessWidget {
  const CaseHubStubScreenWrapper({required this.caseId, super.key});

  final String caseId;

  @override
  Widget build(BuildContext context) {
    final locale = context.locale;

    return ResultStubScreen(
      title: locale.stubCaseHubTitle,
      text: locale.stubCaseHubText,
      onBackToCases: () => unawaited(
        context.router.root.replaceAll(<PageRouteInfo>[const CasesStubRoute()]),
      ),
    );
  }
}
