import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter/widgets.dart';
import 'package:navigation/routes/app_router.dart';
import 'package:turn/turn.dart';

/// Выходы с S7. Как и с S6, стек заменяется на `[список дел, экран]`:
/// к вопросам раунда, ответы на который ушли, не возвращаются. Вопросы
/// блока лежат поверх S8 (D74): «Назад» снимает их.
class QuestionsRouterImpl implements QuestionsRouter {
  const QuestionsRouterImpl({required this.caseId});

  final String caseId;

  @override
  void openTurn(BuildContext context, {required String turnId}) =>
      _replaceWith(context, TurnRoute(caseId: caseId, turnId: turnId));

  @override
  void openCase(BuildContext context) =>
      _replaceWith(context, CaseHubRoute(caseId: caseId));

  /// `pop`, а не `maybePop`: у S7 `PopScope(canPop: false)`, и `maybePop`
  /// снова отдал бы «назад» экрану — петля.
  @override
  void back(BuildContext context) => context.router.pop();

  void _replaceWith(BuildContext context, PageRouteInfo route) => unawaited(
    context.router.root.replaceAll(<PageRouteInfo>[const CasesRoute(), route]),
  );
}
