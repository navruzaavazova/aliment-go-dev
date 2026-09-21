import 'package:flutter_test/flutter_test.dart';
import 'package:intake/data/repository/intake_draft_repository_impl.dart';
import 'package:intake/domain/entities/intake_draft.dart';
import 'package:intake/domain/entities/intake_mode.dart';
import 'package:intake/domain/entities/intake_step.dart';
import 'package:intake/domain/entities/parties_draft.dart';
import 'package:intake/domain/entities/sync_outcome.dart';
import 'package:intake/domain/services/intake_sync_service.dart';
import 'package:intake/domain/usecases/save_intake_step_use_case.dart';
import 'package:mocktail/mocktail.dart';

import '../../support/memory_storage.dart';

class _MockSyncService extends Mock implements IntakeSyncService {}

void main() {
  late IntakeDraftRepositoryImpl repository;
  late _MockSyncService syncService;
  late SaveIntakeStepUseCase useCase;

  const draft = IntakeDraft(
    parties: PartiesDraft(creditorFullName: 'Иванова Анна Петровна'),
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
    useCase = SaveIntakeStepUseCase(
      draftRepository: repository,
      syncService: syncService,
    );
  });

  test('анкета: шаг пройден, указатель на следующем, отправка ушла', () async {
    await useCase(
      const SaveIntakeStepParams(draft: draft, step: IntakeStep.parties),
    );

    final saved = await repository.read();

    expect(saved?.step, IntakeStep.children);
    expect(saved?.completedSteps, {IntakeStep.parties});
    verify(syncService.sync).called(1);
  });

  test('последний шаг: указатель остаётся на нём', () async {
    await useCase(
      const SaveIntakeStepParams(draft: draft, step: IntakeStep.submissions),
    );

    expect((await repository.read())?.step, IntakeStep.submissions);
  });

  test('вернулся на прошлый шаг — пройденные шаги не теряются', () async {
    await useCase(
      const SaveIntakeStepParams(draft: draft, step: IntakeStep.parties),
    );
    await useCase(
      const SaveIntakeStepParams(draft: draft, step: IntakeStep.children),
    );
    // Экран отдаёт свою копию черновика, в которой пройденных шагов нет.
    await useCase(
      const SaveIntakeStepParams(draft: draft, step: IntakeStep.parties),
    );

    final saved = await repository.read();

    expect(saved?.step, IntakeStep.children);
    expect(saved?.completedSteps, {IntakeStep.parties, IntakeStep.children});
  });

  test(
    'правка блока из S3: шаг пройден, место в анкете не сдвинулось',
    () async {
      await useCase(
        const SaveIntakeStepParams(draft: draft, step: IntakeStep.children),
      );
      await useCase(
        const SaveIntakeStepParams(
          draft: draft,
          step: IntakeStep.parties,
          mode: IntakeMode.editBlock,
        ),
      );

      final saved = await repository.read();

      expect(saved?.step, IntakeStep.writ);
      expect(saved?.completedSteps, {IntakeStep.parties, IntakeStep.children});
    },
  );
}
