part of 'start_bloc.dart';

sealed class StartEvent extends BaseEvent {
  const StartEvent();
}

/// Экран старта показан — решить, куда вести.
final class StartRequestedEvent extends StartEvent {
  const StartRequestedEvent();
}
