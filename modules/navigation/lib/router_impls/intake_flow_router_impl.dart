import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter/widgets.dart';
import 'package:intake/intake.dart';
import 'package:navigation/routes/app_router.dart';
import 'package:situation/situation.dart';

/// Переходы анкеты. Шаги анкета меняет сама (D55) — здесь только выходы.
class IntakeFlowRouterImpl implements IntakeFlowRouter {
  const IntakeFlowRouterImpl();

  /// Ситуация поверх анкеты: анкета жива, «назад» с ситуации вернёт на S4.5.
  @override
  void openSituation(BuildContext context) => unawaited(
    context.router.push(SituationRoute(args: const SituationArgs.pending())),
  );

  @override
  void close(BuildContext context) => unawaited(context.router.maybePop());

  @override
  Future<void> showCaseGone(BuildContext context) =>
      IntakeDialogs.showCaseGone(context);

  /// Список дел лежит под анкетой всегда (S1.4, S2): `navigate` снимает
  /// анкету и всё, что над ней, включая заглушку ситуации.
  @override
  void leaveToCases(BuildContext context) =>
      unawaited(context.router.root.navigate(const CasesStubRoute()));
}
