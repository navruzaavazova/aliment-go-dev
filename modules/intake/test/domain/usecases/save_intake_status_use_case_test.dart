import 'package:alimony_core/alimony_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intake/data/repository/intake_draft_repository_impl.dart';
import 'package:intake/domain/entities/debtor_draft.dart';
import 'package:intake/domain/entities/enforcement_draft.dart';
import 'package:intake/domain/entities/intake_draft.dart';
import 'package:intake/domain/entities/intake_step.dart';
import 'package:intake/domain/entities/sync_outcome.dart';
import 'package:intake/domain/services/intake_sync_service.dart';
import 'package:intake/domain/usecases/save_intake_status_use_case.dart';
import 'package:mocktail/mocktail.dart';

import '../../support/memory_storage.dart';

class _MockSyncService extends Mock implements IntakeSyncService {}

void main() {
  late IntakeDraftRepositoryImpl repository;
  late _MockSyncService syncService;
  late SaveIntakeStatusUseCase useCase;

  const active = IntakeDraft(
    completedSteps: {
      IntakeStep.status,
      IntakeStep.parties,
      IntakeStep.enforcement,
      IntakeStep.debtor,
    },
    enforcement: EnforcementDraft(
      status: EnforcementStatus.active,
      number: '12-ИП',
      debtAmount: 1000,
    ),
    debtor: DebtorDraft(wanted: YesNoUnknown.yes),
  );

  setUp(() {
    repository = IntakeDraftRepositoryImpl(
      secureStorage: MemorySecureStorage(),
      localStorage: MemoryLocalStorage(),
      uuid: SequentialUuid(),
      logger: MockLogger(),
    );
    syncService = _MockSyncService();
    when(syncService.sync).thenAnswer((_) async => const SyncDeferred());
    useCase = SaveIntakeStatusUseCase(
      draftRepository: repository,
      syncService: syncService,
    );
  });

  Future<IntakeDraft?> run(IntakeDraft draft, EnforcementStatus status) async {
    await repository.save(draft);
    final result = await useCase(
      SaveIntakeStatusParams(draft: draft, status: status),
    );

    return result.fold(onSuccess: (draft) => draft, onFailure: (_) => null);
  }

  test(
    'первый выбор: шаг пройден, указатель — на сторонах, отправка',
    () async {
      final saved = await run(const IntakeDraft(), EnforcementStatus.closed);

      expect(saved?.enforcement.status, EnforcementStatus.closed);
      expect(saved?.step, IntakeStep.parties);
      expect(saved?.completedSteps, {IntakeStep.status});
      expect(await repository.read(), saved);
      verify(syncService.sync).called(1);
    },
  );

  test('смена статуса: S4.6 стёрт и ушёл из пройденных в хранилище', () async {
    final saved = await run(active, EnforcementStatus.closed);
    final stored = await repository.read();

    expect(stored, saved);
    expect(stored?.completedSteps, {
      IntakeStep.status,
      IntakeStep.parties,
      IntakeStep.enforcement,
    });
    expect(stored?.debtor, const DebtorDraft());
    expect(stored?.enforcement.status, EnforcementStatus.closed);
    expect(stored?.enforcement.number, '12-ИП');
  });

  test('тот же статус: черновик не меняется, набор не сужается', () async {
    final saved = await run(active, EnforcementStatus.active);

    expect(saved?.debtor, active.debtor);
    expect(saved?.completedSteps, active.completedSteps);
    expect(saved?.step, IntakeStep.parties);
  });
}
