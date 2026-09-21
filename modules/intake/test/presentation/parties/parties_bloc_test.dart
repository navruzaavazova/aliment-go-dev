import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intake/domain/entities/intake_draft.dart';
import 'package:intake/domain/entities/intake_step.dart';
import 'package:intake/domain/entities/parties_draft.dart';
import 'package:intake/domain/entities/writ_draft.dart';
import 'package:intake/domain/failures/intake_failure.dart';
import 'package:intake/domain/usecases/save_intake_step_use_case.dart';
import 'package:intake/presentation/flow/intake_session.dart';
import 'package:intake/presentation/parties/bloc/parties_bloc.dart';
import 'package:intake/presentation/parties/parties_form.dart';
import 'package:intake/presentation/shared/intake_error.dart';
import 'package:intake/presentation/shared/intake_step_command.dart';
import 'package:intake/presentation/shared/intake_step_saver.dart';
import 'package:mocktail/mocktail.dart';

import '../../support/commands.dart';
import '../../support/intake_mocks.dart';

void main() {
  late IntakeMocks mocks;
  late IntakeSession session;

  const saved = IntakeDraft(
    completedSteps: {IntakeStep.parties, IntakeStep.children, IntakeStep.writ},
    parties: PartiesDraft(creditorFullName: 'Иванова Мария Сергеевна'),
    writ: WritDraft(issuedBy: 'Тверской районный суд'),
  );

  const filled = PartiesForm(
    creditorFullName: 'Иванова Мария Сергеевна',
    creditorAddress: 'Москва, ул. Тверская, д. 12',
    debtorFullName: 'Иванов Павел Андреевич',
    debtorAddressRegistration: 'Москва, ул. Ленина, д. 1',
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
    session = IntakeSession()..restore(saved);
  });

  PartiesBloc build() => PartiesBloc(
    session: session,
    saver: IntakeStepSaver(saveStep: mocks.saveStep, session: session),
    clock: mocks.clock,
  );

  void stubSave(Result<AppFailure, void> result) =>
      when(() => mocks.saveStep(any())).thenAnswer((_) async => result);

  group('старт', () {
    test('форма из последнего сохранённого черновика', () {
      expect(build().state.form.creditorFullName, 'Иванова Мария Сергеевна');
    });

    test('шаг уже правили — форма из сессии, с несохранённым', () {
      session.keep(filled.withText(PartiesField.creditorPhone, '+7 916'));

      expect(build().state.form.creditorPhone, '+7 916');
    });
  });

  group('правка', () {
    blocTest<PartiesBloc, PartiesState>(
      'снимает ошибку своего поля, чужие остаются',
      build: build,
      seed: () => const PartiesState(
        form: PartiesForm(),
        errors: {
          PartiesField.creditorFullName: IntakeError.fullNameMissing,
          PartiesField.debtorFullName: IntakeError.fullNameMissing,
        },
      ),
      act: (bloc) => bloc.add(
        const PartiesTextChangedEvent(PartiesField.creditorFullName, 'И'),
      ),
      expect: () => const <PartiesState>[
        PartiesState(
          form: PartiesForm(creditorFullName: 'И'),
          errors: {PartiesField.debtorFullName: IntakeError.fullNameMissing},
        ),
      ],
    );

    blocTest<PartiesBloc, PartiesState>(
      '«Не знаю» — тоже правка: ошибка даты снимается',
      build: build,
      seed: () => const PartiesState(
        form: PartiesForm(debtorBirthDate: '12.0'),
        errors: {PartiesField.debtorBirthDate: IntakeError.dateInvalid},
      ),
      act: (bloc) => bloc.add(
        const PartiesUnknownChangedEvent(
          PartiesField.debtorBirthDate,
          isUnknown: true,
        ),
      ),
      expect: () => const <PartiesState>[
        PartiesState(form: PartiesForm(isDebtorBirthDateUnknown: true)),
      ],
    );

    test(
      'форма ложится в сессию на каждую правку, в хранилище — нет',
      () async {
        final bloc = build()
          ..add(
            const PartiesTextChangedEvent(PartiesField.creditorPhone, '+7 916'),
          );
        await pumpEventQueue();

        expect(session.formOf<PartiesForm>()?.creditorPhone, '+7 916');
        expect(session.draft, saved);
        verifyNever(() => mocks.saveStep(any()));
        await bloc.close();
      },
    );
  });

  group('«Дальше»', () {
    test(
      'с ошибками — ошибки разом, прокрутка к первой, без сохранения',
      () async {
        final bloc = build();
        final commands = recordCommands(bloc);

        bloc.add(const PartiesSubmittedEvent());
        await pumpEventQueue();

        expect(bloc.state.errors.keys.first, PartiesField.creditorAddress);
        expect(bloc.state.errors, hasLength(3));
        expect(commands.single, isA<IntakeScrollToFieldCommand>());
        expect(
          (commands.single as IntakeScrollToFieldCommand).field,
          PartiesField.creditorAddress,
        );
        verifyNever(() => mocks.saveStep(any()));
        await bloc.close();
      },
    );

    test(
      'проверено — сохраняет стороны поверх последнего сохранённого, дальше',
      () async {
        stubSave(const Result<AppFailure, void>.success(null));
        session.keep(filled);
        final bloc = build();
        final commands = recordCommands(bloc);

        bloc.add(const PartiesSubmittedEvent());
        await pumpEventQueue();

        final params =
            verify(() => mocks.saveStep(captureAny())).captured.single
                as SaveIntakeStepParams;
        expect(params.step, IntakeStep.parties);
        expect(params.draft.parties, filled.toDraft());
        expect(params.draft.writ, saved.writ);
        expect(commands.single, isA<IntakeStepSavedCommand>());
        expect(bloc.state.isSaving, isFalse);
        await bloc.close();
      },
    );

    blocTest<PartiesBloc, PartiesState>(
      'черновик не записался — тост, кнопка снова активна, введённое на месте',
      setUp: () => stubSave(
        const Result<AppFailure, void>.failure(
          IntakeDraftNotSavedFailure(cause: 'keychain'),
        ),
      ),
      build: build,
      seed: () => const PartiesState(form: filled),
      act: (bloc) => bloc.add(const PartiesSubmittedEvent()),
      expect: () => const <PartiesState>[
        PartiesState(form: filled, isSaving: true),
        PartiesState(form: filled),
      ],
      verify: (_) => expect(session.draft, saved),
    );

    test('второе нажатие, пока пишется, ничего не делает', () async {
      final saving = Completer<Result<AppFailure, void>>();
      when(() => mocks.saveStep(any())).thenAnswer((_) => saving.future);
      session.keep(filled);
      final bloc = build()
        ..add(const PartiesSubmittedEvent())
        ..add(const PartiesSubmittedEvent());
      await pumpEventQueue();
      saving.complete(const Result<AppFailure, void>.success(null));
      await pumpEventQueue();

      verify(() => mocks.saveStep(any())).called(1);
      await bloc.close();
    });
  });
}
