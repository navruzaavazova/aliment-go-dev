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
    updateSubmission: MockUpdateSubmissionUseCase(),
    deleteSubmission: MockDeleteSubmissionUseCase(),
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
        source: newArgs.source,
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
      source: newArgs.source,
      errors: const {
        SubmissionField.submittedAt: IntakeError.submittedAtMissing,
        SubmissionField.deliveredAt: IntakeError.dateInvalid,
      },
    ),
    act: (bloc) => bloc.add(
      const SubmissionFormTextChangedEvent(
        SubmissionField.submittedAt,
        '14.08.2024',
      ),
    ),
    expect: () => <SubmissionFormState>[
      SubmissionFormState(
        form: newForm
            .withChannel(SubmissionChannel.post)
            .withText(SubmissionField.submittedAt, '14.08.2024'),
        source: newArgs.source,
        errors: const {SubmissionField.deliveredAt: IntakeError.dateInvalid},
      ),
    ],
  );

  blocTest<SubmissionFormBloc, SubmissionFormState>(
    'почтой → лично: даты на месте, ошибка вручения снята',
    build: build,
    seed: () => SubmissionFormState(
      form: newForm
          .withChannel(SubmissionChannel.post)
          .withText(SubmissionField.submittedAt, '14.08.2024'),
      source: newArgs.source,
      errors: const {SubmissionField.deliveredAt: IntakeError.dateInvalid},
    ),
    act: (bloc) => bloc.add(
      const SubmissionFormChannelChangedEvent(SubmissionChannel.inPerson),
    ),
    expect: () => <SubmissionFormState>[
      SubmissionFormState(
        form: newForm.withText(SubmissionField.submittedAt, '14.08.2024'),
        source: newArgs.source,
      ),
    ],
  );

  blocTest<SubmissionFormBloc, SubmissionFormState>(
    'идентификатор: правка снимает ошибку; «Лично» — тоже (AG-0026)',
    build: build,
    seed: () => SubmissionFormState(
      form: newForm.withChannel(SubmissionChannel.post),
      source: newArgs.source,
      errors: const {
        SubmissionField.trackingNumber: IntakeError.trackingNumberInvalid,
      },
    ),
    act: (bloc) => bloc
      ..add(
        const SubmissionFormTextChangedEvent(
          SubmissionField.trackingNumber,
          '80084512345678',
        ),
      )
      ..add(
        const SubmissionFormChannelChangedEvent(SubmissionChannel.inPerson),
      ),
    expect: () => <SubmissionFormState>[
      SubmissionFormState(
        form: newForm
            .withChannel(SubmissionChannel.post)
            .withText(SubmissionField.trackingNumber, '80084512345678'),
        source: newArgs.source,
      ),
      SubmissionFormState(
        form: newForm.withText(
          SubmissionField.trackingNumber,
          '80084512345678',
        ),
        source: newArgs.source,
      ),
    ],
  );

  blocTest<SubmissionFormBloc, SubmissionFormState>(
    '«Сохранить» почтой с коротким идентификатором — ошибка у поля',
    build: build,
    seed: () => SubmissionFormState(
      form: newForm
          .withChannel(SubmissionChannel.post)
          .withText(SubmissionField.submittedAt, '14.08.2024')
          .withText(SubmissionField.trackingNumber, '8008'),
      source: newArgs.source,
    ),
    act: (bloc) => bloc.add(const SubmissionFormSaveTappedEvent()),
    expect: () => <SubmissionFormState>[
      SubmissionFormState(
        form: newForm
            .withChannel(SubmissionChannel.post)
            .withText(SubmissionField.submittedAt, '14.08.2024')
            .withText(SubmissionField.trackingNumber, '8008'),
        source: newArgs.source,
        errors: const {
          SubmissionField.trackingNumber: IntakeError.trackingNumberInvalid,
        },
      ),
    ],
  );

  blocTest<SubmissionFormBloc, SubmissionFormState>(
    'вид ответа: выбор, повторное нажатие снимает; суть и её сброс',
    build: build,
    seed: () => SubmissionFormState(
      form: newForm.withAnswer(formalReply),
      source: newArgs.source,
    ),
    act: (bloc) => bloc
      ..add(const SubmissionFormDocKindSelectedEvent(ResponseDocKind.other))
      ..add(const SubmissionFormDocKindSelectedEvent(null))
      ..add(
        const SubmissionFormEssenceSelectedEvent(ResponseEssence.refuseSearch),
      )
      ..add(const SubmissionFormEssenceSelectedEvent(null)),
    expect: () => <SubmissionFormState>[
      SubmissionFormState(
        form: newForm
            .withAnswer(formalReply)
            .withDocKind(ResponseDocKind.other),
        source: newArgs.source,
      ),
      SubmissionFormState(
        form: newForm.withAnswer(formalReply),
        source: newArgs.source,
      ),
      SubmissionFormState(
        form: newForm
            .withAnswer(formalReply)
            .withEssence(ResponseEssence.refuseSearch),
        source: newArgs.source,
      ),
      SubmissionFormState(
        form: newForm.withAnswer(formalReply),
        source: newArgs.source,
      ),
    ],
  );

  blocTest<SubmissionFormBloc, SubmissionFormState>(
    '«Ответа пока нет» снимает ошибки ответа и его даты',
    build: build,
    seed: () => SubmissionFormState(
      form: newForm.withAnswer(formalReply),
      source: newArgs.source,
      errors: const {SubmissionField.responseAt: IntakeError.responseAtMissing},
    ),
    act: (bloc) => bloc.add(
      const SubmissionFormAnswerSelectedEvent((
        response: SubmissionResponse.none,
        refusalKind: null,
      )),
    ),
    expect: () => <SubmissionFormState>[
      SubmissionFormState(form: newForm, source: newArgs.source),
    ],
  );

  blocTest<SubmissionFormBloc, SubmissionFormState>(
    'справка снимает ошибки номера, вида и сути списком; текст — нет (D67)',
    build: build,
    seed: () => SubmissionFormState(
      form: newForm.withAnswer(formalReply),
      source: newArgs.source,
      errors: const {
        SubmissionField.responseAt: IntakeError.rejected,
        SubmissionField.responseDocKind: IntakeError.rejected,
        SubmissionField.responseNumber: IntakeError.rejected,
        SubmissionField.responseEssence: IntakeError.rejected,
        SubmissionField.responseEssenceText: IntakeError.rejected,
      },
    ),
    act: (bloc) => bloc.add(
      const SubmissionFormAnswerSelectedEvent((
        response: SubmissionResponse.certificate,
        refusalKind: null,
      )),
    ),
    expect: () => <SubmissionFormState>[
      SubmissionFormState(
        form: newForm.withAnswer((
          response: SubmissionResponse.certificate,
          refusalKind: null,
        )),
        source: newArgs.source,
        errors: const {
          SubmissionField.responseAt: IntakeError.rejected,
          SubmissionField.responseEssenceText: IntakeError.rejected,
        },
      ),
    ],
  );

  blocTest<SubmissionFormBloc, SubmissionFormState>(
    'смена документа на КоАП: «Отказ» снят, остальное на месте',
    build: build,
    seed: () => SubmissionFormState(
      form: newForm
          .withText(SubmissionField.submittedAt, '01.06.2024')
          .withAnswer((
            response: SubmissionResponse.refusal,
            refusalKind: null,
          )),
      source: newArgs.source,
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
        const SubmissionFormTextChangedEvent(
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
