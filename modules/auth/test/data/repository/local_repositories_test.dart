import 'package:auth/data/repository/consent_repository_impl.dart';
import 'package:auth/data/repository/registration_draft_repository_impl.dart';
import 'package:auth/data/storage/auth_storage_key.dart';
import 'package:auth/domain/entities/consent.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fake_storages.dart';
import '../../support/fixtures.dart';

void main() {
  group('ConsentRepositoryImpl', () {
    late FakeLocalStorage storage;
    late ConsentRepositoryImpl repository;

    setUp(() {
      storage = FakeLocalStorage();
      repository = ConsentRepositoryImpl(storage: storage);
    });

    test('записанное читается обратно: версия и дата', () async {
      final consent = Consent(
        version: currentDisclaimerVersion,
        acceptedAt: DateTime.utc(2026, 9, 20, 12, 30),
      );

      await repository.accept(consent);

      expect(await repository.read(), consent);
    });

    test('дата — ISO 8601 в UTC', () async {
      await repository.accept(
        Consent(version: 1, acceptedAt: DateTime.utc(2026, 9, 20, 12, 30)),
      );

      expect(
        storage.values[AuthStorageKey.consentAcceptedAt.key],
        '2026-09-20T12:30:00.000Z',
      );
    });

    test('ничего не записано — согласия нет', () async {
      expect(await repository.read(), isNull);
    });

    test('оборванная запись (нет версии) — согласия нет', () async {
      storage.values[AuthStorageKey.consentAcceptedAt.key] =
          '2026-09-20T12:30:00.000Z';

      expect(await repository.read(), isNull);
    });

    test('битые значения — согласия нет, а не падение', () async {
      storage.values[AuthStorageKey.consentVersion.key] = 'один';
      storage.values[AuthStorageKey.consentAcceptedAt.key] = 'вчера';

      expect(await repository.read(), isNull);
    });

    test('clear убирает оба ключа', () async {
      await repository.accept(
        Consent(version: 1, acceptedAt: DateTime.utc(2026)),
      );

      await repository.clear();

      expect(storage.values, isEmpty);
    });
  });

  group('RegistrationDraftRepositoryImpl', () {
    late FakeSecureStorage storage;
    late RegistrationDraftRepositoryImpl repository;

    setUp(() {
      storage = FakeSecureStorage();
      repository = RegistrationDraftRepositoryImpl(storage: storage);
    });

    test('почта — в secure storage и читается обратно', () async {
      await repository.saveEmail(testEmail);

      expect(
        storage.values[AuthStorageKey.registrationEmail.key],
        'm.ivanova@mail.ru',
      );
      expect(await repository.readEmail(), testEmail);
    });

    test('черновика нет — null', () async {
      expect(await repository.readEmail(), isNull);
    });

    test('нераспознаваемое значение — черновика нет', () async {
      storage.values[AuthStorageKey.registrationEmail.key] = 'не почта';

      expect(await repository.readEmail(), isNull);
    });

    test('clear убирает черновик', () async {
      await repository.saveEmail(testEmail);

      await repository.clear();

      expect(await repository.readEmail(), isNull);
    });
  });
}
