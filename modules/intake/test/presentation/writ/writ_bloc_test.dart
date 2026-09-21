import 'package:alimony_core/alimony_core.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intake/domain/entities/intake_draft.dart';
import 'package:intake/domain/entities/intake_step.dart';
import 'package:intake/domain/usecases/save_intake_step_use_case.dart';
import 'package:intake/presentation/flow/intake_session.dart';
import 'package:intake/presentation/shared/intake_error.dart';
import 'package:intake/presentation/shared/intake_step_command.dart';
import 'package:intake/presentation/shared/intake_step_saver.dart';
import 'package:intake/presentation/writ/bloc/writ_bloc.dart';
import 'package:intake/presentation/writ/writ_form.dart';
import 'package:mocktail/mocktail.dart';

import '../../support/commands.dart';
import '../../support/intake_mocks.dart';

void main() {
  late IntakeMocks mocks;
  late IntakeSession session;

  const requisites = WritForm(
    issuedBy: 'Тверской районный суд г. Москвы',
    issuedAt: '12.03.2024',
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
    session = IntakeSession();
  });

  WritBloc build() => WritBloc(
    session: session,
    saver: IntakeStepSaver(saveStep: mocks.saveStep, session: session),
    clock: mocks.clock,
  );

  test('первый вход — лист выбран, вид назначения нет', () {
    final form = build().state.form;

    expect(form.type, WritType.courtDecision);
    expect(form.alimonyKind, isNull);
  });

  blocTest<WritBloc, WritState>(
    'смена вида назначения снимает ошибки размера, реквизитов — нет',
    build: build,
    seed: () => const WritState(
      form: WritForm(alimonyKind: AlimonyKind.share),
      errors: {
        WritField.issuedBy: IntakeError.neededForHeader,
        WritField.share: IntakeError.sizeMissing,
      },
    ),
    act: (bloc) => bloc.add(const WritKindChangedEvent(AlimonyKind.fixed)),
    expect: () => const <WritState>[
      WritState(
        form: WritForm(alimonyKind: AlimonyKind.fixed),
        errors: {WritField.issuedBy: IntakeError.neededForHeader},
      ),
    ],
  );

  blocTest<WritBloc, WritState>(
    'выбор доли снимает её ошибку и ложится в сессию',
    build: build,
    seed: () => const WritState(
      form: WritForm(alimonyKind: AlimonyKind.share),
      errors: {WritField.share: IntakeError.sizeMissing},
    ),
    act: (bloc) => bloc.add(const WritShareChangedEvent('1/4')),
    expect: () => const <WritState>[
      WritState(
        form: WritForm(alimonyKind: AlimonyKind.share, share: '1/4'),
      ),
    ],
    verify: (_) => expect(session.formOf<WritForm>()?.share, '1/4'),
  );

  blocTest<WritBloc, WritState>(
    'вкладка «Судебный приказ» пишется в форму',
    build: build,
    act: (bloc) => bloc.add(const WritTypeChangedEvent(WritType.courtOrder)),
    expect: () => const <WritState>[
      WritState(form: WritForm(type: WritType.courtOrder)),
    ],
  );

  test('«Дальше» без вида назначения — прокрутка к первой ошибке', () async {
    session.keep(requisites);
    final bloc = build();
    final commands = recordCommands(bloc);

    bloc.add(const WritSubmittedEvent());
    await pumpEventQueue();

    expect(
      (commands.single as IntakeScrollToFieldCommand).field,
      WritField.alimonyKind,
    );
    await bloc.close();
  });

  test('«Дальше» проверено — секция через withKind, шаг «документ»', () async {
    when(() => mocks.saveStep(any()))
        .thenAnswer((_) async => const Result<AppFailure, void>.success(null));
    session.keep(requisites.withKind(AlimonyKind.share).withShare('1/4'));
    final bloc = build();
    final commands = recordCommands(bloc);

    bloc.add(const WritSubmittedEvent());
    await pumpEventQueue();

    final params =
        verify(() => mocks.saveStep(captureAny())).captured.single
            as SaveIntakeStepParams;
    expect(params.step, IntakeStep.writ);
    expect(params.draft.writ.alimonyKind, AlimonyKind.share);
    expect(params.draft.writ.share, '1/4');
    expect(params.draft.writ.fixedAmount, isNull);
    expect(commands.single, isA<IntakeStepSavedCommand>());
    await bloc.close();
  });
}
