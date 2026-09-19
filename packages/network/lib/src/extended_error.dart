/// Внутренние ошибки сетевого слоя. Наружу не выходят:
/// `NetworkErrorHandler` переводит их в `AppFailure`.
sealed class ExtendedError implements Exception {
  const ExtendedError();
}

/// Ответ пришёл, но парсер не смог собрать модель.
final class ParseError extends ExtendedError {
  const ParseError(this.cause, this.stackTrace);

  final Object cause;
  final StackTrace stackTrace;

  @override
  String toString() => 'ParseError: $cause';
}
