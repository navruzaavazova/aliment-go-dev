import 'package:bloc_test/bloc_test.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intake/domain/entities/intake_draft.dart';
import 'package:intake/domain/entities/intake_step.dart';
import 'package:intake/domain/entities/writ_draft.dart';
import 'package:intake/domain/failures/intake_failure.dart';
import 'package:intake/domain/usecases/save_intake_step_use_case.dart';
import 'package:intake/presentation/flow/intake_session.dart';
import 'package:intake/presentation/shared/intake_step_command.dart';
import 'package:intake/presentation/shared/intake_step_saver.dart';
import 'package:intake/presentation/submissions/bloc/submissions_bloc.dart';
import 'package:mocktail/mocktail.dart';

import '../../support/commands.dart';
import '../../support/intake_mocks.dart';

void main() {
  late IntakeMocks mocks;
  late IntakeSession session;

  const saved = IntakeDraft(
    step: IntakeStep.submissions,
    writ: WritDraft(issuedBy: 'Тверской районный суд'),
  );

  setUpAll(
    () => registerFallbackValue(
      const SaveIntakeStepParams(
        draft: IntakeDraft(),
        step: IntakeStep.parties,
      ),
    ),
  );

  setUp(() {
    mocks = IntakeMocks();
    session = IntakeSession()..restore(saved);
  });

  SubmissionsBloc build() => SubmissionsBloc(
    saver: IntakeStepSaver(saveStep: mocks.saveStep, session: session),
  );

  test('шаг проходится пустым: сохранён черновик как есть, дальше', () async {
    when(() => mocks.saveStep(any()))
        .thenAnswer((_) async => const Result<AppFailure, void>.success(null));
    final bloc = build();
    final commands = recordCommands(bloc);

    bloc.add(const SubmissionsSubmittedEvent());
    await pumpEventQueue();

    final params =
        verify(() => mocks.saveStep(captureAny())).captured.single
            as SaveIntakeStepParams;
    expect(params.step, IntakeStep.submissions);
    expect(params.draft, saved);
    expect(commands.single, isA<IntakeStepSavedCommand>());
    await bloc.close();
  });

  blocTest<SubmissionsBloc, SubmissionsState>(
    'черновик не записался — тост, кнопка снова активна',
    setUp: () => when(() => mocks.saveStep(any())).thenAnswer(
      (_) async => const Result<AppFailure, void>.failure(
        IntakeDraftNotSavedFailure(cause: 'keychain'),
      ),
    ),
    build: build,
    act: (bloc) => bloc.add(const SubmissionsSubmittedEvent()),
    expect: () => const <SubmissionsState>[
      SubmissionsState(isSaving: true),
      SubmissionsState(),
    ],
  );
}
