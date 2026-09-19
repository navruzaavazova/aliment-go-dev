import 'package:core_contracts/core_contracts.dart';
import 'package:test/test.dart';

void main() {
  group('StringExtension', () {
    test('capitalize', () {
      expect('hELLO'.capitalize(), 'Hello');
      expect('a'.capitalize(), 'A');
      expect(''.capitalize(), '');
    });

    test('prepareForNum', () {
      expect('1 234,5'.prepareForNum(), '1234.5');
    });

    test('removeAllWhiteSpaces убирает и неразрывный пробел', () {
      expect('1 234 5'.removeAllWhiteSpaces(), '12345');
    });

    test('isNullOrEmpty', () {
      const String? nullString = null;

      expect(nullString.isNullOrEmpty, isTrue);
      expect(''.isNullOrEmpty, isTrue);
      expect('x'.isNullOrEmpty, isFalse);
    });
  });

  group('DateTimeExtension', () {
    test('isSameDay игнорирует время', () {
      final morning = DateTime(2026, 9, 1, 8);
      final night = DateTime(2026, 9, 1, 23, 59);
      final nextDay = DateTime(2026, 9, 2);

      expect(morning.isSameDay(night), isTrue);
      expect(night.isSameDay(nextDay), isFalse);
    });

    test('isBetween включает границы', () {
      final start = DateTime(2026);
      final end = DateTime(2026, 12, 31);

      expect(start.isBetween(start, end), isTrue);
      expect(end.isBetween(start, end), isTrue);
      expect(DateTime(2027).isBetween(start, end), isFalse);
    });
  });

  group('ListExtension', () {
    test('getRangeOrMin обрезает по длине', () {
      expect([1, 2, 3].getRangeOrMin(1, 10), [2, 3]);
      expect([1, 2, 3].getRangeOrMin(0, 2), [1, 2]);
    });
  });

  group('NumExtension', () {
    test('removeDecimalZero', () {
      expect(12.0.removeDecimalZero(), '12');
      expect(12.5.removeDecimalZero(), '12.50');
    });
  });

  group('DurationExtension', () {
    test('printDurationMMss', () {
      expect(
        const Duration(minutes: 5, seconds: 7).printDurationMMss(),
        '05:07',
      );
      expect(const Duration(minutes: 15).printDurationMMss(), '15:00');
    });

    test('printDurationMss — минуты без ведущего нуля', () {
      expect(const Duration(seconds: 42).printDurationMss(), '0:42');
      expect(
        const Duration(minutes: 14, seconds: 38).printDurationMss(),
        '14:38',
      );
      expect(const Duration(minutes: 5).printDurationMss(), '5:00');
      expect(Duration.zero.printDurationMss(), '0:00');
    });

    test('дольше часа: минуты не сворачиваются в часы', () {
      // Отсчёт приходит с сервера и может быть любым: 90 минут это `90:00`,
      // а не `30:00`.
      const long = Duration(hours: 1, minutes: 30, seconds: 5);

      expect(long.printDurationMMss(), '90:05');
      expect(long.printDurationMss(), '90:05');
      expect(
        const Duration(hours: 1, minutes: 2, seconds: 3).printDurationMMss(),
        '62:03',
      );
    });
  });
}
