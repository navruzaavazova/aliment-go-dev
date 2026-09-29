part of 'intake_flow_bloc.dart';

sealed class IntakeFlowCommand extends UiCommand {
  const IntakeFlowCommand();
}

/// Кнопка оболочки нажата на шаге [step] — его тело отправляет шаг своему
/// блоку, как раньше своя кнопка.
final class IntakeSubmitStepCommand extends IntakeFlowCommand {
  const IntakeSubmitStepCommand(this.step);

  final IntakeStep step;
}

/// Анкета пройдена — ситуация (S5) поверх анкеты.
final class IntakeOpenSituationCommand extends IntakeFlowCommand {
  const IntakeOpenSituationCommand();
}

/// «Назад» с S4.1 — закрыть анкету молча: черновик уже сохранён
/// (SPEC §7.5).
final class IntakeLeaveCommand extends IntakeFlowCommand {
  const IntakeLeaveCommand();
}

/// Дело удалено с другого устройства: диалог и выход из анкеты.
final class IntakeCaseGoneCommand extends IntakeFlowCommand {
  const IntakeCaseGoneCommand();
}
