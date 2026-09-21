import 'package:common_base/utils.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('DateInput.parse', () {
    test('пустая и пробельная строка — не заполнено', () {
      expect(DateInput.parse(''), const DateInputEmpty());
      expect(DateInput.parse('   '), const DateInputEmpty());
    });

    test('полная настоящая дата — локальная полночь', () {
      expect(
        DateInput.parse('04.09.2026'),
        DateInputValid(DateTime(2026, 9, 4)),
      );
    });

    test('пробелы по краям не мешают', () {
      expect(
        DateInput.parse(' 04.09.2026 '),
        DateInputValid(DateTime(2026, 9, 4)),
      );
    });

    test('недописанная дата — ошибка, а не пустота', () {
      for (final text in <String>['12.0', '12.03', '12.03.202', '1']) {
        expect(DateInput.parse(text), const DateInputInvalid(), reason: text);
      }
    });

    test('несуществующая дата — ошибка', () {
      for (final text in <String>[
        '31.02.2024',
        '30.02.2024',
        '31.04.2025',
        '00.01.2025',
        '01.00.2025',
        '01.13.2025',
        '32.01.2025',
        '01.01.0000',
      ]) {
        expect(DateInput.parse(text), const DateInputInvalid(), reason: text);
      }
    });

    test('29 февраля — только в високосный год', () {
      expect(
        DateInput.parse('29.02.2024'),
        DateInputValid(DateTime(2024, 2, 29)),
      );
      expect(DateInput.parse('29.02.2025'), const DateInputInvalid());
      expect(DateInput.parse('29.02.1900'), const DateInputInvalid());
      expect(
        DateInput.parse('29.02.2000'),
        DateInputValid(DateTime(2000, 2, 29)),
      );
    });

    test('чужой формат — ошибка: разбор строго по маске', () {
      for (final text in <String>['2026-09-04', '4.9.2026', '04/09/2026']) {
        expect(DateInput.parse(text), const DateInputInvalid(), reason: text);
      }
    });
  });

  group('DateInput.format', () {
    test('дд.мм.гггг с ведущими нулями, время отбрасывается', () {
      expect(DateInput.format(DateTime(2026, 9, 4, 18, 30)), '04.09.2026');
    });

    test('формат и разбор сходятся', () {
      final date = DateTime(2019, 1, 31);

      expect(DateInput.parse(DateInput.format(date)), DateInputValid(date));
    });
  });
}
