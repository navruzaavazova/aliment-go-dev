import 'package:alimony_core/alimony_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intake/data/repository/in_memory_intake_draft_repository.dart';
import 'package:intake/domain/entities/enforcement_draft.dart';
import 'package:intake/domain/entities/intake_draft.dart';
import 'package:intake/domain/entities/intake_step.dart';

void main() {
  test('черновик правки — в памяти: пройденные объединяются, замена — только по флагу, снимка отправки нет (D84)', () async {
    final repository = InMemoryIntakeDraftRepository();
    expect(await repository.read(), isNull);

    await repository.save(
      const IntakeDraft(completedSteps: {IntakeStep.status}),
    );
    await repository.save(
      const IntakeDraft(
        completedSteps: {IntakeStep.parties},
        enforcement: EnforcementDraft(status: EnforcementStatus.notOpened),
      ),
    );

    expect((await repository.read())?.completedSteps, {
      IntakeStep.status,
      IntakeStep.parties,
    });
    expect(await repository.readForSync(), isNull);

    await repository.save(
      const IntakeDraft(completedSteps: {IntakeStep.status}),
      replaceCompletedSteps: true,
    );
    expect((await repository.read())?.completedSteps, {IntakeStep.status});

    await repository.clear();
    expect(await repository.read(), isNull);
  });
}
