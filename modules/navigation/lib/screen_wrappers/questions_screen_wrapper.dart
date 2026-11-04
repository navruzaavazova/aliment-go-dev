import 'package:auto_route/auto_route.dart';
import 'package:flutter/widgets.dart';
import 'package:navigation/router_impls/questions_router_impl.dart';
import 'package:turn/turn.dart';

/// Враппер S7 «Уточняющие вопросы». [caseId] и [turnId] — ход с `need_info`:
/// вопросы экран перечитывает с сервера, а не берёт из аргументов — так он
/// переживает перезапуск и возврат из списка дел.
@RoutePage()
class QuestionsScreenWrapper extends StatelessWidget {
  const QuestionsScreenWrapper({
    required this.caseId,
    required this.turnId,
    super.key,
  });

  final String caseId;
  final String turnId;

  @override
  Widget build(BuildContext context) => QuestionsScreen(
    target: RoundQuestionsTarget(TurnTarget(caseId: caseId, turnId: turnId)),
    router: QuestionsRouterImpl(caseId: caseId),
  );
}
