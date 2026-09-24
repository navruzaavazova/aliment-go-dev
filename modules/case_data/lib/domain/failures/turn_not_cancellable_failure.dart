import 'package:case_data/domain/entities/turn_status.dart';
import 'package:core_contracts/core_contracts.dart';

/// Ход уже закончился — `409 turn_not_cancellable`. Отменять нечего:
/// клиент ведёт на результат по [status] (гонка отмены и готовности).
class TurnNotCancellableFailure extends AppFailure {
  const TurnNotCancellableFailure({
    required this.status,
    super.message = 'Turn is already completed',
  });

  /// Текущий статус хода из `details.status`; нет или незнакомый —
  /// [TurnStatus.unknown], и результат перечитывается запросом.
  final TurnStatus status;

  @override
  List<Object?> get props => [message, status];
}
