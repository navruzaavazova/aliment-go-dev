import 'package:common_base/services.dart';
import 'package:common_base/storage.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intake/data/service/intake_local_reset.dart';
import 'package:intake/data/storage/intake_storage_key.dart';
import 'package:mocktail/mocktail.dart';

class _MockSecureStorage extends Mock implements SecureStorage {}

class _MockLocalStorage extends Mock implements LocalStorage {}

class _MockLogger extends Mock implements Logger {}

class _MockUuid extends Mock implements UuidGenerator {}

void main() {
  setUpAll(() => registerFallbackValue(IntakeStorageKey.draft));

  test('стирает и черновик, и метку установки', () async {
    final secureStorage = _MockSecureStorage();
    final localStorage = _MockLocalStorage();

    when(() => secureStorage.deleteValue(any())).thenAnswer((_) async {});
    when(() => localStorage.remove(any())).thenAnswer((_) async {});

    await IntakeLocalReset(
      secureStorage: secureStorage,
      localStorage: localStorage,
      uuid: _MockUuid(),
      logger: _MockLogger(),
    ).clear();

    verify(() => secureStorage.deleteValue(IntakeStorageKey.draft)).called(1);
    verify(() => localStorage.remove(IntakeStorageKey.draftInstall)).called(1);
  });
}
