part of 'status_bloc.dart';

sealed class StatusEvent extends BaseEvent {
  const StatusEvent();
}

/// Чип статуса.
final class StatusSelectedEvent extends StatusEvent {
  const StatusSelectedEvent(this.status);

  final EnforcementStatus status;

  @override
  List<Object?> get props => <Object?>[status];
}

/// «Дальше».
final class StatusSubmittedEvent extends StatusEvent {
  const StatusSubmittedEvent();
}

/// Ответ на диалог смены статуса: [isConfirmed] — «Сменить».
final class StatusChangeAnsweredEvent extends StatusEvent {
  const StatusChangeAnsweredEvent({required this.isConfirmed});

  final bool isConfirmed;

  @override
  List<Object?> get props => <Object?>[isConfirmed];
}
