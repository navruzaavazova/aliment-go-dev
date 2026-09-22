import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter/widgets.dart';
import 'package:intake/intake.dart';
import 'package:navigation/router_impls/intake_step_routes.dart';
import 'package:navigation/routes/app_router.dart';
import 'package:situation/situation.dart';

/// Переходы с шага анкеты [step]. `context.router` шага — вложенный стек
/// `/intake`: шаги ходят по нему, выход из анкеты и ситуация — на корне.
class IntakeStepRouterImpl implements IntakeStepRouter {
  const IntakeStepRouterImpl(this.step);

  final IntakeStep step;

  /// Следующий шаг во вложенном стеке. С S4.5 не зовётся — оттуда
  /// [openSituation].
  @override
  void goNext(BuildContext context) {
    final next = step.next;
    if (next == null) return;

    unawaited(context.router.push(intakeStepRoute(next)));
  }

  /// Ситуация поверх анкеты: анкета жива, «назад» с ситуации вернёт на S4.5.
  @override
  void openSituation(
    BuildContext context, {
    required String caseId,
    required String caseTitle,
  }) => unawaited(
    context.router.root.push(
      SituationRoute(
        args: SituationArgs(caseId: caseId, caseTitle: caseTitle),
      ),
    ),
  );

  /// С S4.1 — закрыть анкету целиком, молча (SPEC §7.5): черновик уже
  /// сохранён. С остальных — предыдущий шаг.
  @override
  void goBack(BuildContext context) => unawaited(
    step.previous == null
        ? context.router.root.maybePop()
        : context.router.maybePop(),
  );
}
