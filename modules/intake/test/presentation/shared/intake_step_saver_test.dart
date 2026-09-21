import 'package:core_contracts/core_contracts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intake/domain/entities/intake_draft.dart';
import 'package:intake/domain/entities/intake_mode.dart';
import 'package:intake/domain/entities/intake_step.dart';
import 'package:intake/domain/entities/parties_draft.dart';
import 'package:intake/domain/entities/writ_draft.dart';
import 'package:intake/domain/failures/intake_failure.dart';
import 'package:intake/domain/usecases/save_intake_step_use_case.dart';
import 'package:intake/presentation/flow/intake_session.dart';
import 'package:intake/presentation/shared/intake_error.dart';
import 'package:intake/presentation/shared/intake_step_form.dart';
import 'package:intake/presentation/shared/intake_step_saver.dart';
import 'package:mocktail/mocktail.dart';

import '../../support/intake_mocks.dart';

/// Форма шага 1: подменяет секцию сторон.
class _PartiesForm implements IntakeStepForm<String> {
  const _PartiesForm(this.parties);

  final PartiesDraft parties;

  @override
  Map<String, IntakeError> validate({required DateTime today}) => const {};

  @override
  IntakeDraft applyTo(IntakeDraft draft) => draft.copyWith(parties: parties);
}

void main() {
  late MockSaveIntakeStepUseCase saveStep;
  late IntakeSession session;
  late IntakeStepSaver saver;

  const saved = IntakeDraft(
    completedSteps: {IntakeStep.parties, IntakeStep.children, IntakeStep.writ},
    parties: PartiesDraft(creditorFullName: 'Иванова Мария Сергеевна'),
    writ: WritDraft(issuedBy: 'Тверской районный суд'),
  );
  const edited = PartiesDraft(creditorFullName: 'Петрова Мария Сергеевна');

  setUpAll(
    () => registerFallbackValue(
      const SaveIntakeStepParams(
        draft: IntakeDraft(),
        step: IntakeStep.parties,
      ),
    ),
  );

  setUp(() {
    saveStep = MockSaveIntakeStepUseCase();
    session = IntakeSession()..restore(saved);
    saver = IntakeStepSaver(saveStep: saveStep, session: session);
  });

  void stubSave(Result<AppFailure, void> result) =>
      when(() => saveStep(any())).thenAnswer((_) async => result);

  test(
    'заменяет одну секцию шага поверх последнего сохранённого, режим анкеты',
    () async {
      stubSave(const Result<AppFailure, void>.success(null));

      final isSaved = await saver.save(
        IntakeStep.parties,
        const _PartiesForm(edited),
      );

      expect(isSaved, isTrue);
      final params =
          verify(() => saveStep(captureAny())).captured.single
              as SaveIntakeStepParams;
      expect(params.step, IntakeStep.parties);
      expect(params.mode, IntakeMode.survey);
      expect(params.draft.parties, edited);
      // Секции других шагов — как в последнем сохранённом, а не из форм.
      expect(params.draft.writ, saved.writ);
    },
  );

  test('сохранилось — черновик становится последним сохранённым', () async {
    stubSave(const Result<AppFailure, void>.success(null));

    await saver.save(IntakeStep.parties, const _PartiesForm(edited));

    expect(session.draft.parties, edited);
    expect(session.draft.isCompleted(IntakeStep.parties), isTrue);
  });

  test('без формы — черновик как есть, шаг пройден (S4.5)', () async {
    stubSave(const Result<AppFailure, void>.success(null));

    await saver.save(IntakeStep.submissions);

    final params =
        verify(() => saveStep(captureAny())).captured.single
            as SaveIntakeStepParams;
    expect(params.draft, saved);
    expect(session.draft.isCompleted(IntakeStep.submissions), isTrue);
  });

  test('черновик не записался — false, сессия не тронута', () async {
    stubSave(
      const Result<AppFailure, void>.failure(
        IntakeDraftNotSavedFailure(cause: 'keychain'),
      ),
    );

    final isSaved = await saver.save(
      IntakeStep.parties,
      const _PartiesForm(edited),
    );

    expect(isSaved, isFalse);
    expect(session.draft, saved);
  });

  test('чужая ошибка — баг, пробрасывается', () async {
    stubSave(
      const Result<AppFailure, void>.failure(
        UnhandledFailure('boom', StackTrace.empty),
      ),
    );

    await expectLater(
      saver.save(IntakeStep.parties, const _PartiesForm(edited)),
      throwsA(isA<UnhandledFailure>()),
    );
  });
}
