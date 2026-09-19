/// Контракт логирования. Реализация — в приложении
/// (`debug_service` пишет в Talker, оттуда лента для QA).
abstract interface class Logger {
  /// Отладочное сообщение: подробности, интересные только разработчику.
  void debug(String message);

  /// Значимое событие штатного сценария (старт, логин, смена окружения).
  void info(String message);

  /// Нештатная, но не фатальная ситуация: деградация, ретрай, пустой ответ.
  void warning(String message, {Object? error, StackTrace? stackTrace});

  /// Ошибка со стек-трейсом. [message] — контекст, если он не виден из [error].
  void error(Object error, StackTrace stackTrace, {String? message});
}
