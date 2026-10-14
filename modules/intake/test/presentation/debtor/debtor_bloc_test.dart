import 'package:alimony_core/alimony_core.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intake/domain/entities/debtor_draft.dart';
import 'package:intake/domain/entities/intake_draft.dart';
import 'package:intake/domain/entities/intake_step.dart';
import 'package:intake/domain/failures/intake_failure.dart';
import 'package:intake/domain/usecases/save_intake_step_use_case.dart';
import 'package:intake/presentation/debtor/bloc/debtor_bloc.dart';
import 'package:intake/presentation/debtor/debtor_form.dart';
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

  DebtorBloc build() => DebtorBloc(
    session: session,
    saver: IntakeStepSaver(saveStep: mocks.saveStep, session: session),
    clock: mocks.clock,
  );

  void stubSave() => when(() => mocks.saveStep(any()))
      .thenAnswer((_) async => const Result<AppFailure, void>.success(null));

  test('форма — из черновика сессии', () async {
    session.restore(
      IntakeDraft(
        debtor: DebtorDraft(
          administrativeStatus: YesNoUnknown.yes,
          administrativeDate: DateTime(2024, 2, 20),
        ),
      ),
    );

    final bloc = build();

    expect(bloc.state.form.administrativeDate, '20.02.2024');
    expect(bloc.state.form.answers.administrativeStatus, YesNoUnknown.yes);
    await bloc.close();
  });

  blocTest<DebtorBloc, DebtorState>(
    'ответы — в форму и в сессию',
    build: build,
    act: (bloc) => bloc
      ..add(const DebtorWantedChangedEvent(YesNoUnknown.no))
      ..add(const DebtorHidingSignsChangedEvent(HidingSigns.selfHiding))
      ..add(const DebtorEmploymentChangedEvent(Employment.officialAndPension))
      ..add(const DebtorPropertyChangedEvent(HasProperty.movable))
      ..add(const DebtorDrivesCarChangedEvent(YesNoUnknown.unknown)),
    skip: 4,
    expect: () => const <DebtorState>[
      DebtorState(
        form: DebtorForm(
          answers: DebtorDraft(
            wanted: YesNoUnknown.no,
            hidingSigns: HidingSigns.selfHiding,
            employment: Employment.officialAndPension,
            hasProperty: HasProperty.movable,
            drivesCar: YesNoUnknown.unknown,
          ),
        ),
      ),
    ],
    verify: (bloc) => expect(session.formOf<DebtorForm>(), bloc.state.form),
  );

  blocTest<DebtorBloc, DebtorState>(
    'ответ снят повторным нажатием — null',
    build: build,
    seed: () => const DebtorState(
      form: DebtorForm(answers: DebtorDraft(employment: Employment.pension)),
    ),
    act: (bloc) => bloc.add(const DebtorEmploymentChangedEvent(null)),
    expect: () => const <DebtorState>[DebtorState(form: DebtorForm())],
  );

  blocTest<DebtorBloc, DebtorState>(
    'розыск «да» скрывает признаки сокрытия и стирает ответ',
    build: build,
    seed: () => const DebtorState(
      form: DebtorForm(
        answers: DebtorDraft(
          wanted: YesNoUnknown.no,
          hidingSigns: HidingSigns.bailiffSaysMissing,
        ),
      ),
    ),
    act: (bloc) => bloc.add(const DebtorWantedChangedEvent(YesNoUnknown.yes)),
    expect: () => const <DebtorState>[
      DebtorState(
        form: DebtorForm(answers: DebtorDraft(wanted: YesNoUnknown.yes)),
      ),
    ],
  );

  blocTest<DebtorBloc, DebtorState>(
    'брак → имущество супруги → виды; брак «нет» стирает ветку',
    build: build,
    act: (bloc) => bloc
      ..add(const DebtorMarriageChangedEvent(YesNoUnknown.yes))
      ..add(const DebtorSpousePropertyChangedEvent(YesNoUnknown.yes))
      ..add(const DebtorSpouseKindToggledEvent(SpousePropertyKind.house))
      ..add(const DebtorSpouseKindToggledEvent(SpousePropertyKind.car))
      ..add(const DebtorMarriageChangedEvent(YesNoUnknown.no)),
    skip: 3,
    expect: () => const <DebtorState>[
      DebtorState(
        form: DebtorForm(
          answers: DebtorDraft(
            newMarriage: YesNoUnknown.yes,
            spouseProperty: YesNoUnknown.yes,
            spousePropertyKinds: [
              SpousePropertyKind.car,
              SpousePropertyKind.house,
            ],
          ),
        ),
      ),
      DebtorState(
        form: DebtorForm(answers: DebtorDraft(newMarriage: YesNoUnknown.no)),
      ),
    ],
  );

  blocTest<DebtorBloc, DebtorState>(
    '5.35.1 не «да» стирает дату, работы, 157 УК и ошибку даты',
    build: build,
    seed: () => const DebtorState(
      form: DebtorForm(
        answers: DebtorDraft(
          administrativeStatus: YesNoUnknown.yes,
          worksServed: WorksServed.partial,
          criminalStatus: YesNoUnknown.yes,
        ),
        administrativeDate: '31.02.2024',
      ),
      errors: {DebtorField.administrativeDate: IntakeError.dateInvalid},
    ),
    act: (bloc) =>
        bloc.add(const DebtorAdministrativeChangedEvent(YesNoUnknown.no)),
    expect: () => const <DebtorState>[
      DebtorState(
        form: DebtorForm(
          answers: DebtorDraft(administrativeStatus: YesNoUnknown.no),
        ),
      ),
    ],
  );

  blocTest<DebtorBloc, DebtorState>(
    'правка даты снимает её ошибку; другой ответ — нет',
    build: build,
    seed: () => const DebtorState(
      form: DebtorForm(
        answers: DebtorDraft(administrativeStatus: YesNoUnknown.yes),
        administrativeDate: '31.02.2024',
      ),
      errors: {DebtorField.administrativeDate: IntakeError.dateInvalid},
    ),
    act: (bloc) => bloc
      ..add(const DebtorWorksServedChangedEvent(WorksServed.notAssigned))
      ..add(const DebtorAdministrativeDateChangedEvent('20.02.2024')),
    expect: () => const <DebtorState>[
      DebtorState(
        form: DebtorForm(
          answers: DebtorDraft(
            administrativeStatus: YesNoUnknown.yes,
            worksServed: WorksServed.notAssigned,
          ),
          administrativeDate: '31.02.2024',
        ),
        errors: {DebtorField.administrativeDate: IntakeError.dateInvalid},
      ),
      DebtorState(
        form: DebtorForm(
          answers: DebtorDraft(
            administrativeStatus: YesNoUnknown.yes,
            worksServed: WorksServed.notAssigned,
          ),
          administrativeDate: '20.02.2024',
        ),
      ),
    ],
  );

  blocTest<DebtorBloc, DebtorState>(
    'документы и «Ничего нет» исключают друг друга',
    build: build,
    act: (bloc) => bloc
      ..add(const DebtorDocumentToggledEvent(DocumentOnHand.debtCalc))
      ..add(const DebtorNoDocumentsChangedEvent(isNone: true))
      ..add(const DebtorDocumentToggledEvent(DocumentOnHand.other)),
    expect: () => const <DebtorState>[
      DebtorState(
        form: DebtorForm(
          answers: DebtorDraft(documentsOnHand: [DocumentOnHand.debtCalc]),
        ),
      ),
      DebtorState(
        form: DebtorForm(answers: DebtorDraft(documentsOnHand: [])),
      ),
      DebtorState(
        form: DebtorForm(
          answers: DebtorDraft(documentsOnHand: [DocumentOnHand.other]),
        ),
      ),
    ],
  );

  test('пустой шаг проходит «Дальше» и отмечается пройденным', () async {
    stubSave();
    final bloc = build();
    final commands = recordCommands(bloc);

    bloc.add(const DebtorSubmittedEvent());
    await pumpEventQueue();

    final params =
        verify(() => mocks.saveStep(captureAny())).captured.single
            as SaveIntakeStepParams;
    expect(params.step, IntakeStep.debtor);
    expect(params.draft.debtor, const DebtorDraft());
    expect(commands.single, isA<IntakeStepSavedCommand>());
    await bloc.close();
  });

  test('«Дальше» пишет ответы и разобранную дату', () async {
    stubSave();
    session.keep(
      const DebtorForm(
        answers: DebtorDraft(
          administrativeStatus: YesNoUnknown.yes,
          criminalStatus: YesNoUnknown.unknown,
        ),
        administrativeDate: '20.02.2024',
      ),
    );
    final bloc = build()..add(const DebtorSubmittedEvent());
    await pumpEventQueue();

    final params =
        verify(() => mocks.saveStep(captureAny())).captured.single
            as SaveIntakeStepParams;
    expect(
      params.draft.debtor,
      DebtorDraft(
        administrativeStatus: YesNoUnknown.yes,
        administrativeDate: DateTime(2024, 2, 20),
        criminalStatus: YesNoUnknown.unknown,
      ),
    );
    await bloc.close();
  });

  test('дата в будущем — ошибка, прокрутка к полю, шаг не пишется', () async {
    session.keep(
      const DebtorForm(
        answers: DebtorDraft(administrativeStatus: YesNoUnknown.yes),
        administrativeDate: '21.09.2026',
      ),
    );
    final bloc = build();
    final commands = recordCommands(bloc);

    bloc.add(const DebtorSubmittedEvent());
    await pumpEventQueue();

    expect(
      bloc.state.errorOf(DebtorField.administrativeDate),
      IntakeError.dateInFuture,
    );
    expect(
      (commands.single as IntakeScrollToFieldCommand).field,
      DebtorField.administrativeDate,
    );
    verifyNever(() => mocks.saveStep(any()));
    await bloc.close();
  });

  test('сохранение упало — «Не удалось сохранить черновик»', () async {
    when(() => mocks.saveStep(any())).thenAnswer(
      (_) async => const Result<AppFailure, void>.failure(
        IntakeDraftNotSavedFailure(cause: 'keychain'),
      ),
    );
    final bloc = build();
    final commands = recordCommands(bloc);

    bloc.add(const DebtorSubmittedEvent());
    await pumpEventQueue();

    expect(commands.single, isA<IntakeDraftNotSavedCommand>());
    expect(bloc.state.isSaving, isFalse);
    await bloc.close();
  });
}
