import 'package:alimony_core/alimony_core.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intake/domain/entities/enforcement_draft.dart';
import 'package:intake/domain/entities/intake_draft.dart';
import 'package:intake/domain/entities/intake_step.dart';
import 'package:intake/domain/usecases/save_intake_step_use_case.dart';
import 'package:intake/presentation/enforcement/bloc/enforcement_bloc.dart';
import 'package:intake/presentation/enforcement/enforcement_form.dart';
import 'package:intake/presentation/flow/intake_session.dart';
import 'package:intake/presentation/shared/intake_error.dart';
import 'package:intake/presentation/shared/intake_step_command.dart';
import 'package:intake/presentation/shared/intake_step_saver.dart';
import 'package:mocktail/mocktail.dart';

import '../../support/commands.dart';
import '../../support/intake_mocks.dart';

void main() {
  late IntakeMocks mocks;
  late IntakeSession session;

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
    session = IntakeSession();
  });

  EnforcementBloc build() => EnforcementBloc(
    session: session,
    saver: IntakeStepSaver(saveStep: mocks.saveStep, session: session),
    clock: mocks.clock,
  );

  test('форма из сессии приводится к статусу шага 1 (D73)', () {
    session
      ..keep(const EnforcementForm(number: '12-ИП', openedAt: '01.02.2024'))
      ..draft = const IntakeDraft(
        enforcement: EnforcementDraft(status: EnforcementStatus.notOpened),
      );

    final bloc = build();
    addTearDown(bloc.close);

    expect(
      bloc.state.form,
      const EnforcementForm(status: EnforcementStatus.notOpened),
    );
  });

  // Форма из сессии приводится к ответу шага 1.
  test('ответ о листе (D84): «да» стирает ОСП и «Что известно…»', () {
    session
      ..keep(
        const EnforcementForm(
          status: EnforcementStatus.notOpened,
          writSent: false,
          region: '86',
          ospName: 'ОСП по г. Нефтеюганску',
          knownInfo: 'Работает вахтой',
        ),
      )
      ..draft = const IntakeDraft(
        enforcement: EnforcementDraft(
          status: EnforcementStatus.notOpened,
          writSent: true,
        ),
      );

    final bloc = build();
    addTearDown(bloc.close);

    expect(
      bloc.state.form,
      const EnforcementForm(
        status: EnforcementStatus.notOpened,
        writSent: true,
      ),
    );
  });

  test('ответ о листе — с шага 1: «нет» в черновике стирает способ и дату', () {
    session
      ..keep(
        const EnforcementForm(
          status: EnforcementStatus.notOpened,
          writSent: true,
          writChannel: SubmissionChannel.post,
          writReceivedAt: '01.09.2026',
        ),
      )
      ..draft = const IntakeDraft(
        enforcement: EnforcementDraft(
          status: EnforcementStatus.notOpened,
          writSent: false,
        ),
      );

    final bloc = build();
    addTearDown(bloc.close);

    expect(
      bloc.state.form,
      const EnforcementForm(
        status: EnforcementStatus.notOpened,
        writSent: false,
      ),
    );
  });

  blocTest<EnforcementBloc, EnforcementState>(
    '«Подача листа» «Да»: способ снимает ошибку способа',
    build: build,
    seed: () => const EnforcementState(
      form: EnforcementForm(
        status: EnforcementStatus.notOpened,
        writSent: true,
      ),
      errors: {
        EnforcementField.writChannel: IntakeError.writChannelMissing,
        EnforcementField.writReceivedAt: IntakeError.submittedAtMissing,
      },
    ),
    act: (bloc) => bloc.add(
      const EnforcementWritChannelChangedEvent(SubmissionChannel.inPerson),
    ),
    expect: () => const <EnforcementState>[
      EnforcementState(
        form: EnforcementForm(
          status: EnforcementStatus.notOpened,
          writSent: true,
          writChannel: SubmissionChannel.inPerson,
        ),
        errors: {
          EnforcementField.writReceivedAt: IntakeError.submittedAtMissing,
        },
      ),
    ],
  );

  blocTest<EnforcementBloc, EnforcementState>(
    'вопросы окончания — в форму',
    build: build,
    seed: () => const EnforcementState(
      form: EnforcementForm(status: EnforcementStatus.closed),
    ),
    act: (bloc) => bloc
      ..add(const EnforcementClosedReasonChangedEvent(ClosedReason.impossible))
      ..add(const EnforcementWritLostChangedEvent(WritLost.bailiffs))
      ..add(const EnforcementClosingOrderChangedEvent(YesNoUnknown.no)),
    expect: () => const <EnforcementState>[
      EnforcementState(
        form: EnforcementForm(
          status: EnforcementStatus.closed,
          closedReason: ClosedReason.impossible,
        ),
      ),
      EnforcementState(
        form: EnforcementForm(
          status: EnforcementStatus.closed,
          closedReason: ClosedReason.impossible,
          writLost: WritLost.bailiffs,
        ),
      ),
      EnforcementState(
        form: EnforcementForm(
          status: EnforcementStatus.closed,
          closedReason: ClosedReason.impossible,
          writLost: WritLost.bailiffs,
          closingOrderOnHand: YesNoUnknown.no,
        ),
      ),
    ],
  );

  blocTest<EnforcementBloc, EnforcementState>(
    'чипы постановления → YesNoUnknown, «Примерная» — в форму',
    build: build,
    act: (bloc) => bloc
      ..add(const EnforcementCalcOrderChangedEvent(YesNoUnknown.unknown))
      ..add(const EnforcementDebtApproximateChangedEvent(isApproximate: true)),
    expect: () => const <EnforcementState>[
      EnforcementState(
        form: EnforcementForm(hasCalcOrder: YesNoUnknown.unknown),
      ),
      EnforcementState(
        form: EnforcementForm(
          hasCalcOrder: YesNoUnknown.unknown,
          isDebtApproximate: true,
        ),
      ),
    ],
    verify: (_) => expect(
      session.formOf<EnforcementForm>()?.hasCalcOrder,
      YesNoUnknown.unknown,
    ),
  );

  blocTest<EnforcementBloc, EnforcementState>(
    'ОСП вручную — в форму и в сессию',
    build: build,
    act: (bloc) => bloc
      ..add(const EnforcementTextChangedEvent(EnforcementField.ospName, 'ОСП'))
      ..add(
        const EnforcementTextChangedEvent(
          EnforcementField.ospAddress,
          'Москва',
        ),
      ),
    expect: () => const <EnforcementState>[
      EnforcementState(form: EnforcementForm(ospName: 'ОСП')),
      EnforcementState(
        form: EnforcementForm(ospName: 'ОСП', ospAddress: 'Москва'),
      ),
    ],
    verify: (_) =>
        expect(session.formOf<EnforcementForm>()?.ospAddress, 'Москва'),
  );

  test(
    'шаг с суммой и регионом проходит «Дальше» — статус по умолчанию',
    () async {
      when(
        () => mocks.saveStep(any()),
      ).thenAnswer((_) async => const Result<AppFailure, void>.success(null));
      session.keep(const EnforcementForm(region: '77', debtAmount: '1'));
      final bloc = build();
      final commands = recordCommands(bloc);

      bloc.add(const EnforcementSubmittedEvent());
      await pumpEventQueue();

      final params =
          verify(() => mocks.saveStep(captureAny())).captured.single
              as SaveIntakeStepParams;
      expect(params.step, IntakeStep.enforcement);
      expect(params.draft.enforcement.status, EnforcementStatus.active);
      expect(commands.single, isA<IntakeStepSavedCommand>());
      await bloc.close();
    },
  );

  test('«Дальше» с неверной суммой — прокрутка к ней', () async {
    session.keep(const EnforcementForm(region: '77', debtAmount: '15к'));
    final bloc = build();
    final commands = recordCommands(bloc);

    bloc.add(const EnforcementSubmittedEvent());
    await pumpEventQueue();

    expect(
      (commands.single as IntakeScrollToFieldCommand).field,
      EnforcementField.debtAmount,
    );
    verifyNever(() => mocks.saveStep(any()));
    await bloc.close();
  });

  test(
    '«Дальше» с пустой суммой — ошибка, прокрутка, не сохраняется',
    () async {
      session.keep(const EnforcementForm(region: '77'));
      final bloc = build();
      final commands = recordCommands(bloc);

      bloc.add(const EnforcementSubmittedEvent());
      await pumpEventQueue();

      expect(
        bloc.state.errorOf(EnforcementField.debtAmount),
        IntakeError.debtAmountRequired,
      );
      expect(
        (commands.single as IntakeScrollToFieldCommand).field,
        EnforcementField.debtAmount,
      );
      verifyNever(() => mocks.saveStep(any()));
      await bloc.close();
    },
  );

  test(
    '«Дальше» без региона — ошибка у него, прокрутка к нему (D67)',
    () async {
      session.keep(const EnforcementForm(debtAmount: '1'));
      final bloc = build();
      final commands = recordCommands(bloc);

      bloc.add(const EnforcementSubmittedEvent());
      await pumpEventQueue();

      expect(
        bloc.state.errorOf(EnforcementField.region),
        IntakeError.regionMissing,
      );
      expect(
        (commands.single as IntakeScrollToFieldCommand).field,
        EnforcementField.region,
      );
      verifyNever(() => mocks.saveStep(any()));
      await bloc.close();
    },
  );

  blocTest<EnforcementBloc, EnforcementState>(
    'выбор региона снимает его ошибку (D67)',
    build: build,
    seed: () => const EnforcementState(
      form: EnforcementForm(debtAmount: '1'),
      errors: {EnforcementField.region: IntakeError.regionMissing},
    ),
    act: (bloc) => bloc.add(const EnforcementRegionChangedEvent('77')),
    expect: () => const <EnforcementState>[
      EnforcementState(
        form: EnforcementForm(region: '77', debtAmount: '1'),
      ),
    ],
  );

  blocTest<EnforcementBloc, EnforcementState>(
    'ФССП, регион и «запрашивали» — в форму и в сессию',
    build: build,
    act: (bloc) => bloc
      ..add(const EnforcementFsspCheckedChangedEvent(YesNoUnknown.no))
      ..add(const EnforcementRegionChangedEvent('77'))
      ..add(const EnforcementCalcOrderChangedEvent(YesNoUnknown.no))
      ..add(const EnforcementCalcRequestedChangedEvent(YesNoUnknown.yes))
      ..add(const EnforcementRegionChangedEvent(null)),
    skip: 4,
    expect: () => const <EnforcementState>[
      EnforcementState(
        form: EnforcementForm(
          inFsspDatabase: YesNoUnknown.no,
          hasCalcOrder: YesNoUnknown.no,
          calcRequested: YesNoUnknown.yes,
        ),
      ),
    ],
    verify: (_) => expect(
      session.formOf<EnforcementForm>()?.calcRequested,
      YesNoUnknown.yes,
    ),
  );

  blocTest<EnforcementBloc, EnforcementState>(
    'смена ответа о постановлении снимает ошибку даты постановления',
    build: build,
    seed: () => const EnforcementState(
      form: EnforcementForm(
        hasCalcOrder: YesNoUnknown.yes,
        calcDate: '31.02.2024',
      ),
      errors: {EnforcementField.calcDate: IntakeError.dateInvalid},
    ),
    act: (bloc) =>
        bloc.add(const EnforcementCalcOrderChangedEvent(YesNoUnknown.no)),
    expect: () => const <EnforcementState>[
      EnforcementState(form: EnforcementForm(hasCalcOrder: YesNoUnknown.no)),
    ],
  );

  blocTest<EnforcementBloc, EnforcementState>(
    '«По сегодня» стирает «По» и снимает его ошибку',
    build: build,
    seed: () => const EnforcementState(
      form: EnforcementForm(debtPeriodFrom: '01.01.2023', debtPeriodTo: '1'),
      errors: {EnforcementField.debtPeriodTo: IntakeError.dateInvalid},
    ),
    act: (bloc) =>
        bloc.add(const EnforcementPeriodToTodayChangedEvent(isToToday: true)),
    expect: () => const <EnforcementState>[
      EnforcementState(
        form: EnforcementForm(
          debtPeriodFrom: '01.01.2023',
          isDebtPeriodToToday: true,
        ),
      ),
    ],
  );
}
