import 'package:alimony_core/alimony_core.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intake/domain/entities/debtor_draft.dart';
import 'package:intake/domain/entities/enforcement_draft.dart';
import 'package:intake/domain/entities/intake_draft.dart';
import 'package:intake/domain/entities/intake_step.dart';
import 'package:intake/domain/failures/intake_failure.dart';
import 'package:intake/domain/usecases/save_intake_status_use_case.dart';
import 'package:intake/presentation/debtor/debtor_form.dart';
import 'package:intake/presentation/flow/intake_session.dart';
import 'package:intake/presentation/shared/intake_error.dart';
import 'package:intake/presentation/shared/intake_step_command.dart';
import 'package:intake/presentation/status/bloc/status_bloc.dart';
import 'package:intake/presentation/status/status_form.dart';
import 'package:mocktail/mocktail.dart';

import '../../support/commands.dart';
import '../../support/intake_mocks.dart';

void main() {
  late IntakeMocks mocks;
  late IntakeSession session;

  /// Анкета «возбуждено», пройдены S4.4 и S4.6.
  const filled = IntakeDraft(
    completedSteps: {
      IntakeStep.status,
      IntakeStep.parties,
      IntakeStep.enforcement,
      IntakeStep.debtor,
    },
    enforcement: EnforcementDraft(status: EnforcementStatus.active),
    debtor: DebtorDraft(wanted: YesNoUnknown.yes),
  );

  setUpAll(
    () => registerFallbackValue(
      const SaveIntakeStatusParams(
        draft: IntakeDraft(),
        status: EnforcementStatus.active,
      ),
    ),
  );

  setUp(() {
    mocks = IntakeMocks();
    session = IntakeSession();
    when(() => mocks.saveStatus(any())).thenAnswer((invocation) async {
      final params =
          invocation.positionalArguments.single as SaveIntakeStatusParams;

      return Result.success(
        params.draft
            .withStatusChanged(params.status)
            .copyWith(
              step: IntakeStep.parties,
              completedSteps: {
                ...params.draft.withStatusChanged(params.status).completedSteps,
                IntakeStep.status,
              },
            ),
      );
    });
  });

  StatusBloc build() => StatusBloc(
    session: session,
    saveStatus: mocks.saveStatus,
    clock: mocks.clock,
  );

  Future<(StatusBloc, List<IntakeStepCommand>)> opened(
    IntakeDraft draft,
  ) async {
    session.draft = draft;
    final bloc = build();
    final commands = recordCommands(bloc);

    return (bloc, commands);
  }

  test('статус из черновика; unknown — не выбран', () async {
    final (bloc, _) = await opened(filled);
    expect(bloc.state.form.status, EnforcementStatus.active);
    await bloc.close();

    final (unknown, _) = await opened(
      const IntakeDraft(
        enforcement: EnforcementDraft(status: EnforcementStatus.unknown),
      ),
    );
    expect(unknown.state.form.status, isNull);
    await unknown.close();
  });

  test('без выбора «Дальше» — ошибка у поля и прокрутка', () async {
    final (bloc, commands) = await opened(const IntakeDraft());

    bloc.add(const StatusSubmittedEvent());
    await pumpEventQueue();

    expect(bloc.state.errors, {StatusField.status: IntakeError.statusMissing});
    expect(commands.single, isA<IntakeScrollToFieldCommand>());
    verifyNever(() => mocks.saveStatus(any()));
    await bloc.close();
  });

  test('первый выбор — без диалога: сохранено, дальше по анкете', () async {
    final (bloc, commands) = await opened(const IntakeDraft());

    bloc
      ..add(const StatusSelectedEvent(EnforcementStatus.closed))
      ..add(const StatusSubmittedEvent());
    await pumpEventQueue();

    expect(commands.single, isA<IntakeStepSavedCommand>());
    expect(session.draft.enforcement.status, EnforcementStatus.closed);
    expect(session.formOf<StatusForm>()?.status, EnforcementStatus.closed);
    await bloc.close();
  });

  test('тот же статус — без диалога', () async {
    final (bloc, commands) = await opened(filled);

    bloc.add(const StatusSubmittedEvent());
    await pumpEventQueue();

    expect(commands.single, isA<IntakeStepSavedCommand>());
    await bloc.close();
  });

  test('смена в заполненной анкете — диалог, «Отмена» — ничего', () async {
    final (bloc, commands) = await opened(filled);

    bloc
      ..add(const StatusSelectedEvent(EnforcementStatus.notOpened))
      ..add(const StatusSubmittedEvent());
    await pumpEventQueue();

    expect(commands.single, isA<IntakeConfirmStatusChangeCommand>());

    bloc.add(const StatusChangeAnsweredEvent(isConfirmed: false));
    await pumpEventQueue();

    verifyNever(() => mocks.saveStatus(any()));
    expect(session.draft, filled);
    // Чип и сессия — прежний статус: экран не расходится с черновиком.
    expect(bloc.state.form.status, EnforcementStatus.active);
    expect(session.formOf<StatusForm>()?.status, EnforcementStatus.active);
    await bloc.close();
  });

  test('смена подтверждена — S4.6 стёрт, его форма забыта', () async {
    final (bloc, commands) = await opened(filled);
    session.keep(const DebtorForm());

    bloc
      ..add(const StatusSelectedEvent(EnforcementStatus.closed))
      ..add(const StatusSubmittedEvent())
      ..add(const StatusChangeAnsweredEvent(isConfirmed: true));
    await pumpEventQueue();

    expect(commands.last, isA<IntakeStepSavedCommand>());
    expect(session.draft.enforcement.status, EnforcementStatus.closed);
    expect(session.draft.debtor, const DebtorDraft());
    expect(session.draft.isCompleted(IntakeStep.debtor), isFalse);
    expect(session.formOf<DebtorForm>(), isNull);
    await bloc.close();
  });

  test('смена без пройденных зависимых шагов — без диалога', () async {
    final (bloc, commands) = await opened(
      const IntakeDraft(
        completedSteps: {IntakeStep.status, IntakeStep.parties},
        enforcement: EnforcementDraft(status: EnforcementStatus.active),
      ),
    );

    bloc
      ..add(const StatusSelectedEvent(EnforcementStatus.notOpened))
      ..add(const StatusSubmittedEvent());
    await pumpEventQueue();

    expect(commands.single, isA<IntakeStepSavedCommand>());
    await bloc.close();
  });

  test('черновик не записался — тост, сессия прежняя', () async {
    when(() => mocks.saveStatus(any())).thenAnswer(
      (_) async => Result.failure(
        IntakeDraftNotSavedFailure(cause: Exception('keychain')),
      ),
    );
    final (bloc, commands) = await opened(const IntakeDraft());

    bloc
      ..add(const StatusSelectedEvent(EnforcementStatus.active))
      ..add(const StatusSubmittedEvent());
    await pumpEventQueue();

    expect(commands.single, isA<IntakeDraftNotSavedCommand>());
    expect(session.draft, const IntakeDraft());
    await bloc.close();
  });
}
