import 'package:auto_route/auto_route.dart';
import 'package:flutter/widgets.dart';
import 'package:navigation/router_impls/questions_router_impl.dart';
import 'package:turn/turn.dart';

/// Враппер S7 с вопросами спецблока [blockId] (AG-0037, D74) — поверх S8:
/// строка «Что ещё можно сделать», «Пройти заново» ([isRestart]) или
/// «Перейти к блоку». Хода ещё нет — вопросы экран собирает из банка
/// и фактов дела. [afterReply] — «Пришёл ответ» у шага блока (AG-0039):
/// сразу ход блока без ответов.
@RoutePage()
class BlockQuestionsScreenWrapper extends StatelessWidget {
  const BlockQuestionsScreenWrapper({
    required this.caseId,
    required this.blockId,
    this.isRestart = false,
    this.afterReply = false,
    super.key,
  });

  final String caseId;
  final String blockId;
  final bool isRestart;
  final bool afterReply;

  @override
  Widget build(BuildContext context) => QuestionsScreen(
    target: BlockQuestionsTarget(
      caseId: caseId,
      blockId: blockId,
      isRestart: isRestart,
      afterReply: afterReply,
    ),
    router: QuestionsRouterImpl(caseId: caseId),
  );
}
