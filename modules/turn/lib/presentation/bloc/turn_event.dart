part of 'turn_bloc.dart';

sealed class TurnEvent extends BaseEvent {
  const TurnEvent();
}

/// Начать или перезапустить поллинг: экран открыт, вернулись из фона,
/// «Повторить» после потери связи, новый ход после повтора.
final class TurnWatchRequested extends TurnEvent {
  const TurnWatchRequested();
}

/// Событие поллинга из [WatchTurnUseCase] — внутреннее: стрим живёт вне
/// обработчика, а `emit` разрешён только внутри него.
final class TurnPollReceived extends TurnEvent {
  const TurnPollReceived(this.event);

  final TurnPollEvent event;
}

/// Стрим поллинга упал — истёкшая сессия или баг.
final class TurnPollFailed extends TurnEvent {
  const TurnPollFailed(this.error, this.stackTrace);

  final Object error;
  final StackTrace stackTrace;
}

/// Приложение свернули — поллинг на паузу.
final class TurnPaused extends TurnEvent {
  const TurnPaused();
}

/// Вернулись к приложению — спросить состояние хода сразу.
final class TurnResumed extends TurnEvent {
  const TurnResumed();
}

/// «Отменить» внизу экрана.
final class TurnCancelTapped extends TurnEvent {
  const TurnCancelTapped();
}

/// «Повторить» на экране ошибки.
final class TurnRetryTapped extends TurnEvent {
  const TurnRetryTapped();
}

/// «Повторить сейчас» на «дольше обычного».
final class TurnRetryNowTapped extends TurnEvent {
  const TurnRetryNowTapped();
}

/// «Ждать и получить уведомление» — уходим на дело, ход продолжается.
final class TurnWaitTapped extends TurnEvent {
  const TurnWaitTapped();
}

/// «Вернуться к делу» на экране ошибки.
final class TurnBackToCaseTapped extends TurnEvent {
  const TurnBackToCaseTapped();
}
