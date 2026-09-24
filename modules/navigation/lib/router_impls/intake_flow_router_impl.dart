import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter/widgets.dart';
import 'package:intake/intake.dart';
import 'package:navigation/router_impls/intake_step_routes.dart';
import 'package:navigation/routes/app_router.dart';

/// Переходы анкеты целиком.
///
/// Шаги живут во вложенном стеке `/intake`: вход собирает его одним
/// `replaceAll` — навигатор создаётся сразу со всеми страницами, без
/// анимации, и «назад» с шага N ведёт на N−1.
class IntakeFlowRouterImpl implements IntakeFlowRouter {
  const IntakeFlowRouterImpl();

  @override
  void openSteps(BuildContext context, IntakeStep upTo) {
    final steps = context.innerRouterOf<StackRouter>(IntakeFlowRoute.name);

    // Вложенный `AutoRouter` ещё не смонтирован — черновик прочитался
    // быстрее первого кадра. Повторяем после кадра: к нему стек уже есть.
    if (steps == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final later = context.mounted
            ? context.innerRouterOf<StackRouter>(IntakeFlowRoute.name)
            : null;
        if (later != null) unawaited(_open(later, upTo));
      });

      return;
    }

    unawaited(_open(steps, upTo));
  }

  Future<void> _open(StackRouter steps, IntakeStep upTo) =>
      steps.replaceAll(<PageRouteInfo>[
        for (final step in IntakeStep.values.take(upTo.index + 1))
          intakeStepRoute(step),
      ]);

  @override
  Future<void> showCaseGone(BuildContext context) =>
      IntakeDialogs.showCaseGone(context);

  /// Список дел лежит под анкетой всегда (S1.4, S2): `navigate` снимает
  /// анкету и всё, что над ней, включая заглушку ситуации.
  @override
  void leaveIntake(BuildContext context) =>
      unawaited(context.router.root.navigate(const CasesStubRoute()));
}
