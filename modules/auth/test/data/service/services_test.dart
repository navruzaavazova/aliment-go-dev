import 'package:auth/data/repository/consent_repository_impl.dart';
import 'package:auth/data/service/auth_links_impl.dart';
import 'package:auth/data/service/auth_local_reset.dart';
import 'package:auth/data/service/registration_draft_local_reset.dart';
import 'package:auth/data/service/system_clock.dart';
import 'package:auth/data/storage/auth_storage_key.dart';
import 'package:auth/domain/entities/consent.dart';
import 'package:common_base/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../support/fake_storages.dart';
import '../../support/fixtures.dart';

class _MockUrlLauncher extends Mock implements AppUrlLauncher {}

void main() {
  group('AuthLinksImpl', () {
    test('политика — адрес из конфига, внешним приложением', () async {
      final launcher = _MockUrlLauncher();
      when(() => launcher.open(any())).thenAnswer((_) async => true);

      await AuthLinksImpl(
        launcher: launcher,
        config: testConfig,
      ).openPrivacyPolicy();

      verify(() => launcher.open('https://alimentgo.example/privacy'))
          .called(1);
    });
  });

  group('AuthLocalReset', () {
    test('чистит согласие и черновик, чужие ключи не трогает', () async {
      final local = FakeLocalStorage();
      final secure = FakeSecureStorage();
      await ConsentRepositoryImpl(storage: local)
          .accept(Consent(version: 1, acceptedAt: DateTime.utc(2026)));
      secure.values[AuthStorageKey.registrationEmail.key] = 'm@mail.ru';
      secure.values['auth_access_token'] = 'access';

      await AuthLocalReset(localStorage: local, secureStorage: secure).reset();

      expect(local.values, isEmpty);
      expect(secure.values, <String, String>{'auth_access_token': 'access'});
    });
  });

  group('RegistrationDraftLocalReset', () {
    test('стирает только почту черновика, согласие и токены целы', () async {
      final local = FakeLocalStorage();
      final secure = FakeSecureStorage();
      await ConsentRepositoryImpl(storage: local)
          .accept(Consent(version: 1, acceptedAt: DateTime.utc(2026)));
      secure.values[AuthStorageKey.registrationEmail.key] = 'm@mail.ru';
      secure.values['auth_access_token'] = 'access';

      await RegistrationDraftLocalReset(secureStorage: secure).clear();

      expect(local.values, isNotEmpty);
      expect(secure.values, <String, String>{'auth_access_token': 'access'});
    });
  });

  group('SystemClock', () {
    test('время — системное', () {
      final before = DateTime.now();
      final now = const SystemClock().now();

      expect(now.isBefore(before), isFalse);
    });
  });
}
