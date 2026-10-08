import 'package:alimony_core/alimony_core.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intake/domain/services/clock.dart';
import 'package:intake/presentation/shared/intake_error.dart';
import 'package:intake/presentation/submission_form/bloc/submission_form_bloc.dart';
import 'package:intake/presentation/submission_form/submission_form.dart';
import 'package:intake/presentation/submission_form/submission_form_args.dart';

import '../../support/catalog_fixture.dart';
import '../../support/commands.dart';
import '../../support/intake_mocks.dart';

void main() {
  final clock = FixedClock();
  final newArgs = SubmissionFormArgs.create(CatalogFixture.calc);
  final newForm = SubmissionForm.fromArgs(newArgs, today: clock.today());

  final addSubmission = MockAddSubmissionUseCase();
  final resolver = DeadlineResolver(WorkingDayCalendar.ru());

  SubmissionFormBloc build([SubmissionFormArgs? args]) => SubmissionFormBloc(
    args: args ?? newArgs,
    clock: clock,
    resolver: resolver,
    addSubmission: addSubmission,
  );

  const formalReply = (
    response: SubmissionResponse.formalReply,
    refusalKind: null,
  );

  test('новая подача — не правка; правка — с «Удалить подачу»', () {
    final edit = SubmissionFormArgs.edit(
      submission: Submission(
        templateId: CatalogFixture.calc.id,
        submittedAt: DateTime(2024, 6),
        channel: SubmissionChannel.inPerson,
      ),
      item: CatalogFixture.calc,
    );

    expect(build().state.isEditing, isFalse);
    expect(build(edit).state.isEditing, isTrue);
  });

  blocTest<SubmissionFormBloc, SubmissionFormState>(
    '«Сохранить» с пустой датой — ошибка у поля, без итога',
    build: build,
    act: (bloc) => bloc.add(const SubmissionFormSaveTappedEvent()),
    expect: () => <SubmissionFormState>[
      SubmissionFormState(
        form: newForm,
        isEditing: false,
        errors: const {
          SubmissionField.submittedAt: IntakeError.submittedAtMissing,
        },
      ),
    ],
  );

  test('ошибка — прокрутка к первому полю с ошибкой', () async {
    final bloc = build();
    final commands = recordCommands(bloc);

    bloc.add(const SubmissionFormSaveTappedEvent());
    await pumpEventQueue();

    expect(commands.single, isA<SubmissionFormScrollToFieldCommand>());
    expect(
      (commands.single as SubmissionFormScrollToFieldCommand).field,
      SubmissionField.submittedAt,
    );
    await bloc.close();
  });

  blocTest<SubmissionFormBloc, SubmissionFormState>(
    'правка поля снимает его ошибку, остальные висят',
    build: build,
    seed: () => SubmissionFormState(
      form: newForm.withChannel(SubmissionChannel.post),
      isEditing: false,
      errors: const {
        SubmissionField.submittedAt: IntakeError.submittedAtMissing,
        SubmissionField.deliveredAt: IntakeError.deliveredAtMissing,
      },
    ),
    act: (bloc) => bloc.add(
      const SubmissionFormDateChangedEvent(
        SubmissionField.submittedAt,
        '14.08.2024',
      ),
    ),
    expect: () => <SubmissionFormState>[
      SubmissionFormState(
        form: newForm
            .withChannel(SubmissionChannel.post)
            .withDate(SubmissionField.submittedAt, '14.08.2024'),
        isEditing: false,
        errors: const {
          SubmissionField.deliveredAt: IntakeError.deliveredAtMissing,
        },
      ),
    ],
  );

  blocTest<SubmissionFormBloc, SubmissionFormState>(
    'почтой → лично: даты на месте, ошибка вручения снята',
    build: build,
    seed: () => SubmissionFormState(
      form: newForm
          .withChannel(SubmissionChannel.post)
          .withDate(SubmissionField.submittedAt, '14.08.2024'),
      isEditing: false,
      errors: const {
        SubmissionField.deliveredAt: IntakeError.deliveredAtMissing,
      },
    ),
    act: (bloc) => bloc.add(
      const SubmissionFormChannelChangedEvent(SubmissionChannel.inPerson),
    ),
    expect: () => <SubmissionFormState>[
      SubmissionFormState(
        form: newForm.withDate(SubmissionField.submittedAt, '14.08.2024'),
        isEditing: false,
      ),
    ],
  );

  blocTest<SubmissionFormBloc, SubmissionFormState>(
    '«Ответа пока нет» снимает ошибки ответа и его даты',
    build: build,
    seed: () => SubmissionFormState(
      form: newForm.withAnswer(formalReply),
      isEditing: false,
      errors: const {SubmissionField.responseAt: IntakeError.responseAtMissing},
    ),
    act: (bloc) => bloc.add(
      const SubmissionFormAnswerSelectedEvent((
        response: SubmissionResponse.none,
        refusalKind: null,
      )),
    ),
    expect: () => <SubmissionFormState>[
      SubmissionFormState(form: newForm, isEditing: false),
    ],
  );

  blocTest<SubmissionFormBloc, SubmissionFormState>(
    'смена документа на КоАП: «Отказ» снят, остальное на месте',
    build: build,
    seed: () => SubmissionFormState(
      form: newForm
          .withDate(SubmissionField.submittedAt, '01.06.2024')
          .withAnswer((
            response: SubmissionResponse.refusal,
            refusalKind: null,
          )),
      isEditing: false,
    ),
    act: (bloc) =>
        bloc.add(const SubmissionFormDocumentChangedEvent(CatalogFixture.koap)),
    verify: (bloc) {
      final form = bloc.state.form;

      expect(form.templateId, CatalogFixture.koap.id);
      expect(form.submittedAt, '01.06.2024');
      expect(form.response, isNull);
    },
  );

  test('«Сохранить» без ошибок — итог с подачей, состояние то же', () async {
    final bloc = build();
    final commands = recordCommands(bloc);

    bloc
      ..add(
        const SubmissionFormDateChangedEvent(
          SubmissionField.submittedAt,
          '01.06.2024',
        ),
      )
      ..add(const SubmissionFormSaveTappedEvent());
    await pumpEventQueue();

    final finish = commands.single as SubmissionFormFinishCommand;
    expect(
      finish.result,
      SubmissionSaved(
        Submission(
          templateId: CatalogFixture.calc.id,
          submittedAt: DateTime(2024, 6),
          deliveredAt: DateTime(2024, 6),
          channel: SubmissionChannel.inPerson,
        ),
      ),
    );
    await bloc.close();
  });

  test('«Удалить подачу» — сначала подтверждение, потом итог', () async {
    final bloc = build();
    final commands = recordCommands(bloc);

    bloc.add(const SubmissionFormDeleteTappedEvent());
    await pumpEventQueue();
    expect(commands.single, isA<SubmissionFormConfirmDeleteCommand>());

    bloc.add(const SubmissionFormDeleteConfirmedEvent());
    await pumpEventQueue();
    expect(
      (commands.last as SubmissionFormFinishCommand).result,
      const SubmissionDeleted(),
    );
    await bloc.close();
  });
}
