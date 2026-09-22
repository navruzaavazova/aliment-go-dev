import 'package:case_data/data/data_source/turns_remote_data_source.dart';
import 'package:case_data/data/dto/create_turn_request.dart';
import 'package:case_data/domain/failures/turn_in_progress_failure.dart';
import 'package:case_data/domain/repository_interfaces/turn_repository.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:network/network.dart';

/// Репозиторий хода. Из кодов ошибок разбирает один — `409 turn_in_progress`:
/// его смысл («иди поллить тот ход») одинаков для всех экранов, что запускают
/// ход (S5, S7). Остальное пробрасывается как есть (D42).
class TurnRepositoryImpl implements TurnRepository {
  const TurnRepositoryImpl({required this._remoteDataSource});

  final TurnsRemoteDataSource _remoteDataSource;

  static const _conflict = 409;
  static const _turnInProgress = 'turn_in_progress';
  static const _turnIdKey = 'turn_id';

  @override
  Future<String> createTurn({
    required String caseId,
    required String message,
    required String idempotencyKey,
  }) async {
    try {
      final response = await _remoteDataSource.createTurn(
        caseId: caseId,
        request: CreateTurnRequest(message: message),
        idempotencyKey: idempotencyKey,
      );

      return response.turnId;
    } on ServerFailure<ServerError> catch (failure) {
      final turnId = failure.model.details[_turnIdKey];

      // 409 без кода или без `turn_id` — не «ход идёт», а сбой:
      // вести на поллинг нечего.
      if (failure.statusCode == _conflict &&
          failure.model.code == _turnInProgress &&
          turnId is String) {
        throw TurnInProgressFailure(turnId: turnId);
      }

      rethrow;
    }
  }
}
