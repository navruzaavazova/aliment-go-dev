import 'package:common_base/storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:tokens/data/storage/token_pair_storage.dart';
import 'package:tokens/data/storage/tokens_storage_key.dart';
import 'package:tokens/domain/entities/auth_token.dart';

class _MockSecureStorage extends Mock implements SecureStorage {}

void main() {
  late _MockSecureStorage secureStorage;
  late TokenPairStorage storage;

  const token = AuthToken(accessToken: 'access-1', refreshToken: 'refresh-1');

  setUpAll(() => registerFallbackValue(TokensStorageKey.accessToken));

  setUp(() {
    secureStorage = _MockSecureStorage();
    storage = TokenPairStorage(secureStorage);
  });

  void stubRead({String? access, String? refresh}) {
    when(() => secureStorage.getValue(TokensStorageKey.accessToken))
        .thenAnswer((_) async => access);
    when(() => secureStorage.getValue(TokensStorageKey.refreshToken))
        .thenAnswer((_) async => refresh);
  }

  void stubWrite() {
    when(() => secureStorage.setValue(any(), any())).thenAnswer((_) async {});
  }

  group('read', () {
    test('собирает пару из secure storage', () async {
      stubRead(access: 'access-1', refresh: 'refresh-1');

      expect(await storage.read(), token);
    });

    test('пустое хранилище → AuthToken.empty', () async {
      stubRead();

      expect(await storage.read(), AuthToken.empty);
    });

    test('кэш: повторный read не ходит в secure storage', () async {
      stubRead(access: 'access-1', refresh: 'refresh-1');

      await storage.read();
      await storage.read();

      verify(() => secureStorage.getValue(TokensStorageKey.accessToken))
          .called(1);
      verify(() => secureStorage.getValue(TokensStorageKey.refreshToken))
          .called(1);
    });
  });

  group('write', () {
    test('пишет оба значения и обновляет кэш', () async {
      stubWrite();

      await storage.write(token);

      verify(
        () => secureStorage.setValue(TokensStorageKey.accessToken, 'access-1'),
      ).called(1);
      verify(
        () =>
            secureStorage.setValue(TokensStorageKey.refreshToken, 'refresh-1'),
      ).called(1);
      expect(await storage.read(), token);
      verifyNever(() => secureStorage.getValue(any()));
    });

    test(
      'падение записи сбрасывает кэш — следующий read перечитывает',
      () async {
        stubRead(access: 'old-access', refresh: 'old-refresh');
        await storage.read();
        when(() => secureStorage.setValue(any(), any()))
            .thenThrow(Exception('keychain'));

        await expectLater(storage.write(token), throwsA(isA<Exception>()));

        stubRead(access: 'real-access', refresh: 'real-refresh');
        expect(
          await storage.read(),
          const AuthToken(
            accessToken: 'real-access',
            refreshToken: 'real-refresh',
          ),
        );
      },
    );
  });

  group('clear', () {
    test('удаляет оба ключа, кэш — пустая пара', () async {
      when(() => secureStorage.deleteValue(any())).thenAnswer((_) async {});

      await storage.clear();

      verify(() => secureStorage.deleteValue(TokensStorageKey.accessToken))
          .called(1);
      verify(() => secureStorage.deleteValue(TokensStorageKey.refreshToken))
          .called(1);
      expect(await storage.read(), AuthToken.empty);
      verifyNever(() => secureStorage.getValue(any()));
    });
  });
}
