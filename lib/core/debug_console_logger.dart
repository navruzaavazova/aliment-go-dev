import 'package:core_contracts/core_contracts.dart';
import 'package:flutter/foundation.dart';

/// Консольная реализация [Logger] до переноса `debug_service` (⏳ Q21,
/// `docs/followups.md` §3): пишет через `debugPrint`, только при [isEnabled].
/// Bootstrap передаёт `kDebugMode` — в release лог молчит.
///
/// Логгер ничего не фильтрует. Не передавать в него токены, паспорт, СНИЛС,
/// ИНН, банковские реквизиты и сырые `facts` — ответственность вызывающего
/// (CLAUDE.md, запреты 2 и 8). Это касается и `error`: печатается его
/// `toString()`, поэтому исключения с телом ответа или заголовками сюда
/// не отдаём.
class DebugConsoleLogger implements Logger {
  const DebugConsoleLogger({required this.isEnabled});

  final bool isEnabled;

  @override
  void debug(String message) => _print('DEBUG', message);

  @override
  void info(String message) => _print('INFO', message);

  @override
  void warning(String message, {Object? error, StackTrace? stackTrace}) =>
      _print('WARNING', message, error: error, stackTrace: stackTrace);

  @override
  void error(Object error, StackTrace stackTrace, {String? message}) =>
      _print('ERROR', message ?? '', error: error, stackTrace: stackTrace);

  void _print(
    String level,
    String message, {
    Object? error,
    StackTrace? stackTrace,
  }) {
    if (!isEnabled) {
      return;
    }

    final buffer = StringBuffer('[$level] $message');
    if (error != null) {
      buffer.write('\n$error');
    }
    if (stackTrace != null) {
      buffer.write('\n$stackTrace');
    }

    debugPrint(buffer.toString());
  }
}
