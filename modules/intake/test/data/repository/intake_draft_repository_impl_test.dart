import 'dart:convert';

import 'package:case_data/case_data.dart';
import 'package:common_base/storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intake/data/repository/intake_draft_repository_impl.dart';
import 'package:intake/data/storage/intake_storage_key.dart';
import 'package:intake/domain/entities/field_value.dart';
import 'package:intake/domain/entities/intake_draft.dart';
import 'package:intake/domain/entities/intake_step.dart';
import 'package:intake/domain/entities/parties_draft.dart';
import 'package:intake/domain/failures/intake_failure.dart';
import 'package:mocktail/mocktail.dart';

import '../../support/memory_storage.dart';

class _MockSecureStorage extends Mock implements SecureStorage {}

void main() {
  late MemorySecureStorage secureStorage;
  late MemoryLocalStorage localStorage;
  late IntakeDraftRepositoryImpl repository;

  const draft = IntakeDraft(
    step: IntakeStep.children,
    completedSteps: {IntakeStep.parties},
    parties: PartiesDraft(
      creditorFullName: 'Иванова Анна Петровна',
      debtorAddressActual: FieldUnknown(),
    ),
  );

  setUpAll(() => registerFallbackValue(IntakeStorageKey.draft));

  setUp(() {
    secureStorage = MemorySecureStorage();
    localStorage = MemoryLocalStorage();
    repository = IntakeDraftRepositoryImpl(
      secureStorage: secureStorage,
      localStorage: localStorage,
      uuid: SequentialUuid(),
      logger: MockLogger(),
    );
  });

  group('read', () {
    test('пустое хранилище — черновика нет', () async {
      expect(await repository.read(), isNull);
      expect(await repository.readForSync(), isNull);
    });

    test(
      'черновик переживает перезапуск — round trip через хранилище',
      () async {
        await repository.save(draft);

        final restored = await repository.read();

        expect(restored, draft);
        expect(
          restored?.parties.debtorAddressActual,
          const FieldUnknown<String>(),
        );
      },
    );

    test('черновик прошлой установки стирается и не отдаётся', () async {
      await repository.save(draft);
      // Переустановка: SharedPreferences пусты, keychain — нет.
      localStorage.values.clear();

      expect(await repository.read(), isNull);
      expect(secureStorage.values, isEmpty);
    });

    test('чужая метка установки — тоже не наш черновик', () async {
      await repository.save(draft);
      await localStorage.setString(IntakeStorageKey.draftInstall, 'другая');

      expect(await repository.read(), isNull);
      expect(secureStorage.values, isEmpty);
    });

    test('битый JSON — пустой черновик, а не исключение', () async {
      await repository.save(draft);
      secureStorage.values[IntakeStorageKey.draft.key] = '{полтора черновика';

      expect(await repository.read(), isNull);
      expect(secureStorage.values, isEmpty);
    });

    test('хранилище не открылось — null, но данные не трогаем', () async {
      final locked = _MockSecureStorage();
      when(() => locked.getValue(any())).thenThrow(Exception('keychain'));
      final lockedRepository = IntakeDraftRepositoryImpl(
        secureStorage: locked,
        localStorage: localStorage,
        uuid: SequentialUuid(),
        logger: MockLogger(),
      );

      expect(await lockedRepository.read(), isNull);
      verifyNever(() => locked.deleteValue(any()));
    });
  });

  group('save — состояние отправки принадлежит хранилищу (D45)', () {
    test(
      'первое сохранение: метка установки, ключ идемпотентности, ревизия 1',
      () async {
        await repository.save(draft);

        final (_, sync) = (await repository.readForSync())!;

        expect(
          localStorage.values[IntakeStorageKey.draftInstall.key],
          'uuid-1',
        );
        expect(sync.idempotencyKey, 'uuid-2');
        expect(sync.caseId, isNull);
        expect(sync.hasPendingChanges, isTrue);
        expect(sync.revision, 1);
      },
    );

    test(
      'следующее сохранение не теряет case_id и ключ, ревизия растёт',
      () async {
        await repository.save(draft);
        await repository.markSent(
          idempotencyKey: 'uuid-2',
          revision: 1,
          sentCase: CaseRef(id: 'case-1', title: 'Дело о взыскании алиментов'),
        );

        // Экран отдаёт свою копию черновика — про case_id она не знает.
        await repository.save(draft.copyWith(step: IntakeStep.writ));

        final (_, sync) = (await repository.readForSync())!;

        expect(sync.caseId, 'case-1');
        expect(sync.idempotencyKey, 'uuid-2');
        expect(sync.revision, 2);
        expect(sync.hasPendingChanges, isTrue);
      },
    );

    test('пройденные шаги копятся: устаревшая копия их не сужает', () async {
      await repository.save(
        draft.copyWith(
          completedSteps: {IntakeStep.parties, IntakeStep.children},
        ),
      );
      await repository.save(draft.copyWith(completedSteps: {IntakeStep.writ}));

      expect((await repository.read())?.completedSteps, {
        IntakeStep.parties,
        IntakeStep.children,
        IntakeStep.writ,
      });
    });

    test('смена статуса: набор пишется как есть — сужается (D73)', () async {
      await repository.save(
        draft.copyWith(completedSteps: {IntakeStep.status, IntakeStep.debtor}),
      );
      await repository.save(
        draft.copyWith(completedSteps: {IntakeStep.status}),
        replaceCompletedSteps: true,
      );

      expect((await repository.read())?.completedSteps, {IntakeStep.status});
    });
  });

  group('markSent', () {
    test('та же ревизия — флаг «не отправлено» снят', () async {
      await repository.save(draft);
      await repository.markSent(
        idempotencyKey: 'uuid-2',
        revision: 1,
        sentCase: CaseRef(id: 'case-1', title: 'Дело о взыскании алиментов'),
      );

      final (_, sync) = (await repository.readForSync())!;

      expect(sync.caseId, 'case-1');
      expect(sync.caseTitle, 'Дело о взыскании алиментов');
      expect(sync.hasPendingChanges, isFalse);
    });

    test('конверт без имени дела (до AG-0011) читается — имени нет', () async {
      await repository.save(draft);
      await repository.markSent(
        idempotencyKey: 'uuid-2',
        revision: 1,
        sentCase: CaseRef(id: 'case-1', title: 'Дело о взыскании алиментов'),
      );
      final key = IntakeStorageKey.draft.key;
      final json =
          jsonDecode(secureStorage.values[key]!) as Map<String, dynamic>;
      (json['sync'] as Map<String, dynamic>).remove('case_title');
      secureStorage.values[key] = jsonEncode(json);

      final (_, sync) = (await repository.readForSync())!;

      expect(sync.caseId, 'case-1');
      expect(sync.caseTitle, isNull);
    });

    test('медленный ответ не объявляет отправленным свежий шаг', () async {
      await repository.save(draft);
      // Пока летел запрос с ревизией 1, сохранили следующий шаг.
      await repository.save(draft.copyWith(step: IntakeStep.writ));
      await repository.markSent(
        idempotencyKey: 'uuid-2',
        revision: 1,
        sentCase: CaseRef(id: 'case-1', title: 'Дело о взыскании алиментов'),
      );

      final (stored, sync) = (await repository.readForSync())!;

      expect(stored.step, IntakeStep.writ);
      expect(sync.caseId, 'case-1');
      expect(sync.hasPendingChanges, isTrue);
    });

    test('стёртый черновик ответ сервера не воскрешает', () async {
      await repository.save(draft);
      await repository.clear();
      await repository.markSent(
        idempotencyKey: 'uuid-2',
        revision: 1,
        sentCase: CaseRef(id: 'case-1', title: 'Дело о взыскании алиментов'),
      );

      expect(secureStorage.values, isEmpty);
      expect(await repository.read(), isNull);
    });
  });

  group('Ревью, итерация 1', () {
    test(
      'ответ старого черновика не пишется в новый, даже при той же ревизии',
      () async {
        await repository.save(draft);
        final (_, oldSync) = (await repository.readForSync())!;

        // Выход из аккаунта, пока летел запрос, — и новая анкета с ревизией 1.
        await repository.clear();
        await repository.save(draft);
        await repository.markSent(
          idempotencyKey: oldSync.idempotencyKey,
          revision: oldSync.revision,
          sentCase: CaseRef(
            id: 'case-old',
            title: 'Дело о взыскании алиментов',
          ),
        );

        final (_, sync) = (await repository.readForSync())!;

        expect(sync.revision, oldSync.revision);
        expect(sync.caseId, isNull);
        expect(sync.hasPendingChanges, isTrue);
      },
    );

    test('неприменённый повтор POST: case_id записан, флаг остаётся', () async {
      await repository.save(draft);
      await repository.markSent(
        idempotencyKey: 'uuid-2',
        revision: 1,
        sentCase: CaseRef(id: 'case-1', title: 'Дело о взыскании алиментов'),
        applied: false,
      );

      final (_, sync) = (await repository.readForSync())!;

      expect(sync.caseId, 'case-1');
      expect(sync.hasPendingChanges, isTrue);
    });

    test('признак «POST уходил» ставится и переживает сохранения', () async {
      await repository.save(draft);
      await repository.markCreateSent(idempotencyKey: 'uuid-2');
      await repository.save(draft.copyWith(step: IntakeStep.writ));

      final (_, sync) = (await repository.readForSync())!;

      expect(sync.createSent, isTrue);
    });

    test('хранилище не открылось — save падает и ничего не пишет', () async {
      final locked = _MockSecureStorage();
      when(() => locked.getValue(any())).thenThrow(Exception('keychain'));
      final lockedRepository = IntakeDraftRepositoryImpl(
        secureStorage: locked,
        localStorage: localStorage,
        uuid: SequentialUuid(),
        logger: MockLogger(),
      );

      await expectLater(
        lockedRepository.save(draft),
        throwsA(isA<IntakeDraftNotSavedFailure>()),
      );
      verifyNever(() => locked.setValue(any(), any()));
    });

    test(
      'хранилище не приняло запись — тоже IntakeDraftNotSavedFailure',
      () async {
        final readOnly = _MockSecureStorage();
        when(() => readOnly.getValue(any())).thenAnswer((_) async => null);
        when(() => readOnly.setValue(any(), any()))
            .thenThrow(Exception('disk full'));
        final readOnlyRepository = IntakeDraftRepositoryImpl(
          secureStorage: readOnly,
          localStorage: localStorage,
          uuid: SequentialUuid(),
          logger: MockLogger(),
        );

        await expectLater(
          readOnlyRepository.save(draft),
          throwsA(isA<IntakeDraftNotSavedFailure>()),
        );
      },
    );
  });

  test(
    'записи идут по одной: параллельные сохранения не теряют друг друга',
    () async {
      await Future.wait([
        repository.save(draft),
        repository.save(draft.copyWith(completedSteps: {IntakeStep.children})),
        repository.save(draft.copyWith(completedSteps: {IntakeStep.writ})),
      ]);

      final (stored, sync) = (await repository.readForSync())!;

      expect(sync.revision, 3);
      expect(stored.completedSteps, {
        IntakeStep.parties,
        IntakeStep.children,
        IntakeStep.writ,
      });
    },
  );

  test('clear стирает и черновик, и метку', () async {
    await repository.save(draft);
    await repository.clear();

    expect(secureStorage.values, isEmpty);
    expect(localStorage.values, isEmpty);
  });

  test('конверт в хранилище — install, draft, sync', () async {
    await repository.save(draft);

    final json = jsonDecode(
      secureStorage.values[IntakeStorageKey.draft.key]!,
    ) as Map<String, dynamic>;

    expect(json.keys, ['install', 'draft', 'sync']);
    expect((json['draft'] as Map).containsKey('case_id'), isFalse);
  });
}
