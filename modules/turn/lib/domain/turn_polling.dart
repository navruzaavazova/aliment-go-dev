/// Константы ожидания разбора — числа клиента, на сервер не влияют
/// (AG-0011 SPEC §5, `docs/api/openapi.yaml`, `getTurn`).
abstract final class TurnPolling {
  /// Как часто спрашивать состояние хода.
  static const Duration interval = Duration(seconds: 2);

  /// Порог «дольше обычного»: считается от `created_at` по серверному
  /// времени, а не по часам устройства.
  static const Duration slowThreshold = Duration(seconds: 45);

  /// Сколько сетевых ошибок подряд считать потерей связи. Одиночная ошибка
  /// пользователю не видна: ход на сервере жив, следующий запрос его застанет.
  static const int maxConsecutiveErrors = 3;
}
