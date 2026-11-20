import 'package:common_base/bloc.dart';
import 'package:flutter/widgets.dart';
import 'package:intake/domain/entities/intake_route.dart';
import 'package:intake/domain/entities/intake_step.dart';
import 'package:intake/presentation/flow/bloc/intake_flow_bloc.dart';
import 'package:intake/presentation/shared/intake_step_activity.dart';

/// Связь тела шага с оболочкой анкеты (D55): кнопка у оболочки, а шаг
/// отправляет свой блок.
///
/// - Кнопка оболочки нажата на [step] → [onSubmit].
/// - [isSaving] и [action] меняются → оболочке, чтобы кнопка крутилась
///   и подписывалась как надо; [route] — шаг статуса сообщает маршрут
///   по выбранному до «Дальше» (D84), шапка «из M» меняется сразу.
///
/// Уезжающее тело ([IntakeStepActivity]) не делает ни того, ни другого.
class IntakeStepChromeReporter extends StatefulWidget {
  const IntakeStepChromeReporter({
    required this.step,
    required this.isSaving,
    required this.onSubmit,
    required this.child,
    this.action = IntakeAction.next,
    this.route,
    super.key,
  });

  final IntakeStep step;
  final bool isSaving;
  final IntakeAction action;

  /// Маршрут по выбранному на экране; `null` — по сохранённому черновику.
  final IntakeRoute? route;
  final VoidCallback onSubmit;
  final Widget child;

  @override
  State<IntakeStepChromeReporter> createState() =>
      _IntakeStepChromeReporterState();
}

class _IntakeStepChromeReporterState extends State<IntakeStepChromeReporter> {
  IntakeStepChrome? _reported;

  IntakeStepChrome get _chrome => IntakeStepChrome(
    isSaving: widget.isSaving,
    action: widget.action,
    route: widget.route,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _report();
  }

  @override
  void didUpdateWidget(IntakeStepChromeReporter oldWidget) {
    super.didUpdateWidget(oldWidget);
    _report();
  }

  void _report() {
    final chrome = _chrome;
    if (!IntakeStepActivity.of(context) || chrome == _reported) return;

    _reported = chrome;
    context.read<IntakeFlowBloc>().add(
      IntakeStepChromeChangedEvent(widget.step, chrome),
    );
  }

  void _onCommand(BuildContext context, IntakeFlowCommand command) {
    if (command case IntakeSubmitStepCommand(:final step)
        when step == widget.step && IntakeStepActivity.of(context)) {
      widget.onSubmit();
    }
  }

  @override
  Widget build(BuildContext context) =>
      UiCommandsConsumer<IntakeFlowBloc, IntakeFlowCommand>(
        listener: _onCommand,
        child: widget.child,
      );
}
