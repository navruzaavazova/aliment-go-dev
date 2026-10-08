import 'package:auto_route/auto_route.dart';
import 'package:flutter/widgets.dart';
import 'package:intake/intake.dart';
import 'package:navigation/router_impls/submission_form_router_impl.dart';

/// Враппер формы подачи S4.5b — роут поверх анкеты или S9 (AG-0022), без
/// гарда: гость проходит анкету (D51), а S9 гостю недоступна. Закрывается
/// с `SubmissionFormResult` или без него («назад»).
@RoutePage()
class SubmissionFormScreenWrapper extends StatelessWidget {
  const SubmissionFormScreenWrapper({required this.args, super.key});

  final SubmissionFormArgs args;

  @override
  Widget build(BuildContext context) => SubmissionFormScreen(
    args: args,
    router: const SubmissionFormRouterImpl(),
  );
}
