import 'dart:async';

import 'package:common_base/bloc.dart';
import 'package:flutter/widgets.dart';
import 'package:intake/presentation/flow/bloc/intake_flow_bloc.dart';
import 'package:intake/router/intake_flow_router.dart';

/// Вид анкеты: своего на экране нет — пока черновик читается, вложенная
/// навигация рисует фон темы, дальше — шаги. Здесь только команды блока.
class IntakeFlowView extends StatelessWidget {
  const IntakeFlowView({required this.router, required this.child, super.key});

  final IntakeFlowRouter router;
  final Widget child;

  void _onCommand(BuildContext context, IntakeFlowCommand command) {
    switch (command) {
      case IntakeOpenStepsCommand(:final upTo):
        router.openSteps(context, upTo);
      case IntakeCaseGoneCommand():
        unawaited(_leaveAsGone(context));
    }
  }

  Future<void> _leaveAsGone(BuildContext context) async {
    await router.showCaseGone(context);
    if (context.mounted) router.leaveIntake(context);
  }

  @override
  Widget build(BuildContext context) =>
      UiCommandsConsumer<IntakeFlowBloc, IntakeFlowCommand>(
        listener: _onCommand,
        child: child,
      );
}
