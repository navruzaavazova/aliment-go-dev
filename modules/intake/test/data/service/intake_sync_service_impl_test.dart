import 'package:alimony_core/alimony_core.dart';
import 'package:case_data/case_data.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intake/data/service/intake_sync_service_impl.dart';
import 'package:intake/domain/entities/intake_draft.dart';
import 'package:intake/domain/entities/parties_draft.dart';
import 'package:intake/domain/entities/sync_outcome.dart';
import 'package:intake/domain/repository_interfaces/intake_draft_repository.dart';
import 'package:mocktail/mocktail.dart';
import 'package:network/network.dart';

class _MockCaseRepository extends Mock implements CaseRepository {}

class _MockDraftRepository extends Mock implements IntakeDraftRepository {}

class _MockLogger extends Mock implements Logger {}

void main() {
  late _MockCaseRepository caseRepository;
  late _MockDraftRepository draftRepository;
  late _MockLogger logger;
  late IntakeSyncServiceImpl service;

  const caseId = '0aa00009-0000-4000-8000-000000000001';
  const draft = IntakeDraft(
    hasPendingChanges: true,
    parties: PartiesDraft(creditorFullName: 'Иванова Анна Петровна'),
  );

  Case caseWith(String id) => Case(
    id: id,
    title: 'Дело о взыскании алиментов',
    status: CaseStatus.draft,
    planStatus: PlanStatus.none,
    createdAt: DateTime.parse('2026-01-01T00:00:00Z'),
    updatedAt: DateTime.parse('2026-01-02T00:00:00Z'),
    facts: const Facts(),
  );

  ServerFailure<ServerError> serverFailure(int statusCode, String code) =>
      ServerFailure<ServerError>(
        statusCode: statusCode,
        model: ServerError(code: code, message: code),
      );

  setUpAll(() {
    registerFallbackValue(const FactsPatch.empty());
    registerFallbackValue(const IntakeDraft());
    registerFallbackValue(StackTrace.empty);
  });

  setUp(() {
    caseRepository = _MockCaseRepository();
    draftRepository = _MockDraftRepository();
    logger = _MockLogger();
    service = IntakeSyncServiceImpl(
      caseRepository: caseRepository,
      draftRepository: draftRepository,
      logger: logger,
    );

    when(() => draftRepository.save(any())).thenAnswer((_) async {});
    when(draftRepository.clear).thenAnswer((_) async {});
  });

  tearDown(() => service.dispose());

  test('дела нет — POST, а дальше PATCH по сохранённому id', () async {
    when(() => caseRepository.createCase(any()))
        .thenAnswer((_) async => caseWith(caseId));

    final outcome = await service.sync(draft);

    expect(outcome, const SyncSynced(caseId));

    final saved =
        verify(() => draftRepository.save(captureAny())).captured.single
            as IntakeDraft;

    expect(saved.caseId, caseId);
    expect(saved.hasPendingChanges, isFalse);

    // Второй ход — уже по известному делу.
    when(
      () => caseRepository.patchFacts(
        caseId: any(named: 'caseId'),
        patch: any(named: 'patch'),
      ),
    ).thenAnswer((_) async => caseWith(caseId));

    await service.sync(saved.copyWith(hasPendingChanges: true));

    verify(
      () => caseRepository.patchFacts(
        caseId: caseId,
        patch: any(named: 'patch'),
      ),
    ).called(1);
    // Дело создано ровно один раз: второй ход ушёл в PATCH.
    verify(() => caseRepository.createCase(any())).called(1);
  });

  test('уходит полный снимок черновика, а не изменения шага', () async {
    when(() => caseRepository.createCase(any()))
        .thenAnswer((_) async => caseWith(caseId));

    await service.sync(draft);

    final patch =
        verify(() => caseRepository.createCase(captureAny())).captured.single
            as FactsPatch;

    expect(patch.value['schema_version'], 1);
    expect(patch.value['creditor'], {'full_name': 'Иванова Анна Петровна'});
  });

  test('нет сети — deferred, черновик остаётся неотправленным', () async {
    when(() => caseRepository.createCase(any()))
        .thenThrow(const NoConnectionFailure());

    expect(await service.sync(draft), const SyncDeferred());
    verifyNever(() => draftRepository.save(any()));
  });

  test('повтор после deferred отправляет снова', () async {
    when(() => caseRepository.createCase(any()))
        .thenThrow(const NoConnectionFailure());
    await service.sync(draft);

    when(() => caseRepository.createCase(any()))
        .thenAnswer((_) async => caseWith(caseId));

    expect(await service.sync(draft), const SyncSynced(caseId));
    verify(() => caseRepository.createCase(any())).called(2);
  });

  test('404 — дело удалено: черновик стираем, анкету закрываем', () async {
    when(
      () => caseRepository.patchFacts(
        caseId: any(named: 'caseId'),
        patch: any(named: 'patch'),
      ),
    ).thenThrow(serverFailure(404, 'case_not_found'));

    final outcome = await service.sync(draft.copyWith(caseId: caseId));

    expect(outcome, const SyncCaseGone());
    verify(draftRepository.clear).called(1);
  });

  test('422 анкету не блокирует и черновик не стирает', () async {
    when(
      () => caseRepository.patchFacts(
        caseId: any(named: 'caseId'),
        patch: any(named: 'patch'),
      ),
    ).thenThrow(serverFailure(422, 'validation_error'));

    final outcome = await service.sync(draft.copyWith(caseId: caseId));

    expect(outcome, const SyncDeferred());
    verifyNever(draftRepository.clear);
    verifyNever(() => draftRepository.save(any()));
    // Наш баг — он должен быть виден в дебаг-ленте.
    verify(() => logger.error(any(), any(), message: any(named: 'message')))
        .called(1);
  });

  test('исход фоновой отправки приходит в outcomes', () async {
    when(() => caseRepository.createCase(any()))
        .thenThrow(serverFailure(404, 'case_not_found'));

    final reported = service.outcomes.first;

    await service.sync(draft);

    expect(await reported, const SyncCaseGone());
  });

  test('сбой записи черновика не отменяет удачную отправку', () async {
    when(() => caseRepository.createCase(any()))
        .thenAnswer((_) async => caseWith(caseId));
    when(() => draftRepository.save(any())).thenThrow(Exception('keychain'));

    expect(await service.sync(draft), const SyncSynced(caseId));
  });
}
