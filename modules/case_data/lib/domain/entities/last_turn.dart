import 'package:case_data/domain/entities/turn_status.dart';
import 'package:equatable/equatable.dart';

/// Последний законченный ход дела — `Case.last_turn` (D68, ревью AG-0029).
///
/// По нему S3 видит `stop`, когда `next_action` занят более срочным
/// поводом. Идущий ход — `Case.activeTurnId`, не здесь.
class LastTurn extends Equatable {
  const LastTurn({required this.turnId, required this.status});

  final String turnId;

  /// Итог хода; незнакомое — `unknown`.
  final TurnStatus status;

  @override
  List<Object?> get props => [turnId, status];
}
