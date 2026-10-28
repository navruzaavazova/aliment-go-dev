import 'package:common_base/services.dart';
import 'package:common_base/storage.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:tokens/data/service/session_account_service_impl.dart';
import 'package:tokens/data/storage/tokens_storage_key.dart';
import 'package:tokens/domain/entities/expired_session.dart';
import 'package:tokens/domain/entities/previous_session.dart';

class _MemorySecureStorage implements SecureStorage {
  final Map<String, String> values = {};

  /// Ошибка на чтение — сбой Keychain.
  Error? readError;

  @override
  Future<String?> getValue(StorageKey key) async {
    final error = readError;
    if (error != null) throw error;

    return values[key.key];
  }

  @override
  Future<void> setValue(StorageKey key, String value) async =>
      values[key.key] = value;

  @override
  Future<void> deleteValue(StorageKey key) async => values.remove(key.key);
}

class _SpyReset implements LocalDataReset {
  int clears = 0;

  @override
  Future<void> clear() async => clears++;
}

class _FailingReset implements LocalDataReset {
  @override
  Future<void> clear() async => throw StateError('prefs');
}

class _Clock implements AppClock {
  DateTime value = DateTime(2026, 10, 27, 12);

  @override
  DateTime now() => value;
}

class _MockLogger extends Mock implements Logger {}

void main() {
  late _MemorySecureStorage storage;
  late _SpyReset drafts;
  late _Clock clock;
  late _MockLogger logger;
  late SessionAccountServiceImpl service;

  setUpAll(() => registerFallbackValue(StackTrace.empty));

  setUp(() {
    storage = _MemorySecureStorage();
    drafts = _SpyReset();
    clock = _Clock();
    logger = _MockLogger();
    service = SessionAccountServiceImpl(
      storage: storage,
      localData: [drafts],
      clock: clock,
      logger: logger,
    );
  });

  String? account() => storage.values[TokensStorageKey.accountEmail.key];
  bool hasExpired() =>
      storage.values.containsKey(TokensStorageKey.expiredSession.key);

  /// Аккаунт вошёл, затем его сессия истекла.
  Future<void> expire(String email) async {
    await service.settle(email);
    await service.markExpired();
  }

  group('settle', () {
    test('истёкшей сессии нет — данные целы, аккаунт запомнен', () async {
      expect(await service.settle(' Anna@Mail.ru '), PreviousSession.none);

      expect(drafts.clears, 0);
      expect(account(), 'anna@mail.ru');
    });

    test('тот же аккаунт и меньше суток — resumed, данные целы', () async {
      await expire('anna@mail.ru');
      clock.value = clock.value.add(const Duration(hours: 23));

      expect(await service.settle('ANNA@mail.ru'), PreviousSession.resumed);

      expect(drafts.clears, 0);
      expect(hasExpired(), isFalse);
    });

    test('другой аккаунт — данные стёрты, запись снята', () async {
      await expire('anna@mail.ru');

      expect(await service.settle('oleg@mail.ru'), PreviousSession.reset);

      expect(drafts.clears, 1);
      expect(hasExpired(), isFalse);
      expect(account(), 'oleg@mail.ru');
    });

    test('тот же аккаунт через сутки — данные стёрты', () async {
      await expire('anna@mail.ru');
      clock.value = clock.value.add(const Duration(hours: 24));

      expect(await service.settle('anna@mail.ru'), PreviousSession.reset);
      expect(drafts.clears, 1);
    });

    test('почта истёкшей сессии неизвестна — данные стёрты', () async {
      // Сессия открыта до AG-0031: почту тогда не запоминали.
      await service.markExpired();

      expect(await service.settle('anna@mail.ru'), PreviousSession.reset);
      expect(drafts.clears, 1);
    });

    test('сверка упала — стирание, а не перенос чужого', () async {
      await expire('anna@mail.ru');
      storage.readError = StateError('keychain');

      expect(await service.settle('anna@mail.ru'), PreviousSession.reset);
      expect(drafts.clears, 1);
    });

    test('одна чистка упала — остальные всё равно стираются', () async {
      service = SessionAccountServiceImpl(
        storage: storage,
        localData: [_FailingReset(), drafts],
        clock: clock,
        logger: logger,
      );
      await expire('anna@mail.ru');

      expect(await service.settle('oleg@mail.ru'), PreviousSession.reset);
      expect(drafts.clears, 1);
      verify(() => logger.error(any(), any(), message: any(named: 'message')))
          .called(1);
    });
  });

  group('markExpired', () {
    test(
      'запоминает почту аккаунта и время, почта — для подстановки',
      () async {
        await service.settle('anna@mail.ru');

        expect(await service.markExpired(), 'anna@mail.ru');
        expect(
          await service.pendingExpired(),
          ExpiredSession(email: 'anna@mail.ru', expiredAt: clock.value),
        );
      },
    );
  });

  group('pendingExpired', () {
    test('записи нет — null, данные целы', () async {
      expect(await service.pendingExpired(), isNull);
      expect(drafts.clears, 0);
    });

    test('меньше суток — запись, данные целы', () async {
      await expire('anna@mail.ru');

      expect(await service.pendingExpired(), isNotNull);
      expect(drafts.clears, 0);
    });

    test('сутки и больше — данные стёрты, ждать некого', () async {
      await expire('anna@mail.ru');
      clock.value = clock.value.add(const Duration(days: 2));

      expect(await service.pendingExpired(), isNull);
      expect(drafts.clears, 1);
      expect(hasExpired(), isFalse);
    });

    test('битая запись — стирание', () async {
      storage.values[TokensStorageKey.expiredSession.key] = '{broken';

      expect(await service.pendingExpired(), isNull);
      expect(drafts.clears, 1);
    });
  });
  group('currentEmail', () {
    test('почта сессии', () async {
      await service.settle('anna@mail.ru');

      expect(await service.currentEmail(), 'anna@mail.ru');
    });

    test('хранилище упало — null, без исключения', () async {
      storage.readError = StateError('keychain');

      expect(await service.currentEmail(), isNull);
    });
  });

  group('forget', () {
    test('почта и истёкшая сессия стёрты, данные фич не тронуты', () async {
      await expire('anna@mail.ru');

      await service.forget();

      expect(account(), isNull);
      expect(hasExpired(), isFalse);
      expect(drafts.clears, 0);
    });

    test('после забвения вход — новый аккаунт без стирания', () async {
      await service.settle('anna@mail.ru');
      await service.forget();

      expect(await service.settle('anna@mail.ru'), PreviousSession.none);
      expect(drafts.clears, 0);
    });
  });
}
