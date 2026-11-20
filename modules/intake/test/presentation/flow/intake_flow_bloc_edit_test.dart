import 'dart:async';

import 'package:alimony_core/alimony_core.dart';
import 'package:case_data/case_data.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intake/domain/entities/case_edit_draft.dart';
import 'package:intake/domain/entities/enforcement_draft.dart';
import 'package:intake/domain/entities/intake_draft.dart';
import 'package:intake/domain/entities/intake_step.dart';
import 'package:intake/domain/entities/intake_target.dart';
import 'package:intake/domain/usecases/load_case_edit_draft_use_case.dart';
import 'package:intake/domain/usecases/submit_case_edit_use_case.dart';
import 'package:intake/presentation/flow/bloc/intake_flow_bloc.dart';
import 'package:intake/presentation/flow/intake_session.dart';
import 'package:mocktail/mocktail.dart';

import '../../support/commands.dart';
import '../../support/intake_mocks.dart';

/// Анкета готового дела (D84): вход загрузкой дела, один патч в конце.
void main() {
  late IntakeMocks mocks;
  late IntakeSession session;

  const target = IntakeCaseEdit(
    caseId: 'case-1',
    caseTitle: 'Дело о взыскании алиментов',
  );

  /// Черновик, как его отдаёт загрузка: «не возбуждено», ответа о листе нет.
  const loaded = IntakeDraft(
    enforcement: EnforcementDraft(
      status: EnforcementStatus.notOpened,
      region: '77',
    ),
  );

  /// Дело, каким оно пришло: «Окончено».
  const loadedCase = CaseEditDraft(
    baseline: IntakeDraft(
      enforcement: EnforcementDraft(
        status: EnforcementStatus.closed,
        region: '77',
      ),
    ),
    draft: loaded,
  );

  setUpAll(() {
    registerFallbackValue(const EmptyUseCaseParams());
    registerFallbackValue(
      const LoadCaseEditDraftParams(
        caseId: 'case-1',
        status: EnforcementStatus.notOpened,
      ),
    );
    registerFallbackValue(
      const SubmitCaseEditParams(
        caseId: 'case-1',
        baseline: IntakeDraft(),
        draft: IntakeDraft(),
      ),
    );
  });

  setUp(() {
    mocks = IntakeMocks();
    session = IntakeSession();
    when(() => mocks.loadCaseDraft(any())).thenAnswer(
      (_) async => const Result<AppFailure, CaseEditDraft>.success(loadedCase),
    );
    when(() => mocks.submitCaseEdit(any()))
        .thenAnswer((_) async => const Result<AppFailure, void>.success(null));
  });

  tearDown(() => mocks.syncService.dispose());

  IntakeFlowBloc build() => IntakeFlowBloc(
    readDraft: mocks.readDraft,
    syncDraft: mocks.syncDraft,
    syncService: mocks.syncService,
    session: session,
    loadCaseDraft: mocks.loadCaseDraft,
    submitCaseEdit: mocks.submitCaseEdit,
    target: target,
  );

  Future<(IntakeFlowBloc, List<IntakeFlowCommand>)> opened() async {
    final bloc = build();
    final commands = recordCommands(bloc);
    bloc.add(const IntakeFlowStartedEvent());
    await pumpEventQueue();

    return (bloc, commands);
  }

  /// Анкета на последнем шаге ветки «Да» — шаг статуса сохранён с ответом.
  Future<(IntakeFlowBloc, List<IntakeFlowCommand>)> onLastStep() async {
    final (bloc, commands) = await opened();
    session.draft = const IntakeDraft(
      step: IntakeStep.enforcement,
      completedSteps: {IntakeStep.status, IntakeStep.enforcement},
      enforcement: EnforcementDraft(
        status: EnforcementStatus.notOpened,
        writSent: true,
      ),
    );
    bloc.add(const IntakeStepSavedEvent(IntakeStep.status));
    await pumpEventQueue();
    expect(bloc.state.step, IntakeStep.enforcement);

    return (bloc, commands);
  }

  test('вход: дело грузится, анкета — на шаге статуса, черновика устройства и повторов отправки нет', () async {
    final (bloc, _) = await opened();

    expect(bloc.state.status, IntakeFlowStatus.opened);
    expect(bloc.state.step, IntakeStep.status);
    expect(bloc.state.enforcementStatus, EnforcementStatus.notOpened);
    expect(bloc.state.route.count, 4);
    expect(session.draft, loaded);
    verify(
      () => mocks.loadCaseDraft(
        const LoadCaseEditDraftParams(
          caseId: 'case-1',
          status: EnforcementStatus.notOpened,
        ),
      ),
    ).called(1);
    verifyNever(() => mocks.readDraft(any()));

    await bloc.close();
    verifyNever(() => mocks.syncDraft(any()));
    expect(mocks.syncService.syncCalls, 0);
  });

  test('дело не загрузилось — «Повторить» грузит заново', () async {
    when(() => mocks.loadCaseDraft(any())).thenAnswer(
      (_) async => const Result<AppFailure, CaseEditDraft>.failure(
        NoConnectionFailure(),
      ),
    );
    final (bloc, _) = await opened();

    expect(bloc.state.status, IntakeFlowStatus.loadFailed);
    expect(bloc.state.loadError, IntakeLoadError.offline);

    when(() => mocks.loadCaseDraft(any())).thenAnswer(
      (_) async => const Result<AppFailure, CaseEditDraft>.success(loadedCase),
    );
    bloc.add(const IntakeLoadRetriedEvent());
    await pumpEventQueue();

    expect(bloc.state.status, IntakeFlowStatus.opened);
    await bloc.close();
  });

  test('сервер не ответил — loadFailed server', () async {
    when(() => mocks.loadCaseDraft(any())).thenAnswer(
      (_) async => const Result<AppFailure, CaseEditDraft>.failure(
        ServerFailure<String>(model: 'boom', statusCode: 500),
      ),
    );
    final (bloc, _) = await opened();

    expect(bloc.state.loadError, IntakeLoadError.server);
    await bloc.close();
  });

  test('дела нет — «Дело удалено»', () async {
    when(() => mocks.loadCaseDraft(any())).thenAnswer(
      (_) async => const Result<AppFailure, CaseEditDraft>.failure(
        CaseNotFoundFailure(),
      ),
    );
    final (bloc, commands) = await opened();

    expect(bloc.state.status, IntakeFlowStatus.caseGone);
    expect(commands.single, isA<IntakeCaseGoneCommand>());
    await bloc.close();
  });

  test('последний шаг — один патч черновиком сессии, затем ситуация', () async {
    final (bloc, commands) = await onLastStep();

    bloc.add(const IntakeStepSavedEvent(IntakeStep.enforcement));
    await pumpEventQueue();

    final params =
        verify(() => mocks.submitCaseEdit(captureAny())).captured.single
            as SubmitCaseEditParams;
    expect(params.caseId, 'case-1');
    expect(params.baseline, loadedCase.baseline);
    expect(params.draft, session.draft);
    expect(commands.last, isA<IntakeOpenSituationCommand>());
    expect(bloc.state.isSubmitting, isFalse);
    await bloc.close();
  });

  test('патч не ушёл без сети — тост с «Повторить», анкета на месте; «Повторить» шлёт снова', () async {
    when(() => mocks.submitCaseEdit(any())).thenAnswer(
      (_) async =>
          const Result<AppFailure, void>.failure(NoConnectionFailure()),
    );
    final (bloc, commands) = await onLastStep();

    bloc.add(const IntakeStepSavedEvent(IntakeStep.enforcement));
    await pumpEventQueue();

    final failed = commands.last as IntakeEditFailedCommand;
    expect(failed.isOffline, isTrue);
    expect(failed.canRetry, isTrue);
    expect(bloc.state.step, IntakeStep.enforcement);
    expect(commands.whereType<IntakeOpenSituationCommand>(), isEmpty);

    when(() => mocks.submitCaseEdit(any()))
        .thenAnswer((_) async => const Result<AppFailure, void>.success(null));
    bloc.add(const IntakeEditRetriedEvent());
    await pumpEventQueue();

    verify(() => mocks.submitCaseEdit(any())).called(2);
    expect(commands.last, isA<IntakeOpenSituationCommand>());
    await bloc.close();
  });

  test('5xx — тост с «Повторить», 422 — без повтора', () async {
    when(() => mocks.submitCaseEdit(any())).thenAnswer(
      (_) async => const Result<AppFailure, void>.failure(
        ServerFailure<String>(model: 'boom', statusCode: 503),
      ),
    );
    final (bloc, commands) = await onLastStep();

    bloc.add(const IntakeStepSavedEvent(IntakeStep.enforcement));
    await pumpEventQueue();
    final server = commands.last as IntakeEditFailedCommand;
    expect((server.isOffline, server.canRetry), (false, true));

    when(() => mocks.submitCaseEdit(any())).thenAnswer(
      (_) async => Result<AppFailure, void>.failure(
        FieldValidationFailure(
          fields: const ['enforcement.region'],
          fieldMessages: const {},
        ),
      ),
    );
    bloc.add(const IntakeEditRetriedEvent());
    await pumpEventQueue();
    final rejected = commands.last as IntakeEditFailedCommand;
    expect((rejected.isOffline, rejected.canRetry), (false, false));
    await bloc.close();
  });

  test('409 case_archived — тост и назад к делу', () async {
    when(() => mocks.submitCaseEdit(any())).thenAnswer(
      (_) async =>
          const Result<AppFailure, void>.failure(CaseArchivedFailure()),
    );
    final (bloc, commands) = await onLastStep();

    bloc.add(const IntakeStepSavedEvent(IntakeStep.enforcement));
    await pumpEventQueue();

    expect(commands.last, isA<IntakeEditCaseArchivedCommand>());
    await bloc.close();
  });

  test('пока патч в полёте — ни кнопка, ни «назад»', () async {
    final pending = Completer<Result<AppFailure, void>>();
    when(() => mocks.submitCaseEdit(any())).thenAnswer((_) => pending.future);
    final (bloc, commands) = await onLastStep();

    bloc.add(const IntakeStepSavedEvent(IntakeStep.enforcement));
    await pumpEventQueue();
    expect(bloc.state.isSubmitting, isTrue);
    expect(bloc.state.isBusy, isTrue);

    final before = commands.length;
    bloc
      ..add(const IntakeActionTappedEvent())
      ..add(const IntakeBackRequestedEvent());
    await pumpEventQueue();
    expect(commands.length, before);
    expect(bloc.state.step, IntakeStep.enforcement);

    pending.complete(const Result<AppFailure, void>.success(null));
    await pumpEventQueue();
    expect(commands.last, isA<IntakeOpenSituationCommand>());
    await bloc.close();
  });
}
