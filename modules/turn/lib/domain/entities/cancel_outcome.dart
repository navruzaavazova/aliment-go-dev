import 'package:case_data/case_data.dart';
import 'package:equatable/equatable.dart';

/// Чем кончилась отмена хода.
sealed class CancelOutcome extends Equatable {
  const CancelOutcome();

  @override
  List<Object?> get props => [];
}

/// Ход отменён — S6 уходит на дело, а «Повторить сейчас» запускает новый ход.
class TurnCancelled extends CancelOutcome {
  const TurnCancelled(this.turn);

  final Turn turn;

  @override
  List<Object?> get props => [turn];
}

/// Ход успел закончиться (`409 turn_not_cancellable`): отменять нечего,
/// человека ведут на результат. [status] — [TurnStatus.unknown], если сервер
/// его не прислал: куда вести, экран узнаёт перечитыванием хода.
class TurnAlreadyFinished extends CancelOutcome {
  const TurnAlreadyFinished(this.status);

  final TurnStatus status;

  @override
  List<Object?> get props => [status];
}
