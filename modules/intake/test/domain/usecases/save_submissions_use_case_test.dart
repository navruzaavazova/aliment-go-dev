import 'package:alimony_core/alimony_core.dart';
import 'package:common_base/storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intake/data/repository/intake_draft_repository_impl.dart';
import 'package:intake/data/storage/intake_storage_key.dart';
import 'package:intake/domain/entities/intake_draft.dart';
import 'package:intake/domain/entities/intake_step.dart';
import 'package:intake/domain/failures/intake_failure.dart';
import 'package:intake/domain/usecases/save_submissions_use_case.dart';
import 'package:mocktail/mocktail.dart';

import '../../support/memory_storage.dart';

class _MockSecureStorage extends Mock implements SecureStorage {}

void main() {
  late IntakeDraftRepositoryImpl repository;
  late SaveSubmissionsUseCase useCase;

  // Лично — подано и вручено в один день.
  final submittedAt = DateTime.parse('2024-06-01');
  final submission = Submission(
    templateId: 'req_ip_status_info',
    submittedAt: submittedAt,
    deliveredAt: submittedAt,
    channel: SubmissionChannel.inPerson,
  );

  /// Черновик анкеты, дошедшей до S4.5: шаги 1–4 пройдены.
  const reached = IntakeDraft(
    step: IntakeStep.submissions,
    completedSteps: {
      IntakeStep.parties,
      IntakeStep.children,
      IntakeStep.writ,
      IntakeStep.enforcement,
    },
  );

  setUpAll(() => registerFallbackValue(IntakeStorageKey.draft));

  setUp(() {
    repository = IntakeDraftRepositoryImpl(
      secureStorage: MemorySecureStorage(),
      localStorage: MemoryLocalStorage(),
      uuid: SequentialUuid(),
      logger: MockLogger(),
    );
    useCase = SaveSubmissionsUseCase(draftRepository: repository);
  });

  test('подачи записаны, шаг 5 пройденным не стал', () async {
    await repository.save(reached);

    await useCase(reached.copyWith(submissions: [submission]));

    final saved = await repository.read();

    expect(saved?.submissions, [submission]);
    expect(saved?.isCompleted(IntakeStep.submissions), isFalse);
  });

  test(
    'указатель — из хранилища: устаревшая копия его не откатывает',
    () async {
      await repository.save(reached);

      // В сессии анкеты указатель не двигается — там может лежать первый шаг.
      await useCase(
        reached.copyWith(step: IntakeStep.parties, submissions: [submission]),
      );

      expect((await repository.read())?.step, IntakeStep.submissions);
    },
  );

  test('запись поднимает ревизию — черновик снова не отправлен', () async {
    await repository.save(reached);
    final (_, before) = (await repository.readForSync())!;

    await useCase(reached.copyWith(submissions: [submission]));

    final (_, after) = (await repository.readForSync())!;
    expect(after.revision, greaterThan(before.revision));
    expect(after.hasPendingChanges, isTrue);
  });

  test('удаление последней подачи — пустой список в хранилище', () async {
    await repository.save(reached.copyWith(submissions: [submission]));

    await useCase(reached);

    expect((await repository.read())?.submissions, isEmpty);
  });

  test('черновик не записался — IntakeDraftNotSavedFailure', () async {
    final locked = _MockSecureStorage();
    when(() => locked.getValue(any())).thenThrow(Exception('keychain'));
    final lockedUseCase = SaveSubmissionsUseCase(
      draftRepository: IntakeDraftRepositoryImpl(
        secureStorage: locked,
        localStorage: MemoryLocalStorage(),
        uuid: SequentialUuid(),
        logger: MockLogger(),
      ),
    );

    final result = await lockedUseCase(
      reached.copyWith(submissions: [submission]),
    );

    expect(
      result.fold(onFailure: (failure) => failure, onSuccess: (_) => null),
      isA<IntakeDraftNotSavedFailure>(),
    );
  });
}
