import 'package:auth/domain/entities/email.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Email', () {
    test('нормализуется как на сервере: trim и нижний регистр', () {
      expect(
        Email.tryParse('  M.Ivanova@Mail.RU ')?.value,
        'm.ivanova@mail.ru',
      );
    });

    for (final valid in <String>[
      'm.ivanova@mail.ru',
      'a@b.co',
      'user+tag@sub.domain.org',
      'почта@мвд.рф',
    ]) {
      test('«$valid» — адрес', () {
        expect(Email.isValid(valid), isTrue);
        expect(Email.tryParse(valid), isNotNull);
      });
    }

    for (final invalid in <String>[
      '',
      '   ',
      'm.ivanova',
      'm.ivanova@',
      '@mail.ru',
      'm.ivanova@mail',
      'm.ivanova@mail.',
      'm.ivanova@.ru',
      'm.ivanova@mail..ru',
      'm ivanova@mail.ru',
      'm@ivanova@mail.ru',
    ]) {
      test('«$invalid» — не адрес: нет @ или домена', () {
        expect(Email.isValid(invalid), isFalse);
        expect(Email.tryParse(invalid), isNull);
      });
    }

    test('длиннее 254 — не адрес', () {
      final local = 'a' * 64;
      final domain = '${'b' * 186}.ru';
      final exactly = '$local@$domain';

      expect(exactly.length, Email.maxLength);
      expect(Email.isValid(exactly), isTrue);
      expect(Email.isValid('a$exactly'), isFalse);
    });

    test('равенство — по нормализованному значению', () {
      expect(
        Email.tryParse('M.IVANOVA@MAIL.RU'),
        Email.tryParse('m.ivanova@mail.ru'),
      );
    });

    test('в toString — маска: адрес — персональные данные', () {
      final email = Email.tryParse('m.ivanova@mail.ru')!;

      expect(email.toString(), 'Email(m***@mail.ru)');
      expect(email.toString(), isNot(contains('ivanova')));
    });
  });
}
