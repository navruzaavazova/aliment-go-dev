import 'package:auto_route/auto_route.dart';
import 'package:cases/cases.dart';
import 'package:flutter/widgets.dart';
import 'package:navigation/router_impls/case_hub_router_impl.dart';

/// Враппер хаба дела S3 (D68). Дело, план и факты экран читает с сервера
/// по [caseId] — так он переживает перезапуск.
@RoutePage()
class CaseHubScreenWrapper extends StatelessWidget {
  const CaseHubScreenWrapper({required this.caseId, super.key});

  final String caseId;

  @override
  Widget build(BuildContext context) => CaseHubScreen(
    caseId: caseId,
    router: CaseHubRouterImpl(caseId: caseId),
  );
}
