import 'dart:async';
import 'dart:convert';

import 'package:alimony_core/alimony_core.dart';
import 'package:case_data/case_data.dart';
import 'package:common_base/storage.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intake/data/repository/intake_draft_repository_impl.dart';
import 'package:intake/data/service/intake_sync_service_impl.dart';
import 'package:intake/data/storage/intake_storage_key.dart';
import 'package:intake/domain/entities/enforcement_draft.dart';
import 'package:intake/domain/entities/intake_draft.dart';
import 'package:intake/domain/entities/intake_step.dart';
import 'package:intake/domain/entities/intake_sync_state.dart';
import 'package:intake/domain/entities/parties_draft.dart';
import 'package:intake/domain/entities/sync_outcome.dart';
import 'package:intake/domain/entities/writ_draft.dart';
import 'package:intake/domain/repository_interfaces/intake_draft_repository.dart';
import 'package:mocktail/mocktail.dart';
import 'package:network/network.dart';
import 'package:tokens/tokens.dart';

import '../../support/memory_storage.dart';

class _MockCaseRepository extends Mock implements CaseRepository {}

class _MockTokensService extends Mock implements TokensService {}

class _MockCaseVisitService extends Mock implements CaseVisitService {}

/// Настоящий репозиторий, у которого не записывается признак «POST уходит».
class _CreateMarkFailingRepository implements IntakeDraftRepository {
  _CreateMarkFailingRepository(this._inner);

  final IntakeDraftRepository _inner;

  @override
  Future<IntakeDraft?> read() => _inner.read();

  @override
  Future<(IntakeDraft, IntakeSyncState)?> readForSync({bool strict = false}) =>
      _inner.readForSync(strict: strict);

  @override
  Future<void> save(IntakeDraft draft, {bool replaceCompletedSteps = false}) =>
      _inner.save(draft, replaceCompletedSteps: replaceCompletedSteps);

  @override
  Future<void> markCreateSent({required String idempotencyKey}) async =>
      throw Exception('keychain');

  @override
  Future<void> markStartedAsGuest({required String idempotencyKey}) async =>
      throw Exception('keychain');

  @override
  Future<void> markSent({
    required String idempotencyKey,
    required int revision,
    required CaseRef sentCase,
    bool applied = true,
  }) => _inner.markSent(
    idempotencyKey: idempotencyKey,
    revision: revision,
    sentCase: sentCase,
    applied: applied,
  );

  @override
  Future<void> clear() => _inner.clear();
}

/// Хранилище, которое не открывается на чтение (keychain недоступен).
class _UnreadableSecureStorage extends MemorySecureStorage {
  @override
  Future<String?> getValue(StorageKey key) async =>
      throw Exception('keychain locked');
}

void main() {
  late _MockCaseRepository caseRepository;
  late _MockTokensService tokensService;
  late _MockCaseVisitService visitService;
  late IntakeDraftRepositoryImpl draftRepository;
  late MemorySecureStorage secureStorage;
  late MockLogger logger;
  late IntakeSyncServiceImpl service;

  const caseId = '0aa00009-0000-4000-8000-000000000001';
  const caseTitle = 'Дело о взыскании алиментов';
  const draft = IntakeDraft(
    completedSteps: {IntakeStep.parties},
    parties: PartiesDraft(creditorFullName: 'Иванова Анна Петровна'),
  );

  Case caseWith(String id) => Case(
    id: id,
    title: caseTitle,
    status: CaseStatus.draft,
    planStatus: PlanStatus.none,
    createdAt: DateTime.parse('2026-01-01T00:00:00Z'),
    updatedAt: DateTime.parse('2026-01-02T00:00:00Z'),
    facts: const Facts(),
  );

  ServerFailure<ServerError> serverFailure(int statusCode, [String? code]) =>
      ServerFailure<ServerError>(
        statusCode: statusCode,
        model: ServerError(code: code, message: code ?? 'Not Found'),
      );

  When<Future<Case>> whenCreate() => when(
    () => caseRepository.createCase(
      any(),
      idempotencyKey: any(named: 'idempotencyKey'),
    ),
  );

  When<Future<Case>> whenPatch() => when(
    () => caseRepository.patchFacts(
      caseId: any(named: 'caseId'),
      patch: any(named: 'patch'),
    ),
  );

  setUpAll(() {
    registerFallbackValue(const FactsPatch.empty());
    registerFallbackValue(StackTrace.empty);
  });

  setUp(() {
    caseRepository = _MockCaseRepository();
    tokensService = _MockTokensService();
    when(tokensService.hasLiveSession).thenAnswer((_) async => true);
    visitService = _MockCaseVisitService();
    when(() => visitService.markTransferred(any())).thenAnswer((_) async {});
    secureStorage = MemorySecureStorage();
    logger = MockLogger();
    draftRepository = IntakeDraftRepositoryImpl(
      secureStorage: secureStorage,
      localStorage: MemoryLocalStorage(),
      uuid: SequentialUuid(),
      logger: logger,
    );
    service = IntakeSyncServiceImpl(
      caseRepository: caseRepository,
      draftRepository: draftRepository,
      tokensService: tokensService,
      visitService: visitService,
      logger: logger,
    );
  });

  tearDown(() => service.dispose());

  group('Одна отправка за раз', () {
    test('два шага подряд без ответа — один POST, следом PATCH', () async {
      final created = Completer<Case>();
      whenCreate().thenAnswer((_) => created.future);
      whenPatch().thenAnswer((_) async => caseWith(caseId));

      // Шаг 1: сохранили и отправили — ответа ещё нет.
      await draftRepository.save(draft);
      final first = service.sync();
      await pumpEventQueue();

      // Шаг 2: экран отдаёт черновик без case_id — он его и не знает.
      await draftRepository.save(
        draft.copyWith(completedSteps: {IntakeStep.children}),
      );
      final second = service.sync();

      created.complete(caseWith(caseId));

      expect(await first, const SyncSynced(caseId, caseTitle: caseTitle));
      expect(await second, const SyncSynced(caseId, caseTitle: caseTitle));
      verify(
        () => caseRepository.createCase(
          any(),
          idempotencyKey: any(named: 'idempotencyKey'),
        ),
      ).called(1);
      verify(
        () => caseRepository.patchFacts(
          caseId: caseId,
          patch: any(named: 'patch'),
        ),
      ).called(1);

      final (_, sync) = (await draftRepository.readForSync())!;
      expect(sync.caseId, caseId);
      expect(sync.hasPendingChanges, isFalse);
    });

    test('медленный ответ не затирает свежий черновик', () async {
      final created = Completer<Case>();
      whenCreate().thenAnswer((_) => created.future);

      await draftRepository.save(draft);
      final flight = service.sync();
      await pumpEventQueue();

      // Пока летел POST, сохранили следующий шаг — но отправить не просили.
      await draftRepository.save(draft.copyWith(step: IntakeStep.writ));
      created.complete(caseWith(caseId));
      await flight;

      final (fresh, sync) = (await draftRepository.readForSync())!;
      expect(fresh.step, IntakeStep.writ);
      expect(sync.caseId, caseId);
      // Свежий шаг ещё не ушёл — флаг остаётся.
      expect(sync.hasPendingChanges, isTrue);
    });

    test('отправка после clear черновик не воскрешает', () async {
      final created = Completer<Case>();
      whenCreate().thenAnswer((_) => created.future);

      await draftRepository.save(draft);
      final flight = service.sync();
      await pumpEventQueue();

      // Конец сессии, пока летел запрос.
      await draftRepository.clear();
      created.complete(caseWith(caseId));
      await flight;

      expect(secureStorage.values, isEmpty);
      expect(await draftRepository.read(), isNull);
    });
  });

  group('Создание дела', () {
    test('уходит снимок пройденных шагов и ключ идемпотентности', () async {
      whenCreate().thenAnswer((_) async => caseWith(caseId));

      await draftRepository.save(draft);
      await service.sync();

      final captured = verify(
        () => caseRepository.createCase(
          captureAny(),
          idempotencyKey: captureAny(named: 'idempotencyKey'),
        ),
      ).captured;
      final patch = captured.first as FactsPatch;
      final (_, sync) = (await draftRepository.readForSync())!;

      expect(patch.value['schema_version'], 1);
      expect(
        (patch.value['creditor']! as Map)['full_name'],
        'Иванова Анна Петровна',
      );
      expect(captured.last, sync.idempotencyKey);
    });

    test(
      'ответ потерялся — повтор идёт с тем же ключом, второго дела нет',
      () async {
        whenCreate().thenThrow(const NoConnectionFailure());

        await draftRepository.save(draft);
        expect(await service.sync(), const SyncDeferred());

        whenCreate().thenAnswer((_) async => caseWith(caseId));
        whenPatch().thenAnswer((_) async => caseWith(caseId));
        expect(
          await service.sync(),
          const SyncSynced(caseId, caseTitle: caseTitle),
        );

        final keys = verify(
          () => caseRepository.createCase(
            any(),
            idempotencyKey: captureAny(named: 'idempotencyKey'),
          ),
        ).captured;

        expect(keys, hasLength(2));
        expect(keys.first, keys.last);
      },
    );

    // Сервер отдаёт дело с фактами первого запроса: флаг снимается только
    // после PATCH, который досылает выросший снимок.
    test('повтор POST с выросшим снимком — следом PATCH', () async {
      // Шаг 1: POST ушёл, дело создано, ответ потерян.
      whenCreate().thenThrow(const NoConnectionFailure());
      await draftRepository.save(draft);
      await service.sync();

      // Шаг 2: снимок вырос. Повтор с тем же ключом сервер не применяет.
      await draftRepository.save(
        draft.copyWith(
          completedSteps: {IntakeStep.writ},
          writ: const WritDraft(alimonyKind: AlimonyKind.share, share: '1/4'),
        ),
      );
      whenCreate().thenAnswer((_) async => caseWith(caseId));
      whenPatch().thenAnswer((_) async => caseWith(caseId));

      expect(
        await service.sync(),
        const SyncSynced(caseId, caseTitle: caseTitle),
      );

      final patch =
          verify(
                () => caseRepository.patchFacts(
                  caseId: caseId,
                  patch: captureAny(named: 'patch'),
                ),
              ).captured.single
              as FactsPatch;

      // На сервер дошли поля второго шага.
      expect((patch.value['alimony']! as Map)['share'], '1/4');

      final (_, sync) = (await draftRepository.readForSync())!;
      expect(sync.caseId, caseId);
      expect(sync.hasPendingChanges, isFalse);
    });

    test('дело под аккаунтом — не перенесено (D69)', () async {
      whenCreate().thenAnswer((_) async => caseWith(caseId));
      await draftRepository.save(draft);

      await service.sync();

      verifyNever(() => visitService.markTransferred(any()));
    });

    test('первый удачный POST — без лишнего PATCH', () async {
      whenCreate().thenAnswer((_) async => caseWith(caseId));

      await draftRepository.save(draft);
      await service.sync();

      verifyNever(
        () => caseRepository.patchFacts(
          caseId: any(named: 'caseId'),
          patch: any(named: 'patch'),
        ),
      );
    });

    test('не записалось, что POST уходит, — POST не шлём', () async {
      final failing = _CreateMarkFailingRepository(draftRepository);
      final guarded = IntakeSyncServiceImpl(
        caseRepository: caseRepository,
        draftRepository: failing,
        tokensService: tokensService,
        visitService: visitService,
        logger: logger,
      );
      await draftRepository.save(draft);

      expect(
        await guarded.sync(),
        const SyncDeferred(reason: SyncDeferReason.storage),
      );
      verifyZeroInteractions(caseRepository);
      guarded.dispose();
    });
  });

  group('Отправлять нечего', () {
    test('черновика нет — deferred, в сеть не ходим', () async {
      expect(
        await service.sync(),
        const SyncDeferred(reason: SyncDeferReason.noDraft),
      );
      verifyZeroInteractions(caseRepository);
    });

    test('всё уже ушло — synced по известному делу, в сеть не ходим', () async {
      whenCreate().thenAnswer((_) async => caseWith(caseId));
      await draftRepository.save(draft);
      await service.sync();

      expect(
        await service.sync(),
        const SyncSynced(caseId, caseTitle: caseTitle),
      );
      verify(
        () => caseRepository.createCase(
          any(),
          idempotencyKey: any(named: 'idempotencyKey'),
        ),
      ).called(1);
    });
  });

  group('Ошибки', () {
    Future<void> saveWithCase() async {
      whenCreate().thenAnswer((_) async => caseWith(caseId));
      await draftRepository.save(draft);
      await service.sync();
      await draftRepository.save(draft.copyWith(step: IntakeStep.writ));
    }

    test('нет сети — deferred, черновик остаётся неотправленным', () async {
      whenCreate().thenThrow(const NoConnectionFailure());
      await draftRepository.save(draft);

      expect(await service.sync(), const SyncDeferred());

      final (_, sync) = (await draftRepository.readForSync())!;
      expect(sync.hasPendingChanges, isTrue);
    });

    test('404 case_not_found — дело удалено: черновик стёрт', () async {
      await saveWithCase();
      whenPatch().thenThrow(serverFailure(404, 'case_not_found'));

      final reported = service.outcomes.first;

      expect(await service.sync(), const SyncCaseGone());
      expect(await reported, const SyncCaseGone());
      expect(await draftRepository.read(), isNull);
    });

    test('404 без кода — не удаление дела: deferred, анкета цела', () async {
      await saveWithCase();
      // FastAPI на несуществующий роут: {"detail": "Not Found"}.
      whenPatch().thenThrow(serverFailure(404));

      expect(
        await service.sync(),
        const SyncDeferred(
          reason: SyncDeferReason.server,
          caseId: caseId,
          caseTitle: caseTitle,
        ),
      );
      expect(await draftRepository.read(), isNotNull);
    });

    test('422 анкету не блокирует и черновик не стирает', () async {
      await saveWithCase();
      whenPatch().thenThrow(serverFailure(422, 'validation_error'));

      expect(
        await service.sync(),
        const SyncDeferred(
          reason: SyncDeferReason.server,
          caseId: caseId,
          caseTitle: caseTitle,
        ),
      );
      expect(await draftRepository.read(), isNotNull);

      final (_, sync) = (await draftRepository.readForSync())!;
      expect(sync.hasPendingChanges, isTrue);
      // Наш баг — он должен быть виден в дебаг-ленте.
      verify(() => logger.error(any(), any(), message: any(named: 'message')))
          .called(1);
    });

    test('422 с путями полей (D61) — так же: не блокирует, в ленте', () async {
      await saveWithCase();
      whenPatch().thenThrow(
        FieldValidationFailure(
          fields: const ['alimony.share'],
          fieldMessages: const {},
        ),
      );

      expect(
        await service.sync(),
        const SyncDeferred(
          reason: SyncDeferReason.server,
          caseId: caseId,
          caseTitle: caseTitle,
        ),
      );
      final (_, sync) = (await draftRepository.readForSync())!;
      expect(sync.hasPendingChanges, isTrue);
      verify(() => logger.error(any(), any(), message: any(named: 'message')))
          .called(1);
    });

    test(
      '409 case_archived — deferred(server) с делом, черновик цел (AG-0031)',
      () async {
        await saveWithCase();
        whenPatch().thenThrow(const CaseArchivedFailure());

        final reported = service.outcomes.first;
        const deferred = SyncDeferred(
          reason: SyncDeferReason.server,
          caseId: caseId,
          caseTitle: caseTitle,
        );

        expect(await service.sync(), deferred);
        expect(await reported, deferred);
        expect(await draftRepository.read(), isNotNull);

        final (_, sync) = (await draftRepository.readForSync())!;
        expect(sync.caseId, caseId);
        expect(sync.hasPendingChanges, isTrue);
        verify(
          () => caseRepository.patchFacts(
            caseId: caseId,
            patch: any(named: 'patch'),
          ),
        ).called(1);
        // Не наш баг, а обычный «не ушло» — в ленту info, не error.
        verifyNever(
          () => logger.error(any(), any(), message: any(named: 'message')),
        );
      },
    );
  });

  group('Имя дела (D50)', () {
    test('отправлять нечего — отдаёт сохранённое имя без запроса', () async {
      whenCreate().thenAnswer((_) async => caseWith(caseId));
      await draftRepository.save(draft);
      await service.sync();
      clearInteractions(caseRepository);

      expect(
        await service.sync(),
        const SyncSynced(caseId, caseTitle: caseTitle),
      );
      verifyZeroInteractions(caseRepository);
    });

    test(
      'конверт до AG-0011 без имени — снимок досылается ради title',
      () async {
        await draftRepository.save(draft);
        await draftRepository.markSent(
          idempotencyKey: 'uuid-2',
          revision: 1,
          sentCase: CaseRef(id: caseId, title: caseTitle),
        );
        // Имя стирается, как будто конверт записан до AG-0011.
        final key = secureStorage.values.keys.single;
        final json =
            jsonDecode(secureStorage.values[key]!) as Map<String, dynamic>;
        (json['sync'] as Map<String, dynamic>).remove('case_title');
        secureStorage.values[key] = jsonEncode(json);
        whenPatch().thenAnswer((_) async => caseWith(caseId));

        expect(
          await service.sync(),
          const SyncSynced(caseId, caseTitle: caseTitle),
        );
        verify(
          () => caseRepository.patchFacts(
            caseId: caseId,
            patch: any(named: 'patch'),
          ),
        ).called(1);
        final (_, sync) = (await draftRepository.readForSync())!;
        expect(sync.caseTitle, caseTitle);
      },
    );
  });

  group('Не ушло — причина и известное дело (D50)', () {
    test('дела нет, сервер ответил 500 — причина server, дела нет', () async {
      whenCreate().thenThrow(const NetworkInfraFailure(statusCode: 500));
      await draftRepository.save(draft);

      expect(
        await service.sync(),
        const SyncDeferred(reason: SyncDeferReason.server),
      );
    });

    test('дело есть, нет сети — deferred с делом и его именем', () async {
      whenCreate().thenAnswer((_) async => caseWith(caseId));
      await draftRepository.save(draft);
      await service.sync();
      await draftRepository.save(draft.copyWith(step: IntakeStep.writ));
      whenPatch().thenThrow(const NoConnectionFailure());

      expect(
        await service.sync(),
        const SyncDeferred(caseId: caseId, caseTitle: caseTitle),
      );
    });
  });

  group('Гость (D51)', () {
    setUp(() {
      when(tokensService.hasLiveSession).thenAnswer((_) async => false);
    });

    test('без сессии — ни одного запроса, POST не помечен ушедшим', () async {
      await draftRepository.save(draft);

      expect(
        await service.sync(),
        const SyncDeferred(reason: SyncDeferReason.noSession),
      );
      verifyZeroInteractions(caseRepository);
      final (_, sync) = (await draftRepository.readForSync())!;
      expect(sync.createSent, isFalse);
    });

    test('после входа — POST со снимком и ключом черновика', () async {
      await draftRepository.save(draft);
      await service.sync();
      when(tokensService.hasLiveSession).thenAnswer((_) async => true);
      whenCreate().thenAnswer((_) async => caseWith(caseId));

      expect(
        await service.sync(),
        const SyncSynced(caseId, caseTitle: caseTitle),
      );
      final (_, sync) = (await draftRepository.readForSync())!;
      verify(
        () => caseRepository.createCase(
          any(),
          idempotencyKey: sync.idempotencyKey,
        ),
      ).called(1);
    });

    test('без сессии — черновик помечен начатым гостем (D69)', () async {
      await draftRepository.save(draft);

      await service.sync();

      final (_, sync) = (await draftRepository.readForSync())!;
      expect(sync.startedAsGuest, isTrue);
    });

    test('гость → вход → дело создано: перенесено (D69)', () async {
      await draftRepository.save(draft);
      await service.sync();
      when(tokensService.hasLiveSession).thenAnswer((_) async => true);
      whenCreate().thenAnswer((_) async => caseWith(caseId));

      await service.sync();

      verify(() => visitService.markTransferred(caseId)).called(1);
    });

    test('перенос не дошёл с первой попытки — пометка при удачной', () async {
      await draftRepository.save(draft);
      await service.sync();
      when(tokensService.hasLiveSession).thenAnswer((_) async => true);
      whenCreate().thenThrow(const NoConnectionFailure());

      await service.sync();
      verifyNever(() => visitService.markTransferred(any()));

      // Повтор POST — следом PATCH со снимком (D45).
      whenCreate().thenAnswer((_) async => caseWith(caseId));
      whenPatch().thenAnswer((_) async => caseWith(caseId));
      await service.sync();

      verify(() => visitService.markTransferred(caseId)).called(1);
    });

    test('пометка гостя не записалась — лог, отправка не падает', () async {
      final failing = _CreateMarkFailingRepository(draftRepository);
      final guarded = IntakeSyncServiceImpl(
        caseRepository: caseRepository,
        draftRepository: failing,
        tokensService: tokensService,
        visitService: visitService,
        logger: logger,
      );
      addTearDown(guarded.dispose);
      await draftRepository.save(draft);

      expect(
        await guarded.sync(),
        const SyncDeferred(reason: SyncDeferReason.noSession),
      );
      verify(
        () => logger.error(
          any(),
          any(),
          message: 'Не записано, что анкету начали гостем',
        ),
      ).called(1);
    });

    test('ensureCreated без сессии — failed(noSession)', () async {
      await draftRepository.save(draft);

      expect(
        await service.ensureCreated(),
        const PendingCaseFailed(PendingCaseFailure.noSession),
      );
    });
  });

  group('PendingCaseService', () {
    const caseRef = CaseRef(id: caseId, title: caseTitle);

    test('ensureCreated — дело создано', () async {
      whenCreate().thenAnswer((_) async => caseWith(caseId));
      await draftRepository.save(draft);

      expect(await service.ensureCreated(), const PendingCaseCreated(caseRef));
    });

    test('ensureCreated — черновика нет: absent без запроса', () async {
      expect(await service.ensureCreated(), const PendingCaseAbsent());
      verifyZeroInteractions(caseRepository);
    });

    test(
      'ensureCreated — нет сети до создания: failed(noConnection)',
      () async {
        whenCreate().thenThrow(const NoConnectionFailure());
        await draftRepository.save(draft);

        expect(
          await service.ensureCreated(),
          const PendingCaseFailed(PendingCaseFailure.noConnection),
        );
      },
    );

    test('ensureCreated — 5xx до создания: failed(server)', () async {
      whenCreate().thenThrow(const NetworkInfraFailure(statusCode: 500));
      await draftRepository.save(draft);

      expect(
        await service.ensureCreated(),
        const PendingCaseFailed(PendingCaseFailure.server),
      );
    });

    test('ensureCreated — дело есть, снимок не ушёл: created', () async {
      whenCreate().thenAnswer((_) async => caseWith(caseId));
      await draftRepository.save(draft);
      await service.sync();
      await draftRepository.save(draft.copyWith(step: IntakeStep.writ));
      whenPatch().thenThrow(const NoConnectionFailure());

      expect(await service.ensureCreated(), const PendingCaseCreated(caseRef));
    });

    test('ensureCreated — дело удалено: absent', () async {
      whenCreate().thenAnswer((_) async => caseWith(caseId));
      await draftRepository.save(draft);
      await service.sync();
      await draftRepository.save(draft.copyWith(step: IntakeStep.writ));
      whenPatch().thenThrow(serverFailure(404, 'case_not_found'));

      expect(await service.ensureCreated(), const PendingCaseAbsent());
    });

    test('current — без сети: дела нет, после создания есть', () async {
      await draftRepository.save(draft);
      expect(await service.current(), isNull);

      whenCreate().thenAnswer((_) async => caseWith(caseId));
      await service.sync();

      expect(await service.current(), caseRef);
    });

    test('created — одно дело, одно событие', () async {
      whenCreate().thenAnswer((_) async => caseWith(caseId));
      whenPatch().thenAnswer((_) async => caseWith(caseId));
      final events = <CaseRef>[];
      final subscription = service.created.listen(events.add);
      await draftRepository.save(draft);
      await service.sync();
      await draftRepository.save(draft.copyWith(step: IntakeStep.writ));
      await service.sync();
      await pumpEventQueue();
      await subscription.cancel();

      expect(events, [caseRef]);
    });
  });

  group('LocalIntakeDraftService (D68)', () {
    final finished = draft.copyWith(
      step: IntakeStep.submissions,
      completedSteps: IntakeStep.values.toSet(),
    );

    test('status — шаг 1–7 по resumeStep, статус первым (D69, D73)', () async {
      const numbers = {
        IntakeStep.status: 1,
        IntakeStep.parties: 2,
        IntakeStep.children: 3,
        IntakeStep.writ: 4,
        IntakeStep.enforcement: 5,
        IntakeStep.debtor: 6,
        IntakeStep.submissions: 7,
      };

      for (final MapEntry(key: step, value: number) in numbers.entries) {
        await draftRepository.save(
          IntakeDraft(
            step: step,
            completedSteps: {
              for (final done in IntakeStep.values)
                if (done.index < step.index) done,
            },
            enforcement: const EnforcementDraft(debtAmount: 1000, region: '77'),
          ),
        );

        expect((await service.status())?.step, number, reason: step.name);
        await draftRepository.clear();
      }
    });

    test(
      'status — короткая ветка: пять шагов, закончена после S4.4 (D73)',
      () async {
        await draftRepository.save(
          const IntakeDraft(
            step: IntakeStep.enforcement,
            completedSteps: {
              IntakeStep.status,
              IntakeStep.parties,
              IntakeStep.children,
              IntakeStep.writ,
              IntakeStep.enforcement,
            },
            enforcement: EnforcementDraft(
              status: EnforcementStatus.closed,
              debtAmount: 1000,
              region: '77',
            ),
          ),
        );

        expect(
          await service.status(),
          const LocalIntakeDraft(finished: true, step: 5, stepCount: 5),
        );
      },
    );

    test(
      'status — «не возбуждено» по ответу о листе: «да» — 2, «нет» — 4 (D84)',
      () async {
        await draftRepository.save(
          const IntakeDraft(
            step: IntakeStep.enforcement,
            completedSteps: {IntakeStep.status},
            enforcement: EnforcementDraft(
              status: EnforcementStatus.notOpened,
              writSent: true,
            ),
          ),
        );

        expect(
          await service.status(),
          const LocalIntakeDraft(finished: false, step: 2, stepCount: 2),
        );

        await draftRepository.save(
          const IntakeDraft(
            step: IntakeStep.writ,
            completedSteps: {IntakeStep.status, IntakeStep.parties},
            enforcement: EnforcementDraft(
              status: EnforcementStatus.notOpened,
              writSent: false,
            ),
          ),
          replaceCompletedSteps: true,
        );

        expect(
          await service.status(),
          const LocalIntakeDraft(finished: false, step: 3, stepCount: 4),
        );
      },
    );

    test('forget — черновик удалённого дела стёрт (AG-0031)', () async {
      whenCreate().thenAnswer((_) async => caseWith(caseId));
      await draftRepository.save(finished);
      await service.sync();

      await service.forget(caseId);

      expect(await service.status(), isNull);
    });

    test('forget — черновик другого дела не трогается', () async {
      whenCreate().thenAnswer((_) async => caseWith(caseId));
      await draftRepository.save(finished);
      await service.sync();

      await service.forget('other-case');

      expect((await service.status())?.caseId, caseId);
    });

    test('discard — анкета без дела стёрта (Д-107)', () async {
      await draftRepository.save(draft);

      expect(await service.discard(), isNull);

      expect(await service.status(), isNull);
    });

    test('discard во время POST — черновик цел, case_id наружу', () async {
      final created = Completer<Case>();
      whenCreate().thenAnswer((_) => created.future);
      await draftRepository.save(draft);
      final sending = service.sync();

      final discarding = service.discard();
      created.complete(caseWith(caseId));
      await sending;

      expect(await discarding, caseId);
      expect((await service.status())?.caseId, caseId);
    });

    test('status — черновика нет: null', () async {
      expect(await service.status(), isNull);
    });

    test('status — не закончена и без дела', () async {
      await draftRepository.save(draft);

      expect(await service.status(), const LocalIntakeDraft(finished: false));
    });

    test('status — закончена, дело создано', () async {
      whenCreate().thenAnswer((_) async => caseWith(caseId));
      await draftRepository.save(finished);
      await service.sync();

      expect(
        await service.status(),
        // Без суммы долга анкета открылась бы на S4.4 — шаг 5.
        const LocalIntakeDraft(finished: true, step: 5, caseId: caseId),
      );
    });

    test('status — черновик не прочитался: null и лог', () async {
      await secureStorage.setValue(IntakeStorageKey.draft, 'не json');

      expect(await service.status(), isNull);
    });

    test('startNew — черновика нет: Fresh, запросов нет', () async {
      expect(await service.startNew(), const StartNewFresh());
      verifyZeroInteractions(caseRepository);
    });

    test('startNew — хранилище не открылось: Failed storage', () async {
      final unreadable = IntakeSyncServiceImpl(
        caseRepository: caseRepository,
        draftRepository: IntakeDraftRepositoryImpl(
          secureStorage: _UnreadableSecureStorage(),
          localStorage: MemoryLocalStorage(),
          uuid: SequentialUuid(),
          logger: logger,
        ),
        tokensService: tokensService,
        visitService: visitService,
        logger: logger,
      );
      addTearDown(unreadable.dispose);

      expect(
        await unreadable.startNew(),
        const StartNewFailed(StartNewFailure.storage),
      );
    });

    test('startNew — битый черновик стёрт: Fresh', () async {
      await secureStorage.setValue(IntakeStorageKey.draft, 'не json');

      expect(await service.startNew(), const StartNewFresh());
    });

    test(
      'startNew — анкета не закончена: Continue, черновик на месте',
      () async {
        await draftRepository.save(draft);

        expect(await service.startNew(), const StartNewContinue());
        expect(await draftRepository.read(), isNotNull);
        verifyZeroInteractions(caseRepository);
      },
    );

    test('startNew — закончена и отправлена: черновик стёрт, Fresh', () async {
      whenCreate().thenAnswer((_) async => caseWith(caseId));
      await draftRepository.save(finished);
      await service.sync();
      clearInteractions(caseRepository);

      expect(await service.startNew(), const StartNewFresh());
      expect(await draftRepository.read(), isNull);
      verifyZeroInteractions(caseRepository);
    });

    test(
      'startNew — закончена, не отправлена: досылает, затем Fresh',
      () async {
        whenCreate().thenAnswer((_) async => caseWith(caseId));
        whenPatch().thenAnswer((_) async => caseWith(caseId));
        await draftRepository.save(draft);
        await service.sync();
        await draftRepository.save(finished);

        expect(await service.startNew(), const StartNewFresh());
        verify(
          () => caseRepository.patchFacts(
            caseId: caseId,
            patch: any(named: 'patch'),
          ),
        ).called(1);
        expect(await draftRepository.read(), isNull);
      },
    );

    test('startNew — дела ещё нет: создаёт его, затем Fresh', () async {
      whenCreate().thenAnswer((_) async => caseWith(caseId));
      await draftRepository.save(finished);

      expect(await service.startNew(), const StartNewFresh());
      verify(
        () => caseRepository.createCase(
          any(),
          idempotencyKey: any(named: 'idempotencyKey'),
        ),
      ).called(1);
      expect(await draftRepository.read(), isNull);
    });

    test('startNew — без сети: Failed, черновик на месте', () async {
      whenCreate().thenThrow(const NoConnectionFailure());
      await draftRepository.save(finished);

      expect(
        await service.startNew(),
        const StartNewFailed(StartNewFailure.noConnection),
      );
      expect(await draftRepository.read(), finished);
    });

    test('startNew — сервер ответил ошибкой: Failed server', () async {
      whenCreate().thenThrow(serverFailure(500));
      await draftRepository.save(finished);

      expect(
        await service.startNew(),
        const StartNewFailed(StartNewFailure.server),
      );
      expect(await draftRepository.read(), finished);
    });

    test('startNew — дело удалено: черновик стёрт, Fresh', () async {
      whenCreate().thenAnswer((_) async => caseWith(caseId));
      whenPatch().thenThrow(serverFailure(404, 'case_not_found'));
      await draftRepository.save(draft);
      await service.sync();
      await draftRepository.save(finished);

      expect(await service.startNew(), const StartNewFresh());
      expect(await draftRepository.read(), isNull);
    });

    test('startNew — гость: анкету не стираем, сначала вход', () async {
      when(tokensService.hasLiveSession).thenAnswer((_) async => false);
      await draftRepository.save(finished);

      expect(await service.startNew(), const StartNewLoginRequired());
      expect(await draftRepository.read(), finished);
      verifyZeroInteractions(caseRepository);
    });

    test('startNew во время отправки — ждёт её, case_id не теряется', () async {
      final created = Completer<Case>();
      whenCreate().thenAnswer((_) => created.future);
      await draftRepository.save(finished);
      final sending = service.sync();

      final starting = service.startNew();
      await pumpEventQueue();
      // POST ещё летит — черновик не тронут.
      expect(await draftRepository.read(), finished);

      created.complete(caseWith(caseId));
      await sending;

      expect(await starting, const StartNewFresh());
      expect(await draftRepository.read(), isNull);
      verify(
        () => caseRepository.createCase(
          any(),
          idempotencyKey: any(named: 'idempotencyKey'),
        ),
      ).called(1);
    });
  });
}
