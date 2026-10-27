import 'package:case_data/domain/failures/case_archived_failure.dart';
import 'package:case_data/domain/failures/turn_in_progress_failure.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:network/network.dart';

/// `409` записей дела → ошибки домена (AG-0031):
/// - `case_archived` → [CaseArchivedFailure] — у фактов, подач, хода
///   и переименования;
/// - `turn_in_progress` с `turn_id` → [TurnInProgressFailure] — у запуска
///   хода и у завершения дела.
///
/// Остальное — `null`: вызывающий разбирает ошибку дальше сам.
extension CaseConflictMapper on ServerFailure<ServerError> {
  static const _conflict = 409;
  static const _caseArchived = 'case_archived';
  static const _turnInProgress = 'turn_in_progress';
  static const _turnIdKey = 'turn_id';

  AppFailure? toCaseConflict() {
    if (statusCode != _conflict) return null;

    final turnId = model.details[_turnIdKey];

    return switch (model.code) {
      _caseArchived => CaseArchivedFailure(message: model.message),
      // Без `turn_id` вести на поллинг нечего — это сбой, а не «ход идёт».
      _turnInProgress when turnId is String => TurnInProgressFailure(
        turnId: turnId,
      ),
      _ => null,
    };
  }
}
