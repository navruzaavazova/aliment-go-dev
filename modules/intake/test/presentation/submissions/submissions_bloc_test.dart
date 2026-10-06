import 'dart:async';

import 'package:alimony_core/alimony_core.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intake/domain/entities/intake_draft.dart';
import 'package:intake/domain/entities/intake_step.dart';
import 'package:intake/domain/entities/writ_draft.dart';
import 'package:intake/domain/failures/intake_failure.dart';
import 'package:intake/domain/usecases/save_intake_step_use_case.dart';
import 'package:intake/presentation/flow/intake_session.dart';
import 'package:intake/presentation/shared/intake_step_command.dart';
import 'package:intake/presentation/shared/intake_step_saver.dart';
import 'package:intake/presentation/submission_form/submission_form_args.dart';
import 'package:intake/presentation/submissions/bloc/submissions_bloc.dart';
import 'package:mocktail/mocktail.dart';
import 'package:reference/reference.dart';

import '../../support/catalog_fixture.dart';
import '../../support/commands.dart';
import '../../support/intake_mocks.dart';

void main() {
  late IntakeMocks mocks;
  late IntakeSession session;

  const saved = IntakeDraft(
    step: IntakeStep.submissions,
    writ: WritDraft(issuedBy: 'Тверской районный суд'),
  );

  setUpAll(() {
    registerFallbackValue(const EmptyUseCaseParams());
    registerFallbackValue(<String>{});
    registerFallbackValue(const IntakeDraft());
    registerFallbackValue(
      const SaveIntakeStepParams(
        draft: IntakeDraft(),
        step: IntakeStep.parties,
      ),
    );
  });

  setUp(() {
    mocks = IntakeMocks();
    session = IntakeSession()..restore(saved);
    when(() => mocks.saveStep(any()))
        .thenAnswer((_) async => const Result<AppFailure, void>.success(null));
    when(() => mocks.saveSubmissions(any()))
        .thenAnswer((_) async => const Result<AppFailure, void>.success(null));
    when(() => mocks.loadCatalog(any())).thenAnswer(
      (_) async => Result<AppFailure, Catalog>.success(CatalogFixture.catalog),
    );
  });

  tearDown(() => mocks.syncService.dispose());

  SubmissionsBloc build() => SubmissionsBloc(
    session: session,
    saver: IntakeStepSaver(saveStep: mocks.saveStep, session: session),
    saveSubmissions: mocks.saveSubmissions,
    loadCatalog: mocks.loadCatalog,
  );

  Submission submission(CatalogItem item, {int day = 1}) => Submission(
    templateId: item.id,
    submittedAt: DateTime(2024, 6, day),
    deliveredAt: DateTime(2024, 6, day),
    channel: SubmissionChannel.inPerson,
  );

  test('шаг проходится пустым: сохранён черновик как есть', () async {
    final bloc = build()..add(const SubmissionsSubmittedEvent());
    await pumpEventQueue();

    final params =
        verify(() => mocks.saveStep(captureAny())).captured.single
            as SaveIntakeStepParams;
    expect(params.step, IntakeStep.submissions);
    expect(params.draft, saved);
    await bloc.close();
  });

  group('К ситуации сразу, сеть не ждём (D51)', () {
    blocTest<SubmissionsBloc, SubmissionsState>(
      'кнопка крутится только на время сохранения',
      build: build,
      act: (bloc) => bloc.add(const SubmissionsSubmittedEvent()),
      expect: () => const <SubmissionsState>[
        SubmissionsState(isSaving: true),
        SubmissionsState(),
      ],
      verify: (_) => verifyZeroInteractions(mocks.syncDraft),
    );

    test('сохранено — команда IntakeFinishedCommand', () async {
      final bloc = build();
      final commands = recordCommands(bloc);

      bloc.add(const SubmissionsSubmittedEvent());
      await pumpEventQueue();

      expect(commands.single, isA<IntakeFinishedCommand>());
      await bloc.close();
    });
  });

  test('черновик не записался — тост, к ситуации не идём', () async {
    when(() => mocks.saveStep(any())).thenAnswer(
      (_) async => const Result<AppFailure, void>.failure(
        IntakeDraftNotSavedFailure(cause: 'keychain'),
      ),
    );
    final bloc = build();
    final commands = recordCommands(bloc);

    bloc.add(const SubmissionsSubmittedEvent());
    await pumpEventQueue();

    expect(commands.single, isA<IntakeDraftNotSavedCommand>());
    expect(bloc.state, const SubmissionsState());
    await bloc.close();
  });

  group('Список подач', () {
    final calc = submission(CatalogFixture.calc);
    final koap = submission(CatalogFixture.koap, day: 2);

    void restoreWith(List<Submission> submissions) =>
        session.restore(saved.copyWith(submissions: submissions));

    test('подачи — из черновика, названия — из каталога по их id', () async {
      restoreWith([calc]);
      final bloc = build()..add(const SubmissionsStartedEvent());
      await pumpEventQueue();

      expect(bloc.state.submissions, [calc]);
      expect(bloc.state.itemOf(calc), CatalogFixture.calc);
      verify(() => mocks.loadCatalog({CatalogFixture.calc.id})).called(1);
      await bloc.close();
    });

    test('каталог не загрузился — подачи на месте, без названий', () async {
      restoreWith([calc]);
      when(() => mocks.loadCatalog(any())).thenAnswer(
        (_) async =>
            const Result<AppFailure, Catalog>.failure(NoConnectionFailure()),
      );
      final bloc = build()..add(const SubmissionsStartedEvent());
      await pumpEventQueue();

      expect(bloc.state.submissions, [calc]);
      expect(bloc.state.catalog, isNull);
      expect(bloc.state.editArgsAt(0).item, isNull);
      await bloc.close();
    });

    test('новая подача — в конец, записана в черновик и сессию', () async {
      restoreWith([calc]);
      final bloc = build()
        ..add(SubmissionsFormFinishedEvent(result: SubmissionSaved(koap)));
      await pumpEventQueue();

      expect(bloc.state.submissions, [calc, koap]);
      expect(session.draft.submissions, [calc, koap]);
      final written =
          verify(() => mocks.saveSubmissions(captureAny())).captured.single
              as IntakeDraft;
      expect(written.submissions, [calc, koap]);
      // Шаг пройденным не стал, отправки нет (D45).
      expect(written.completedSteps, saved.completedSteps);
      verifyZeroInteractions(mocks.saveStep);
      await bloc.close();
    });

    test('правка — подача на своём месте', () async {
      restoreWith([calc, koap]);
      final edited = submission(CatalogFixture.calc, day: 5);
      final bloc = build()
        ..add(
          SubmissionsFormFinishedEvent(
            result: SubmissionSaved(edited),
            index: 0,
          ),
        );
      await pumpEventQueue();

      expect(bloc.state.submissions, [edited, koap]);
      await bloc.close();
    });

    test('удаление последней — список пуст, шаг снова «пусто»', () async {
      restoreWith([calc]);
      final bloc = build()
        ..add(
          const SubmissionsFormFinishedEvent(
            result: SubmissionDeleted(),
            index: 0,
          ),
        );
      await pumpEventQueue();

      expect(bloc.state.hasSubmissions, isFalse);
      expect(session.draft.submissions, isEmpty);
      await bloc.close();
    });

    test('не записалось — тост, список и сессия прежние', () async {
      restoreWith([calc]);
      when(() => mocks.saveSubmissions(any())).thenAnswer(
        (_) async => const Result<AppFailure, void>.failure(
          IntakeDraftNotSavedFailure(cause: 'keychain'),
        ),
      );
      final bloc = build();
      final commands = recordCommands(bloc);

      bloc.add(SubmissionsFormFinishedEvent(result: SubmissionSaved(koap)));
      await pumpEventQueue();

      expect(commands.single, isA<IntakeDraftNotSavedCommand>());
      expect(bloc.state.submissions, [calc]);
      expect(session.draft.submissions, [calc]);
      await bloc.close();
    });

    test('правка строки — форма с подачей и документом каталога', () async {
      restoreWith([koap]);
      final bloc = build()..add(const SubmissionsStartedEvent());
      await pumpEventQueue();

      expect(
        bloc.state.editArgsAt(0),
        SubmissionFormArgs.edit(submission: koap, item: CatalogFixture.koap),
      );
      await bloc.close();
    });
  });

  group('Ревью, итерация 1: загрузка каталога', () {
    test('подачи есть — до каталога «грузим», после — список', () async {
      session.restore(
        saved.copyWith(submissions: [submission(CatalogFixture.koap)]),
      );
      final catalog = Completer<Result<AppFailure, Catalog>>();
      when(() => mocks.loadCatalog(any())).thenAnswer((_) => catalog.future);
      final bloc = build()..add(const SubmissionsStartedEvent());
      await pumpEventQueue();

      expect(bloc.state.isLoadingCatalog, isTrue);

      catalog.complete(
        Result<AppFailure, Catalog>.success(CatalogFixture.catalog),
      );
      await pumpEventQueue();

      expect(bloc.state.isLoadingCatalog, isFalse);
      expect(bloc.state.catalog, CatalogFixture.catalog);
      await bloc.close();
    });

    test(
      'каталог не загрузился — «грузим» снят, строки без названий',
      () async {
        session.restore(
          saved.copyWith(submissions: [submission(CatalogFixture.koap)]),
        );
        when(() => mocks.loadCatalog(any())).thenAnswer(
          (_) async =>
              const Result<AppFailure, Catalog>.failure(NoConnectionFailure()),
        );
        final bloc = build()..add(const SubmissionsStartedEvent());
        await pumpEventQueue();

        expect(bloc.state.isLoadingCatalog, isFalse);
        expect(bloc.state.catalog, isNull);
        await bloc.close();
      },
    );

    test('подач нет — каталог не ждём', () {
      expect(build().state.isLoadingCatalog, isFalse);
    });
  });
}
