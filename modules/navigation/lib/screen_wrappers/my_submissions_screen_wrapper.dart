import 'package:auto_route/auto_route.dart';
import 'package:flutter/widgets.dart';
import 'package:navigation/router_impls/my_submissions_router_impl.dart';
import 'package:submissions/submissions.dart';

/// Враппер «Мои подачи» (AG-0023) поверх S8 или S9-submitted. Дело экран
/// перечитывает с сервера; [caseTitle] — подзаголовок шапки, пока грузится;
/// [turnId] — ход плана для выходов «в плане». Закрывается с `true`, если
/// подачи меняли или на S9 что-то сохранили.
@RoutePage()
class MySubmissionsScreenWrapper extends StatelessWidget {
  const MySubmissionsScreenWrapper({
    required this.caseId,
    required this.caseTitle,
    this.turnId,
    super.key,
  });

  final String caseId;
  final String caseTitle;
  final String? turnId;

  @override
  Widget build(BuildContext context) => MySubmissionsScreen(
    target: SubmissionsTarget(
      caseId: caseId,
      caseTitle: caseTitle,
      turnId: turnId,
    ),
    router: MySubmissionsRouterImpl(caseId: caseId, turnId: turnId),
  );
}
