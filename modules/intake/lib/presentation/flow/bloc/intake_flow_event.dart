part of 'intake_flow_bloc.dart';

sealed class IntakeFlowEvent extends BaseEvent {
  const IntakeFlowEvent();
}

/// Вход в анкету.
final class IntakeFlowStartedEvent extends IntakeFlowEvent {
  const IntakeFlowStartedEvent();
}

/// Липкая кнопка оболочки.
final class IntakeActionTappedEvent extends IntakeFlowEvent {
  const IntakeActionTappedEvent();
}

/// «Назад» — стрелка шапки или системная.
final class IntakeBackRequestedEvent extends IntakeFlowEvent {
  const IntakeBackRequestedEvent();
}

/// Шаг [step] сохранён «Дальше» — следующий. С S4.5 не приходит: оттуда
/// [IntakeFinishedEvent].
final class IntakeStepSavedEvent extends IntakeFlowEvent {
  const IntakeStepSavedEvent(this.step);

  final IntakeStep step;

  @override
  List<Object?> get props => <Object?>[step];
}

/// Анкета пройдена — к ситуации.
final class IntakeFinishedEvent extends IntakeFlowEvent {
  const IntakeFinishedEvent();
}

/// Тело шага [step] сообщает, что с кнопкой. От ушедшего шага (его тело
/// ещё уезжает) не принимается.
final class IntakeStepChromeChangedEvent extends IntakeFlowEvent {
  const IntakeStepChromeChangedEvent(this.step, this.chrome);

  final IntakeStep step;
  final IntakeStepChrome chrome;

  @override
  List<Object?> get props => <Object?>[step, chrome];
}

/// Анкета готового дела: «Повторить» загрузку дела (D84).
final class IntakeLoadRetriedEvent extends IntakeFlowEvent {
  const IntakeLoadRetriedEvent();
}

/// Анкета готового дела: «Повторить» в тосте — патч ещё раз (D84).
final class IntakeEditRetriedEvent extends IntakeFlowEvent {
  const IntakeEditRetriedEvent();
}

/// Сервис отправки сообщил: дела больше нет.
final class _IntakeFlowCaseGoneEvent extends IntakeFlowEvent {
  const _IntakeFlowCaseGoneEvent();
}
