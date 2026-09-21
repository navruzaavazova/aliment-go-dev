import 'package:common_base/utils.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // Литералом не пишем: неразрывный пробел в исходнике не виден глазу.
  final nbsp = String.fromCharCode(0x00A0);
  final narrowNbsp = String.fromCharCode(0x202F);

  group('AmountInput.parse', () {
    test('пустая и пробельная строка — не заполнено', () {
      expect(AmountInput.parse(''), const AmountEmpty());
      expect(AmountInput.parse('   '), const AmountEmpty());
    });

    test('цифры с пробелами-разделителями', () {
      expect(AmountInput.parse('15000'), const AmountValid(15000));
      expect(AmountInput.parse('15 000'), const AmountValid(15000));
      expect(AmountInput.parse(' 1 500 000 '), const AmountValid(1500000));
    });

    test('неразрывные пробелы — тоже разделители', () {
      expect(AmountInput.parse('15${nbsp}000'), const AmountValid(15000));
      expect(AmountInput.parse('15${narrowNbsp}000'), const AmountValid(15000));
    });

    test('копейки, буквы и знаки — ошибка, а не обрезка', () {
      for (final text in <String>[
        '15 000,50',
        '15000.50',
        '15к',
        'abc',
        '-500',
        '+500',
        '15 000 ₽',
      ]) {
        expect(AmountInput.parse(text), const AmountInvalid(), reason: text);
      }
    });

    test('число больше int — ошибка, а не падение', () {
      expect(
        AmountInput.parse('99999999999999999999999'),
        const AmountInvalid(),
      );
    });

    test('ноль и ведущие нули — число', () {
      expect(AmountInput.parse('0'), const AmountValid(0));
      expect(AmountInput.parse('007'), const AmountValid(7));
    });
  });

  group('AmountInput.format', () {
    test('разряды через пробел', () {
      expect(AmountInput.format(0), '0');
      expect(AmountInput.format(999), '999');
      expect(AmountInput.format(1000), '1 000');
      expect(AmountInput.format(15000), '15 000');
      expect(AmountInput.format(1500000), '1 500 000');
    });

    test('формат и разбор сходятся', () {
      expect(
        AmountInput.parse(AmountInput.format(1234567)),
        const AmountValid(1234567),
      );
    });
  });

  group('AmountInput.groupDigits', () {
    test('группирует справа по три', () {
      expect(AmountInput.groupDigits(''), '');
      expect(AmountInput.groupDigits('12'), '12');
      expect(AmountInput.groupDigits('1234'), '1 234');
      expect(AmountInput.groupDigits('123456'), '123 456');
    });
  });
}
