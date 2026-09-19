import 'package:flutter_test/flutter_test.dart';
import 'package:tokens/domain/entities/auth_token.dart';

void main() {
  group('AuthToken', () {
    test('пустая пара — токенов нет', () {
      expect(AuthToken.empty.hasAccessToken, isFalse);
      expect(AuthToken.empty.hasRefreshToken, isFalse);
      expect(AuthToken.empty.isComplete, isFalse);
    });

    test('пара полна, только когда есть оба токена', () {
      const both = AuthToken(accessToken: 'a', refreshToken: 'r');
      const accessOnly = AuthToken(accessToken: 'a', refreshToken: '');
      const refreshOnly = AuthToken(accessToken: '', refreshToken: 'r');

      expect(both.isComplete, isTrue);
      expect(accessOnly.isComplete, isFalse);
      expect(refreshOnly.isComplete, isFalse);
    });

    test('toString не раскрывает значения токенов', () {
      const token = AuthToken(
        accessToken: 'access.jwt.secret',
        refreshToken: 'refresh.jwt.secret',
      );

      expect(token.toString(), 'AuthToken(access: ***, refresh: ***)');
      expect('$token', isNot(contains('secret')));
    });

    test('toString показывает отсутствующий токен прочерком', () {
      expect(AuthToken.empty.toString(), 'AuthToken(access: -, refresh: -)');
      expect(
        const AuthToken(accessToken: 'a', refreshToken: '').toString(),
        'AuthToken(access: ***, refresh: -)',
      );
    });
  });
}
