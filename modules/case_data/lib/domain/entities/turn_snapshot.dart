import 'package:case_data/domain/entities/turn.dart';
import 'package:equatable/equatable.dart';

/// Ход плюс время сервера на момент ответа — заголовок `Date` (AG-0013).
///
/// Порог «дольше обычного» на S6 считается как [serverNow] − `createdAt`:
/// часы устройства могут уехать, а к идущему ходу возвращаются и через час.
class TurnSnapshot extends Equatable {
  const TurnSnapshot({required this.turn, required this.serverNow});

  final Turn turn;

  /// UTC. Заголовка нет или он битый — часы устройства (в лог — warning).
  final DateTime serverNow;

  /// Сколько ход уже идёт по часам сервера.
  Duration get elapsed => serverNow.difference(turn.createdAt);

  @override
  List<Object?> get props => [turn, serverNow];
}
