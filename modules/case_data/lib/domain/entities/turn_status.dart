/// Статус хода (`Turn.status` контракта). Пока `processing` — клиент поллит;
/// остальные статусы — итог хода, поллинг закончен (AG-0013).
///
/// Значение провода — поле [wire], а не `@JsonValue`: статус приходит из двух
/// мест — тела ответа и `details.status` у `409 turn_not_cancellable`, и второе
/// генератору не видно. Разбор — [fromWire], в DTO он подключён через
/// `@JsonKey(fromJson: …)`.
enum TurnStatus {
  processing('processing'),

  /// Модель просит уточнений — S7.
  needInfo('need_info'),

  /// План готов — S8.
  ready('ready'),

  /// Ситуация вне алгоритмов — экран «к юристу» на S8.
  stop('stop'),

  /// Ход упал: причина — в `failure.code`, повтор — новый ход.
  failed('failed'),

  /// Отменён клиентом (`POST …/cancel`).
  cancelled('cancelled'),

  /// Значение, которого нет в контракте этой версии: разбор не падает (D15).
  unknown('');

  const TurnStatus(this.wire);

  /// Значение в JSON.
  final String wire;

  /// Значение из JSON → статус; незнакомое или не строка → [unknown].
  static TurnStatus fromWire(Object? value) => values.firstWhere(
    (status) => status != unknown && status.wire == value,
    orElse: () => unknown,
  );
}
