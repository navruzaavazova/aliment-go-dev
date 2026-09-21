part of 'intake_flow_bloc.dart';

sealed class IntakeFlowCommand extends UiCommand {
  const IntakeFlowCommand();
}

/// Открыть шаги с S4.1 до [upTo] — туда, где человек остановился; «назад»
/// с него ведёт на предыдущий.
final class IntakeOpenStepsCommand extends IntakeFlowCommand {
  const IntakeOpenStepsCommand(this.upTo);

  final IntakeStep upTo;
}

/// Дело удалено с другого устройства: диалог и выход из анкеты.
final class IntakeCaseGoneCommand extends IntakeFlowCommand {
  const IntakeCaseGoneCommand();
}
