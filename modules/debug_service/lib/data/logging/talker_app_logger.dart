import 'package:core_contracts/core_contracts.dart';
import 'package:talker/talker.dart';

/// [Logger] поверх Talker — единственная реализация контракта в приложении.
/// Всё, что пишут через [Logger], попадает в ленту дебаг-экрана.
///
/// Имя не `TalkerLogger`: так называется собственный класс пакета talker.
class TalkerAppLogger implements Logger {
  const TalkerAppLogger(this._talker);

  final Talker _talker;

  @override
  void debug(String message) => _talker.debug(message);

  @override
  void info(String message) => _talker.info(message);

  @override
  void warning(String message, {Object? error, StackTrace? stackTrace}) =>
      _talker.warning(message, error, stackTrace);

  @override
  void error(Object error, StackTrace stackTrace, {String? message}) =>
      _talker.handle(error, stackTrace, message);
}
