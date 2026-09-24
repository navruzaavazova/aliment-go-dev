import 'package:case_data/case_data.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:turn/domain/entities/cancel_outcome.dart';
import 'package:turn/domain/entities/turn_target.dart';

/// «Отменить» и первый шаг «Повторить сейчас» на S6.
///
/// Ход уже закончился — это не ошибка: `409 turn_not_cancellable` становится
/// [TurnAlreadyFinished], и экран ведёт на результат, а не на дело.
/// Нет сети — `Result.failure(NoConnectionFailure)`: остаёмся на S6, поллинг
/// продолжается.
class CancelTurnUseCase extends UseCase<CancelOutcome, TurnTarget> {
  const CancelTurnUseCase({required this._repository});

  final TurnRepository _repository;

  @override
  Future<CancelOutcome> makeRequest(TurnTarget params) async {
    try {
      final turn = await _repository.cancelTurn(
        caseId: params.caseId,
        turnId: params.turnId,
      );

      return TurnCancelled(turn);
    } on TurnNotCancellableFailure catch (failure) {
      return TurnAlreadyFinished(failure.status);
    }
  }
}
