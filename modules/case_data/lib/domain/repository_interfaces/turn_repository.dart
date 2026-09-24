import 'package:case_data/domain/entities/turn.dart';
import 'package:case_data/domain/entities/turn_input.dart';
import 'package:case_data/domain/entities/turn_snapshot.dart';

/// Ходы дела на сервере. Один ход — один вызов модели на бэкенде (D11);
/// клиент запускает ход, поллит его и может отменить.
///
/// Ошибки — `AppFailure`: `TurnInProgressFailure`, если у дела уже идёт ход,
/// `TurnNotFoundFailure` и `TurnNotCancellableFailure`; прочее — как пришло
/// из сети (`ServerFailure` с кодом, D42). 401 сюда не доходит: его разбирают
/// `AuthInterceptor` и `SessionExpiredHandler`.
abstract interface class TurnRepository {
  /// `POST /api/v1/cases/{case_id}/turns` с ситуацией или ответами [input] —
  /// `202`, результат — `turn_id` запущенного хода. [UnsupportedTurnInput]
  /// не отправляется — `ArgumentError`.
  ///
  /// [idempotencyKey] — заголовок `Idempotency-Key`: повтор с тем же ключом
  /// отдаёт тот же ход, а не второй.
  Future<String> createTurn({
    required String caseId,
    required TurnInput input,
    required String idempotencyKey,
  });

  /// `GET /api/v1/cases/{case_id}/turns/{turn_id}` — состояние хода и время
  /// сервера на момент ответа: порог «дольше обычного» на S6 считается
  /// по нему, а не по часам устройства (AG-0013).
  Future<TurnSnapshot> getTurn({
    required String caseId,
    required String turnId,
  });

  /// `POST /api/v1/cases/{case_id}/turns/{turn_id}/cancel` — отменённый ход.
  /// Ход уже закончился — `TurnNotCancellableFailure` с его статусом.
  Future<Turn> cancelTurn({required String caseId, required String turnId});
}
