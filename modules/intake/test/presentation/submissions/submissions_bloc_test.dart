import 'package:bloc_test/bloc_test.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intake/domain/entities/intake_draft.dart';
import 'package:intake/domain/entities/intake_step.dart';
import 'package:intake/domain/entities/sync_outcome.dart';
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

  setUpAll(() {
    registerFallbackValue(const EmptyUseCaseParams());
    registerFallbackValue(
      const SaveIntakeStepParams(
        draft: IntakeDraft(),
        step: IntakeStep.parties,
      ),
    );
  });

  setUp(() {
    mocks = IntakeMocks();
    session = IntakeSession()..restore(saved);
    when(() => mocks.saveStep(any()))
        .thenAnswer((_) async => const Result<AppFailure, void>.success(null));
  });

  tearDown(() => mocks.syncService.dispose());

  SubmissionsBloc build() => SubmissionsBloc(
    saver: IntakeStepSaver(saveStep: mocks.saveStep, session: session),
    syncDraft: mocks.syncDraft,
  );

  void whenSync(SyncOutcome outcome) => when(
    () => mocks.syncDraft(any()),
  ).thenAnswer((_) async => Result<AppFailure, SyncOutcome>.success(outcome));

  test('шаг проходится пустым: сохранён черновик как есть', () async {
    whenSync(const SyncSynced('case-1', caseTitle: 'Дело'));
    final bloc = build()..add(const SubmissionsSubmittedEvent());
    await pumpEventQueue();

    final params =
        verify(() => mocks.saveStep(captureAny())).captured.single
            as SaveIntakeStepParams;
    expect(params.step, IntakeStep.submissions);
    expect(params.draft, saved);
    await bloc.close();
  });

  group('Выход к ситуации ждёт отправку (D50)', () {
    blocTest<SubmissionsBloc, SubmissionsState>(
      'ушло — к ситуации с делом и его именем, кнопка крутится до ответа',
      setUp: () => whenSync(
        const SyncSynced('case-1', caseTitle: 'Дело о взыскании алиментов'),
      ),
      build: build,
      act: (bloc) => bloc.add(const SubmissionsSubmittedEvent()),
      expect: () => const <SubmissionsState>[
        SubmissionsState(isSaving: true),
        SubmissionsState(),
      ],
      verify: (bloc) {
        verify(() => mocks.syncDraft(any())).called(1);
      },
    );

    test('ушло — команда IntakeFinishedCommand', () async {
      whenSync(
        const SyncSynced('case-1', caseTitle: 'Дело о взыскании алиментов'),
      );
      final bloc = build();
      final commands = recordCommands(bloc);

      bloc.add(const SubmissionsSubmittedEvent());
      await pumpEventQueue();

      final command = commands.single as IntakeFinishedCommand;
      expect(command.caseId, 'case-1');
      expect(command.caseTitle, 'Дело о взыскании алиментов');
      await bloc.close();
    });

    test('дела нет, нет сети — тост «Нет сети», к ситуации не идём', () async {
      whenSync(const SyncDeferred());
      final bloc = build();
      final commands = recordCommands(bloc);

      bloc.add(const SubmissionsSubmittedEvent());
      await pumpEventQueue();

      expect((commands.single as IntakeNotSentCommand).isNoConnection, isTrue);
      expect(bloc.state, const SubmissionsState());
      await bloc.close();
    });

    test('дела нет, сервер ответил ошибкой — «Что-то пошло не так»', () async {
      whenSync(const SyncDeferred(reason: SyncDeferReason.server));
      final bloc = build();
      final commands = recordCommands(bloc);

      bloc.add(const SubmissionsSubmittedEvent());
      await pumpEventQueue();

      expect((commands.single as IntakeNotSentCommand).isNoConnection, isFalse);
      await bloc.close();
    });

    for (final reason in SyncDeferReason.values) {
      test(
        'дело есть, снимок не ушёл ($reason) — всё равно к ситуации',
        () async {
          whenSync(
            SyncDeferred(
              reason: reason,
              caseId: 'case-1',
              caseTitle: 'Дело о взыскании алиментов',
            ),
          );
          final bloc = build();
          final commands = recordCommands(bloc);

          bloc.add(const SubmissionsSubmittedEvent());
          await pumpEventQueue();

          final command = commands.single as IntakeFinishedCommand;
          expect(command.caseId, 'case-1');
          expect(command.caseTitle, 'Дело о взыскании алиментов');
          await bloc.close();
        },
      );
    }

    test('дело есть, но имени нет — к ситуации не идём', () async {
      whenSync(const SyncDeferred(caseId: 'case-1'));
      final bloc = build();
      final commands = recordCommands(bloc);

      bloc.add(const SubmissionsSubmittedEvent());
      await pumpEventQueue();

      expect(commands.single, isA<IntakeNotSentCommand>());
      await bloc.close();
    });

    test(
      'дело удалено — команд нет: диалог показывает корень анкеты',
      () async {
        whenSync(const SyncCaseGone());
        final bloc = build();
        final commands = recordCommands(bloc);

        bloc.add(const SubmissionsSubmittedEvent());
        await pumpEventQueue();

        expect(commands, isEmpty);
        await bloc.close();
      },
    );
  });

  test('черновик не записался — тост, отправки нет', () async {
    when(() => mocks.saveStep(any())).thenAnswer(
      (_) async => const Result<AppFailure, void>.failure(
        IntakeDraftNotSavedFailure(cause: 'keychain'),
      ),
    );
    final bloc = build();
    final commands = recordCommands(bloc);

    bloc.add(const SubmissionsSubmittedEvent());
    await pumpEventQueue();

    expect(commands.single, isA<IntakeDraftNotSavedCommand>());
    expect(bloc.state, const SubmissionsState());
    verifyNever(() => mocks.syncDraft(any()));
    await bloc.close();
  });
}
