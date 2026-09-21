/// Заголовок идемпотентности `POST` — `components.parameters.IdempotencyKey`
/// контракта. Повтор с тем же значением отдаёт уже созданное (дело, ход),
/// а не второе: на мобильной сети ответ может потеряться.
const idempotencyKeyHeader = 'Idempotency-Key';
