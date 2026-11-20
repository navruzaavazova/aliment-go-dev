import 'package:alimony_core/alimony_core.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intake/domain/entities/debtor_draft.dart';
import 'package:intake/domain/entities/enforcement_draft.dart';
import 'package:intake/domain/entities/intake_draft.dart';
import 'package:intake/domain/entities/intake_step.dart';
import 'package:intake/domain/entities/parties_draft.dart';
import 'package:intake/domain/failures/intake_failure.dart';
import 'package:intake/domain/usecases/save_intake_status_use_case.dart';
import 'package:intake/presentation/debtor/debtor_form.dart';
import 'package:intake/presentation/enforcement/enforcement_form.dart';
import 'package:intake/presentation/flow/intake_session.dart';
import 'package:intake/presentation/parties/parties_form.dart';
import 'package:intake/presentation/shared/intake_error.dart';
import 'package:intake/presentation/shared/intake_step_command.dart';
import 'package:intake/presentation/status/bloc/status_bloc.dart';
import 'package:intake/presentation/status/status_form.dart';
import 'package:intake/presentation/writ/writ_form.dart';
import 'package:mocktail/mocktail.dart';

import '../../support/commands.dart';
import '../../support/intake_mocks.dart';
import '../../support/save_status_stub.dart';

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

      return Result.success(savedStatusDraft(params));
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
      ..add(const StatusSelectedEvent(EnforcementStatus.closed))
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
      ..add(const StatusSelectedEvent(EnforcementStatus.closed))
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

  group('вопрос о листе при «не возбуждено» (D84)', () {
    const notOpenedSent = IntakeDraft(
      completedSteps: {IntakeStep.status, IntakeStep.enforcement},
      enforcement: EnforcementDraft(
        status: EnforcementStatus.notOpened,
        writSent: true,
      ),
    );

    test('без ответа «Дальше» — ошибка у раскрытия и прокрутка', () async {
      final (bloc, commands) = await opened(const IntakeDraft());

      bloc
        ..add(const StatusSelectedEvent(EnforcementStatus.notOpened))
        ..add(const StatusSubmittedEvent());
      await pumpEventQueue();

      expect(bloc.state.errors, {
        StatusField.writSent: IntakeError.writSentMissing,
      });
      expect(
        (commands.single as IntakeScrollToFieldCommand).field,
        StatusField.writSent,
      );
      verifyNever(() => mocks.saveStatus(any()));
      await bloc.close();
    });

    test('ответ снимает ошибку; маршрут формы — по ответу', () async {
      final (bloc, _) = await opened(const IntakeDraft());

      bloc
        ..add(const StatusSelectedEvent(EnforcementStatus.notOpened))
        ..add(const StatusSubmittedEvent());
      await pumpEventQueue();
      expect(bloc.state.form.route.count, 4);

      bloc.add(const StatusWritSentSelectedEvent(isSent: true));
      await pumpEventQueue();

      expect(bloc.state.errors, isEmpty);
      expect(bloc.state.form.route.count, 2);
      await bloc.close();
    });

    test('другой статус снимает ответ и его ошибку', () async {
      final (bloc, _) = await opened(const IntakeDraft());

      bloc
        ..add(const StatusSelectedEvent(EnforcementStatus.notOpened))
        ..add(const StatusSubmittedEvent())
        ..add(const StatusSelectedEvent(EnforcementStatus.closed));
      await pumpEventQueue();

      expect(bloc.state.errors, isEmpty);
      expect(bloc.state.form.writSent, isNull);
      expect(bloc.state.form.route.count, 5);
      await bloc.close();
    });

    test('первый ответ — без диалога, ответ уходит в сохранение', () async {
      final (bloc, commands) = await opened(const IntakeDraft());

      bloc
        ..add(const StatusSelectedEvent(EnforcementStatus.notOpened))
        ..add(const StatusWritSentSelectedEvent(isSent: true))
        ..add(const StatusSubmittedEvent());
      await pumpEventQueue();

      expect(commands.single, isA<IntakeStepSavedCommand>());
      final params =
          verify(() => mocks.saveStatus(captureAny())).captured.single
              as SaveIntakeStatusParams;
      expect(params.writSent, isTrue);
      expect(session.draft.route.count, 2);
      expect(session.draft.step, IntakeStep.enforcement);
      await bloc.close();
    });

    test('смена ответа после пройденного шага — «Сменить ответ?», «Отмена» — ничего', () async {
      final (bloc, commands) = await opened(notOpenedSent);

      bloc
        ..add(const StatusWritSentSelectedEvent(isSent: false))
        ..add(const StatusSubmittedEvent());
      await pumpEventQueue();

      expect(commands.single, isA<IntakeConfirmWritAnswerChangeCommand>());

      bloc.add(const StatusChangeAnsweredEvent(isConfirmed: false));
      await pumpEventQueue();

      verifyNever(() => mocks.saveStatus(any()));
      expect(bloc.state.form.writSent, isTrue);
      expect(session.draft, notOpenedSent);
      await bloc.close();
    });

    test(
      '«Нет» → «Да» подтверждено: стороны и ИД стёрты, их формы забыты',
      () async {
        const notSent = IntakeDraft(
          completedSteps: {IntakeStep.status, IntakeStep.parties},
          parties: PartiesDraft(creditorFullName: 'Иванова Мария'),
          enforcement: EnforcementDraft(
            status: EnforcementStatus.notOpened,
            writSent: false,
          ),
        );
        final (bloc, commands) = await opened(notSent);
        session
          ..keep(const PartiesForm(creditorFullName: 'Иванова Мария'))
          ..keep(const WritForm(number: 'ФС 1'));

        bloc
          ..add(const StatusWritSentSelectedEvent(isSent: true))
          ..add(const StatusSubmittedEvent())
          ..add(const StatusChangeAnsweredEvent(isConfirmed: true));
        await pumpEventQueue();

        expect(commands.first, isA<IntakeConfirmWritAnswerChangeCommand>());
        expect(commands.last, isA<IntakeStepSavedCommand>());
        expect(session.draft.parties, const PartiesDraft());
        expect(session.draft.isCompleted(IntakeStep.parties), isFalse);
        expect(session.formOf<PartiesForm>(), isNull);
        expect(session.formOf<WritForm>(), isNull);
        await bloc.close();
      },
    );

    group('черновик «не возбуждено» без ответа с пройденными сторонами (до AG-0048)', () {
      const legacy = IntakeDraft(
        completedSteps: {IntakeStep.status, IntakeStep.parties},
        parties: PartiesDraft(creditorFullName: 'Иванова Мария'),
        enforcement: EnforcementDraft(status: EnforcementStatus.notOpened),
      );

      test(
        'первый ответ «Нет» — маршрут тот же, стирать нечего: без диалога',
        () async {
          final (bloc, commands) = await opened(legacy);

          bloc
            ..add(const StatusWritSentSelectedEvent(isSent: false))
            ..add(const StatusSubmittedEvent());
          await pumpEventQueue();

          expect(commands.single, isA<IntakeStepSavedCommand>());
          expect(session.draft.enforcement.writSent, isFalse);
          expect(session.draft.parties, legacy.parties);
          await bloc.close();
        },
      );

      test('первый ответ «Да» стирает стороны — «Сменить ответ?»', () async {
        final (bloc, commands) = await opened(legacy);

        bloc
          ..add(const StatusWritSentSelectedEvent(isSent: true))
          ..add(const StatusSubmittedEvent());
        await pumpEventQueue();

        expect(commands.single, isA<IntakeConfirmWritAnswerChangeCommand>());
        verifyNever(() => mocks.saveStatus(any()));
        await bloc.close();
      });
    });

    test('смена ответа без пройденных шагов — без диалога', () async {
      final (bloc, commands) = await opened(
        const IntakeDraft(
          completedSteps: {IntakeStep.status},
          enforcement: EnforcementDraft(
            status: EnforcementStatus.notOpened,
            writSent: true,
          ),
        ),
      );

      bloc
        ..add(const StatusWritSentSelectedEvent(isSent: false))
        ..add(const StatusSubmittedEvent());
      await pumpEventQueue();

      expect(commands.single, isA<IntakeStepSavedCommand>());
      expect(session.draft.enforcement.writSent, isFalse);
      await bloc.close();
    });
  });

  group('анкета готового дела (D84, повторное ревью AG-0048)', () {
    /// Дело «Окончено» — как пришло.
    const baseline = IntakeDraft(
      parties: PartiesDraft(
        creditorFullName: 'Иванова Мария',
        creditorPhone: '+79001234567',
      ),
      enforcement: EnforcementDraft(
        status: EnforcementStatus.closed,
        region: '77',
        ospName: 'ОСП по ЦАО',
      ),
    );

    /// Правка в ветке «Нет», пройдены стороны.
    const editNo = IntakeDraft(
      completedSteps: {IntakeStep.status, IntakeStep.parties},
      parties: PartiesDraft(
        creditorFullName: 'Иванова Мария',
        creditorPhone: '+79001234567',
      ),
      enforcement: EnforcementDraft(
        status: EnforcementStatus.notOpened,
        writSent: false,
        region: '77',
        ospName: 'ОСП по ЦАО',
      ),
    );

    StatusBloc buildEdit() => StatusBloc(
      session: session,
      saveStatus: mocks.saveStatus,
      clock: mocks.clock,
      statuses: const [EnforcementStatus.notOpened],
    );

    Future<(StatusBloc, List<IntakeStepCommand>)> openedEdit(
      IntakeDraft draft,
    ) async {
      session.restore(draft, caseBaseline: baseline);
      final bloc = buildEdit();

      return (bloc, recordCommands(bloc));
    }

    test('другой статус не выбирается — остаётся целевой', () async {
      final (bloc, _) = await openedEdit(
        const IntakeDraft(
          enforcement: EnforcementDraft(status: EnforcementStatus.notOpened),
        ),
      );

      bloc
        ..add(const StatusSelectedEvent(EnforcementStatus.active))
        ..add(const StatusSelectedEvent(EnforcementStatus.closed));
      await pumpEventQueue();

      expect(bloc.state.form.status, EnforcementStatus.notOpened);
      expect(session.formOf<StatusForm>(), isNull);
      await bloc.close();
    });

    test('«Нет» → «Да» с пройденными сторонами — без диалога: стороны в черновике остаются, дело уходит в сохранение', () async {
      final (bloc, commands) = await openedEdit(editNo);

      bloc
        ..add(const StatusWritSentSelectedEvent(isSent: true))
        ..add(const StatusSubmittedEvent());
      await pumpEventQueue();

      expect(commands.single, isA<IntakeStepSavedCommand>());
      final params =
          verify(() => mocks.saveStatus(captureAny())).captured.single
              as SaveIntakeStatusParams;
      expect(params.caseBaseline, baseline);
      expect(session.draft.parties, editNo.parties);
      expect(session.draft.enforcement.region, isNull);
      await bloc.close();
    });

    test('«Да» → «Нет»: ОСП из дела, введённое на S4.4 забыто', () async {
      final (bloc, _) = await openedEdit(editNo);
      session.keep(const EnforcementForm(ospName: 'Другой отдел'));

      bloc
        ..add(const StatusWritSentSelectedEvent(isSent: true))
        ..add(const StatusSubmittedEvent());
      await pumpEventQueue();
      expect(session.formOf<EnforcementForm>(), isNull);

      session.keep(const EnforcementForm(writReceivedAt: '12.11.2026'));
      bloc
        ..add(const StatusWritSentSelectedEvent(isSent: false))
        ..add(const StatusSubmittedEvent());
      await pumpEventQueue();

      expect(session.formOf<EnforcementForm>(), isNull);
      expect(session.draft.enforcement.region, '77');
      expect(session.draft.enforcement.ospName, 'ОСП по ЦАО');
      expect(session.draft.parties, editNo.parties);
      await bloc.close();
    });

    test('пройдена «Подача листа» (патч не ушёл) — смена ветки спрашивает «Сменить ответ?»', () async {
      final (bloc, commands) = await openedEdit(
        editNo.copyWith(
          completedSteps: {...editNo.completedSteps, IntakeStep.enforcement},
        ),
      );

      bloc
        ..add(const StatusWritSentSelectedEvent(isSent: true))
        ..add(const StatusSubmittedEvent());
      await pumpEventQueue();

      expect(commands.single, isA<IntakeConfirmWritAnswerChangeCommand>());
      verifyNever(() => mocks.saveStatus(any()));
      await bloc.close();
    });
  });
}
