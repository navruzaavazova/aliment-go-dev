import 'dart:convert';

import 'package:common_base/services.dart';
import 'package:common_base/storage.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intake/data/repository/intake_draft_repository_impl.dart';
import 'package:intake/data/storage/intake_storage_key.dart';
import 'package:intake/domain/entities/field_value.dart';
import 'package:intake/domain/entities/intake_draft.dart';
import 'package:intake/domain/entities/intake_step.dart';
import 'package:intake/domain/entities/parties_draft.dart';
import 'package:mocktail/mocktail.dart';

class _MockSecureStorage extends Mock implements SecureStorage {}

class _MockLocalStorage extends Mock implements LocalStorage {}

class _MockLogger extends Mock implements Logger {}

/// Метка установки — предсказуемая: проверяем, что записали именно её.
class _StubUuid implements UuidGenerator {
  const _StubUuid(this.value);

  final String value;

  @override
  String v4() => value;
}

void main() {
  late _MockSecureStorage secureStorage;
  late _MockLocalStorage localStorage;
  late _MockLogger logger;
  late IntakeDraftRepositoryImpl repository;

  const draft = IntakeDraft(
    step: IntakeStep.children,
    hasPendingChanges: true,
    parties: PartiesDraft(
      creditorFullName: 'Иванова Анна Петровна',
      debtorAddressActual: FieldUnknown(),
    ),
  );

  setUpAll(() {
    registerFallbackValue(IntakeStorageKey.draft);
    registerFallbackValue(StackTrace.empty);
  });

  setUp(() {
    secureStorage = _MockSecureStorage();
    localStorage = _MockLocalStorage();
    logger = _MockLogger();
    repository = IntakeDraftRepositoryImpl(
      secureStorage: secureStorage,
      localStorage: localStorage,
      uuid: const _StubUuid('install-new'),
      logger: logger,
    );

    when(() => secureStorage.setValue(any(), any())).thenAnswer((_) async {});
    when(() => secureStorage.deleteValue(any())).thenAnswer((_) async {});
    when(() => localStorage.setString(any(), any())).thenAnswer((_) async {});
    when(() => localStorage.remove(any())).thenAnswer((_) async {});
  });

  /// То, что записал бы `save` при метке установки [install].
  String stored(IntakeDraft value, String install) =>
      jsonEncode({'install': install, 'draft': value.toJson()});

  group('read', () {
    test('пустое хранилище — черновика нет', () async {
      when(() => secureStorage.getValue(IntakeStorageKey.draft))
          .thenAnswer((_) async => null);
      when(() => localStorage.getString(IntakeStorageKey.draftInstall))
          .thenReturn('install-1');

      expect(await repository.read(), isNull);
    });

    test('черновик той же установки читается целиком', () async {
      when(() => secureStorage.getValue(IntakeStorageKey.draft))
          .thenAnswer((_) async => stored(draft, 'install-1'));
      when(() => localStorage.getString(IntakeStorageKey.draftInstall))
          .thenReturn('install-1');

      final restored = await repository.read();

      expect(restored, draft);
      expect(restored?.step, IntakeStep.children);
      expect(
        restored?.parties.debtorAddressActual,
        const FieldUnknown<String>(),
      );
    });

    test('черновик прошлой установки стирается и не отдаётся', () async {
      when(() => secureStorage.getValue(IntakeStorageKey.draft))
          .thenAnswer((_) async => stored(draft, 'install-1'));
      when(() => localStorage.getString(IntakeStorageKey.draftInstall))
          .thenReturn(null);

      expect(await repository.read(), isNull);
      verify(() => secureStorage.deleteValue(IntakeStorageKey.draft)).called(1);
    });

    test('чужая метка установки — тоже не наш черновик', () async {
      when(() => secureStorage.getValue(IntakeStorageKey.draft))
          .thenAnswer((_) async => stored(draft, 'install-1'));
      when(() => localStorage.getString(IntakeStorageKey.draftInstall))
          .thenReturn('install-2');

      expect(await repository.read(), isNull);
      verify(() => secureStorage.deleteValue(IntakeStorageKey.draft)).called(1);
    });

    test('битый JSON — пустой черновик, а не исключение', () async {
      when(() => secureStorage.getValue(IntakeStorageKey.draft))
          .thenAnswer((_) async => '{полтора черновика');
      when(() => localStorage.getString(IntakeStorageKey.draftInstall))
          .thenReturn('install-1');

      expect(await repository.read(), isNull);
      verify(() => secureStorage.deleteValue(IntakeStorageKey.draft)).called(1);
    });

    test('хранилище не открылось — null, но данные не трогаем', () async {
      when(() => secureStorage.getValue(IntakeStorageKey.draft))
          .thenThrow(Exception('keychain locked'));

      expect(await repository.read(), isNull);
      verifyNever(() => secureStorage.deleteValue(any()));
    });
  });

  group('save', () {
    test('первая запись заводит метку установки', () async {
      when(() => localStorage.getString(IntakeStorageKey.draftInstall))
          .thenReturn(null);

      await repository.save(draft);

      final mark =
          verify(
                () => localStorage.setString(
                  IntakeStorageKey.draftInstall,
                  captureAny(),
                ),
              ).captured.single
              as String;
      final written =
          verify(
                () => secureStorage.setValue(
                  IntakeStorageKey.draft,
                  captureAny(),
                ),
              ).captured.single
              as String;

      expect(mark, 'install-new');
      expect(written, stored(draft, mark));
    });

    test(
      'черновик переживает перезапуск — round trip через хранилище',
      () async {
        when(() => localStorage.getString(IntakeStorageKey.draftInstall))
            .thenReturn('install-1');

        await repository.save(draft);

        final written =
            verify(
                  () => secureStorage.setValue(
                    IntakeStorageKey.draft,
                    captureAny(),
                  ),
                ).captured.single
                as String;

        when(() => secureStorage.getValue(IntakeStorageKey.draft))
            .thenAnswer((_) async => written);

        expect(await repository.read(), draft);
      },
    );
  });

  test('clear стирает и черновик, и метку', () async {
    await repository.clear();

    verify(() => secureStorage.deleteValue(IntakeStorageKey.draft)).called(1);
    verify(() => localStorage.remove(IntakeStorageKey.draftInstall)).called(1);
  });
}
