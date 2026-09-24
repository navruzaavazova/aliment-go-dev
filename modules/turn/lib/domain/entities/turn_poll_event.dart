import 'package:case_data/case_data.dart';
import 'package:equatable/equatable.dart';
import 'package:turn/domain/turn_polling.dart';

/// Что происходит с ходом, пока S6 его ждёт. Стрим закрывается на всём,
/// кроме [TurnProgress].
sealed class TurnPollEvent extends Equatable {
  const TurnPollEvent();

  @override
  List<Object?> get props => [];
}

/// Ход идёт. [isSlow] — порог «дольше обычного» уже пройден.
class TurnProgress extends TurnPollEvent {
  const TurnProgress({required this.snapshot, required this.isSlow});

  final TurnSnapshot snapshot;
  final bool isSlow;

  @override
  List<Object?> get props => [snapshot, isSlow];
}

/// Ход закончился — любым статусом, включая `failed` и `cancelled`.
class TurnFinished extends TurnPollEvent {
  const TurnFinished(this.turn);

  final Turn turn;

  @override
  List<Object?> get props => [turn];
}

/// Связи нет: несколько сетевых ошибок подряд
/// ([TurnPolling.maxConsecutiveErrors]). Ход на сервере жив — «Повторить»
/// возобновляет поллинг того же хода.
class TurnConnectionLost extends TurnPollEvent {
  const TurnConnectionLost();
}

/// Хода или дела нет (`404`). Повторять нечего — только «Вернуться к делу».
class TurnMissing extends TurnPollEvent {
  const TurnMissing();
}
