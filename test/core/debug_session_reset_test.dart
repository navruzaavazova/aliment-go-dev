import 'package:alimentgo/core/debug_session_reset.dart';
import 'package:auth/auth.dart';
import 'package:common_base/services.dart';
import 'package:common_base/storage.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:debug_service/debug_service.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockAuthReset extends Mock implements AuthLocalReset {}

class _MockRestarter extends Mock implements AppRestarter {}

class _MockLogger extends Mock implements Logger {}

/// Участник чистки локальных данных фич — здесь это черновик анкеты.
class _SpyLocalData implements LocalDataReset {
  bool cleared = false;

  @override
  Future<void> clear() async => cleared = true;
}

void main() {
  late _MockAuthReset authReset;
  late _MockRestarter restarter;
  late _MockLogger logger;
  late _SpyLocalData localData;
  late DebugSessionReset reset;

  setUpAll(() => registerFallbackValue(StackTrace.empty));

  setUp(() {
    authReset = _MockAuthReset();
    restarter = _MockRestarter();
    logger = _MockLogger();
    localData = _SpyLocalData();
    reset = DebugSessionReset(
      authReset: authReset,
      localData: [localData],
      restarter: restarter,
      logger: logger,
    );
    when(authReset.reset).thenAnswer((_) async {});
    when(restarter.restart).thenAnswer((_) async {});
  });

  test(
    'стирает согласие и черновики, потом рестарт — он чистит токены',
    () async {
      await reset();

      verifyInOrder(<void Function()>[authReset.reset, restarter.restart]);
      // Черновик анкеты — тоже локальные данные фичи (AG-0009).
      expect(localData.cleared, isTrue);
    },
  );

  test('упавший участник не мешает стереть остальных', () async {
    when(authReset.reset).thenThrow(PlatformException(code: 'keychain'));

    await reset();

    expect(localData.cleared, isTrue);
    verify(restarter.restart).called(1);
  });

  test('стереть не вышло — рестарт всё равно, причина в логе', () async {
    when(authReset.reset).thenThrow(PlatformException(code: 'keychain'));

    await reset();

    verify(restarter.restart).called(1);
    verify(() => logger.error(any(), any(), message: any(named: 'message')))
        .called(1);
  });

  test('ключи хранилищ — те же, что пишет модуль auth', () async {
    // Сброс собирается в корне из хранилищ приложения: проверяем, что он
    // действительно стирает согласие, которое записал экран.
    final local = _MapLocalStorage();
    await local.setString(const _Key('auth_consent_version'), '1');
    await local.setString(
      const _Key('auth_consent_accepted_at'),
      '2026-09-20T12:00:00.000Z',
    );

    await AuthLocalReset(
      localStorage: local,
      secureStorage: _NoopSecureStorage(),
    ).reset();

    expect(local.values, isEmpty);
  });
}

class _Key implements StorageKey {
  const _Key(this.key);

  @override
  final String key;
}

class _MapLocalStorage implements LocalStorage {
  final Map<String, Object> values = <String, Object>{};

  @override
  bool? getBool(StorageKey key) => values[key.key] as bool?;

  @override
  Future<void> setBool(StorageKey key, bool value) async =>
      values[key.key] = value;

  @override
  String? getString(StorageKey key) => values[key.key] as String?;

  @override
  Future<void> setString(StorageKey key, String value) async =>
      values[key.key] = value;

  @override
  Future<void> remove(StorageKey key) async => values.remove(key.key);
}

class _NoopSecureStorage implements SecureStorage {
  @override
  Future<String?> getValue(StorageKey key) async => null;

  @override
  Future<void> setValue(StorageKey key, String value) async {}

  @override
  Future<void> deleteValue(StorageKey key) async {}
}
