import 'package:core_contracts/core_contracts.dart';

/// У дела уже идёт ход — `409 turn_in_progress` (D49). Новый не запущен;
/// клиент уходит на поллинг хода [turnId].
class TurnInProgressFailure extends AppFailure {
  const TurnInProgressFailure({
    required this.turnId,
    super.message = 'Turn in progress',
  });

  final String turnId;

  @override
  List<Object?> get props => [message, turnId];
}
