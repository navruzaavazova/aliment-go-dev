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

/// Чип ответа «Вы уже направляли исполнительный лист в ОСП?» (D84).
final class StatusWritSentSelectedEvent extends StatusEvent {
  const StatusWritSentSelectedEvent({required this.isSent});

  final bool isSent;

  @override
  List<Object?> get props => <Object?>[isSent];
}

/// «Дальше».
final class StatusSubmittedEvent extends StatusEvent {
  const StatusSubmittedEvent();
}

/// Ответ на диалог смены статуса или ответа о листе: [isConfirmed] —
/// «Сменить».
final class StatusChangeAnsweredEvent extends StatusEvent {
  const StatusChangeAnsweredEvent({required this.isConfirmed});

  final bool isConfirmed;

  @override
  List<Object?> get props => <Object?>[isConfirmed];
}
