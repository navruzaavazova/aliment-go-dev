import 'package:common_base/localization.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const ru = Locale('ru');
  final strings = lookupAppLocalizations(ru);

  group('AppFileSize', () {
    test('PDF клиента 1 260 905 байт — «1,2 МБ» (по 1024)', () {
      expect(AppFileSize.format(1260905, strings, ru), '1,2 МБ');
    });

    test('десятичная запятая и один знак', () {
      expect(AppFileSize.format(1024 * 1024, strings, ru), '1,0 МБ');
      expect(AppFileSize.format(15 * 1024 * 1024 ~/ 10, strings, ru), '1,5 МБ');
    });

    test('меньше 0,1 МБ — «0,1 МБ», не ноль', () {
      expect(AppFileSize.format(0, strings, ru), '0,1 МБ');
      expect(AppFileSize.format(2048, strings, ru), '0,1 МБ');
    });

    test('неподдерживаемая локаль — по запасной', () {
      expect(
        AppFileSize.format(1260905, strings, const Locale('en')),
        '1,2 МБ',
      );
    });
  });
}
