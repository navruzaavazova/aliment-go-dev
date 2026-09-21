part of 'intake_flow_bloc.dart';

sealed class IntakeFlowEvent extends BaseEvent {
  const IntakeFlowEvent();
}

/// Вход в анкету.
final class IntakeFlowStartedEvent extends IntakeFlowEvent {
  const IntakeFlowStartedEvent();
}

/// Сервис отправки сообщил: дела больше нет.
final class _IntakeFlowCaseGoneEvent extends IntakeFlowEvent {
  const _IntakeFlowCaseGoneEvent();
}
