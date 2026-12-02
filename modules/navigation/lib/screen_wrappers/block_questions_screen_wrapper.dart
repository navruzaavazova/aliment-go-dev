import 'package:auto_route/auto_route.dart';
import 'package:flutter/widgets.dart';
import 'package:navigation/router_impls/questions_router_impl.dart';
import 'package:turn/turn.dart';

/// Враппер S7 с вопросами спецблока [blockId] (AG-0037, D74) — поверх S8:
/// строка «Что ещё можно сделать», «Пройти заново» ([isRestart]) или
/// «Перейти к блоку». Хода ещё нет — вопросы экран собирает из банка
/// и фактов дела. [replyKey] — ход после ответа пристава по шагу блока
/// (AG-0039): сразу ход блока без ответов, ключ — отпечаток ответа.
/// [ask] — кнопка шага-отметки (D89): вопросы `on_demand` с зависимыми.
@RoutePage()
class BlockQuestionsScreenWrapper extends StatelessWidget {
  const BlockQuestionsScreenWrapper({
    required this.caseId,
    required this.blockId,
    this.isRestart = false,
    this.replyKey,
    this.ask = const [],
    super.key,
  });

  final String caseId;
  final String blockId;
  final bool isRestart;
  final String? replyKey;
  final List<String> ask;

  @override
  Widget build(BuildContext context) => QuestionsScreen(
    target: ask.isEmpty
        ? BlockQuestionsTarget(
            caseId: caseId,
            blockId: blockId,
            isRestart: isRestart,
            replyKey: replyKey,
          )
        : BlockQuestionsTarget.ask(caseId: caseId, blockId: blockId, ask: ask),
    router: QuestionsRouterImpl(caseId: caseId),
  );
}
