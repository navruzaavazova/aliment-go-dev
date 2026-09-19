import 'package:auth/domain/entities/password.dart';
import 'package:auth/domain/entities/password_rules.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('PasswordRules', () {
    test('пусто — ничего не выполнено, но длина в пределах', () {
      expect(PasswordRules.check(''), PasswordCheck.empty);
    });

    test('от 8 символов: 7 — мало, 8 — хватит', () {
      expect(PasswordRules.check('abcdefg').hasMinLength, isFalse);
      expect(PasswordRules.check('abcdefgh').hasMinLength, isTrue);
    });

    test('длина — в символах, а не в UTF-16: эмодзи считается одним', () {
      // Семь символов, но девять UTF-16-единиц.
      const password = 'парол😀😀';

      expect(password.length, greaterThan(PasswordRules.minLength));
      expect(PasswordRules.check(password).hasMinLength, isFalse);
    });

    test('не больше 128 символов', () {
      expect(PasswordRules.check('a1' * 64).fitsMaxLength, isTrue);
      expect(PasswordRules.check('${'a1' * 64}b').fitsMaxLength, isFalse);
    });

    test('цифра обязательна', () {
      expect(PasswordRules.check('password').hasDigit, isFalse);
      expect(PasswordRules.check('passw0rd').hasDigit, isTrue);
    });

    test('заглавная — любая буква с парой, в том числе кириллица', () {
      expect(PasswordRules.check('пароль12').hasCapital, isFalse);
      expect(PasswordRules.check('Пароль12').hasCapital, isTrue);
      expect(PasswordRules.check('passworD1').hasCapital, isTrue);
      expect(PasswordRules.check('12345678!').hasCapital, isFalse);
    });

    test('принимается без заглавной — она желательна, не обязательна', () {
      expect(PasswordRules.check('пароль12').isAcceptable, isTrue);
    });

    test('кириллица и символы — законные', () {
      expect(PasswordRules.check('пароль №1 ё!').isAcceptable, isTrue);
    });

    test('без цифры или короче 8 — не принимается', () {
      expect(PasswordRules.check('пароль-без-цифр').isAcceptable, isFalse);
      expect(PasswordRules.check('пар1').isAcceptable, isFalse);
    });
  });

  group('Password', () {
    test('проверка правил — та же, что у PasswordRules', () {
      expect(const Password('Пароль12').check, PasswordRules.check('Пароль12'));
    });

    test('в toString значения нет — только «есть / нет»', () {
      expect(const Password('Пароль2026').toString(), 'Password(***)');
      expect(Password.empty.toString(), 'Password(-)');
    });

    test('равенство — по значению', () {
      expect(const Password('a1b2c3d4'), const Password('a1b2c3d4'));
      expect(const Password('a1b2c3d4'), isNot(const Password('a1b2c3d5')));
    });
  });
}
