import 'package:auto_route/auto_route.dart';
import 'package:flutter/widgets.dart';
import 'package:history/history.dart';
import 'package:navigation/router_impls/case_history_router_impl.dart';

/// Враппер S10 «Вся история» (AG-0033) поверх S3. Журнал экран читает
/// с сервера; [caseTitle] — подзаголовок шапки.
@RoutePage()
class CaseHistoryScreenWrapper extends StatelessWidget {
  const CaseHistoryScreenWrapper({
    required this.caseId,
    required this.caseTitle,
    super.key,
  });

  final String caseId;
  final String caseTitle;

  @override
  Widget build(BuildContext context) => CaseHistoryScreen(
    target: CaseHistoryTarget(caseId: caseId, caseTitle: caseTitle),
    router: CaseHistoryRouterImpl(caseId: caseId),
  );
}
