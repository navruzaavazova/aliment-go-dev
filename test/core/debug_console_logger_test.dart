import 'package:alimentgo/core/debug_console_logger.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late List<String> printed;
  late DebugPrintCallback original;

  setUp(() {
    printed = <String>[];
    original = debugPrint;
    debugPrint = (message, {wrapWidth}) => printed.add(message ?? '');
  });

  tearDown(() => debugPrint = original);

  group('DebugConsoleLogger', () {
    test('выключенный ничего не пишет', () {
      const DebugConsoleLogger(isEnabled: false)
        ..debug('d')
        ..info('i')
        ..warning('w', error: StateError('x'))
        ..error(StateError('e'), StackTrace.empty, message: 'm');

      expect(printed, isEmpty);
    });

    test('включённый пишет уровень и сообщение', () {
      const DebugConsoleLogger(isEnabled: true)
        ..debug('отладка')
        ..info('старт');

      expect(printed, <String>['[DEBUG] отладка', '[INFO] старт']);
    });

    test('ошибка и стек идут следом за сообщением', () {
      const DebugConsoleLogger(isEnabled: true).error(
        StateError('сломалось'),
        StackTrace.fromString('#0 main'),
        message: 'контекст',
      );

      expect(printed.single, startsWith('[ERROR] контекст'));
      expect(printed.single, contains('сломалось'));
      expect(printed.single, contains('#0 main'));
    });
  });
}
