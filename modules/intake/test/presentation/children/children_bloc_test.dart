import 'package:bloc_test/bloc_test.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intake/domain/entities/child_draft.dart';
import 'package:intake/domain/entities/intake_draft.dart';
import 'package:intake/domain/entities/intake_step.dart';
import 'package:intake/domain/failures/intake_failure.dart';
import 'package:intake/domain/usecases/save_intake_step_use_case.dart';
import 'package:intake/presentation/children/bloc/children_bloc.dart';
import 'package:intake/presentation/children/children_field.dart';
import 'package:intake/presentation/children/children_form.dart';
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

  final today = DateTime(2026, 9, 20);
  final twoCards = ChildrenForm(
    filledOn: today,
    children: const <ChildEntry>[ChildEntry(id: 0), ChildEntry(id: 1)],
    nextId: 2,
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

  ChildrenBloc build() => ChildrenBloc(
    session: session,
    saver: IntakeStepSaver(saveStep: mocks.saveStep, session: session),
    clock: mocks.clock,
  );

  test('первый вход — одна пустая карточка, дата заполнения — сегодня', () {
    final form = build().state.form;

    expect(form.children, const <ChildEntry>[ChildEntry(id: 0)]);
    expect(form.filledOn, today);
  });

  blocTest<ChildrenBloc, ChildrenState>(
    'удаление снимает ошибки только своей карточки',
    build: build,
    seed: () => ChildrenState(
      form: twoCards,
      errors: {
        const ChildNameField(0): IntakeError.fullNameMissing,
        const ChildBirthDateField(0): IntakeError.childBirthDateMissing,
        const ChildNameField(1): IntakeError.fullNameMissing,
      },
    ),
    act: (bloc) => bloc.add(const ChildrenRemovedEvent(0)),
    expect: () => <ChildrenState>[
      ChildrenState(
        form: twoCards.removed(0),
        errors: {const ChildNameField(1): IntakeError.fullNameMissing},
      ),
    ],
    verify: (_) => expect(session.formOf<ChildrenForm>(), twoCards.removed(0)),
  );

  blocTest<ChildrenBloc, ChildrenState>(
    'добавление снимает ошибку «ни одного ребёнка»',
    build: build,
    seed: () => ChildrenState(
      form: twoCards.removed(0).removed(1),
      errors: {const ChildrenListField(): IntakeError.noChildren},
    ),
    act: (bloc) => bloc.add(const ChildrenAddedEvent()),
    expect: () => <ChildrenState>[
      ChildrenState(form: twoCards.removed(0).removed(1).added()),
    ],
  );

  blocTest<ChildrenBloc, ChildrenState>(
    'правка ФИО снимает ошибку своего поля',
    build: build,
    seed: () => ChildrenState(
      form: twoCards,
      errors: {
        const ChildNameField(1): IntakeError.fullNameMissing,
        const ChildBirthDateField(1): IntakeError.childBirthDateMissing,
      },
    ),
    act: (bloc) => bloc.add(const ChildrenNameChangedEvent(1, 'Вера')),
    expect: () => <ChildrenState>[
      ChildrenState(
        form: twoCards.withFullName(1, 'Вера'),
        errors: {
          const ChildBirthDateField(1): IntakeError.childBirthDateMissing,
        },
      ),
    ],
  );

  test('«Дальше» без детей — ошибка списка и прокрутка к ней', () async {
    session.keep(twoCards.removed(0).removed(1));
    final bloc = build();
    final commands = recordCommands(bloc);

    bloc.add(const ChildrenSubmittedEvent());
    await pumpEventQueue();

    expect(bloc.state.errors, {
      const ChildrenListField(): IntakeError.noChildren,
    });
    expect(
      (commands.single as IntakeScrollToFieldCommand).field,
      const ChildrenListField(),
    );
    await bloc.close();
  });

  test('«Дальше» проверено — детей в черновик, шаг «дети»', () async {
    when(() => mocks.saveStep(any()))
        .thenAnswer((_) async => const Result<AppFailure, void>.success(null));
    session.keep(
      twoCards
          .withFullName(0, 'Артём')
          .withBirthDate(0, '02.03.2018')
          .removed(1),
    );
    final bloc = build();
    final commands = recordCommands(bloc);

    bloc.add(const ChildrenSubmittedEvent());
    await pumpEventQueue();

    final params =
        verify(() => mocks.saveStep(captureAny())).captured.single
            as SaveIntakeStepParams;
    expect(params.step, IntakeStep.children);
    expect(params.draft.children, <ChildDraft>[
      ChildDraft(fullName: 'Артём', birthDate: DateTime(2018, 3, 2)),
    ]);
    expect(commands.single, isA<IntakeStepSavedCommand>());
    await bloc.close();
  });

  test('черновик не записался — тост', () async {
    when(() => mocks.saveStep(any())).thenAnswer(
      (_) async => const Result<AppFailure, void>.failure(
        IntakeDraftNotSavedFailure(cause: 'keychain'),
      ),
    );
    session.keep(
      twoCards
          .withFullName(0, 'Артём')
          .withBirthDate(0, '02.03.2018')
          .removed(1),
    );
    final bloc = build();
    final commands = recordCommands(bloc);

    bloc.add(const ChildrenSubmittedEvent());
    await pumpEventQueue();

    expect(commands.single, isA<IntakeDraftNotSavedCommand>());
    expect(bloc.state.isSaving, isFalse);
    await bloc.close();
  });
}
