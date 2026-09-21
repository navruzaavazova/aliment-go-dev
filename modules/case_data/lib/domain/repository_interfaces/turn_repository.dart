/// Ходы дела на сервере. Один ход — один вызов модели на бэкенде (D11);
/// клиент запускает ход и поллит его (поллинг — AG-0013).
///
/// Ошибки — `AppFailure`: `TurnInProgressFailure`, если у дела уже идёт ход;
/// прочее — как пришло из сети (`ServerFailure` с кодом, D42). 401 сюда
/// не доходит: его разбирают `AuthInterceptor` и `SessionExpiredHandler`.
abstract interface class TurnRepository {
  /// `POST /api/v1/cases/{case_id}/turns` с ситуацией [message] — `202`,
  /// результат — `turn_id` запущенного хода.
  ///
  /// [idempotencyKey] — заголовок `Idempotency-Key`: повтор с тем же ключом
  /// отдаёт тот же ход, а не второй.
  Future<String> createTurn({
    required String caseId,
    required String message,
    required String idempotencyKey,
  });
}
