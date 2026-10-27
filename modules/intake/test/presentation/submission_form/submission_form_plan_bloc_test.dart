import 'dart:async';

import 'package:alimony_core/alimony_core.dart';
import 'package:case_data/case_data.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intake/domain/usecases/add_submission_use_case.dart';
import 'package:intake/presentation/shared/intake_error.dart';
import 'package:intake/presentation/submission_form/bloc/submission_form_bloc.dart';
import 'package:intake/presentation/submission_form/submission_due_caption.dart';
import 'package:intake/presentation/submission_form/submission_form.dart';
import 'package:intake/presentation/submission_form/submission_form_args.dart';
import 'package:mocktail/mocktail.dart';

import '../../support/catalog_fixture.dart';
import '../../support/commands.dart';
import '../../support/intake_mocks.dart';
import '../../support/plan_form_fixture.dart';

/// Форма подачи S4.5b, открытая с S9 (AG-0022): сама пишет подачу в дело.
void main() {
  late MockAddSubmissionUseCase addSubmission;

  setUpAll(() {
    registerFallbackValue(
      AddSubmissionParams(
        caseId: '',
        submission: Submission(
          templateId: '',
          submittedAt: DateTime(2026),
          channel: SubmissionChannel.inPerson,
        ),
      ),
    );
  });

  setUp(() => addSubmission = MockAddSubmissionUseCase());

  SubmissionFormBloc build([SubmissionFormArgs? args]) => SubmissionFormBloc(
    args: args ?? PlanFormFixture.args(),
    clock: FixedClock(),
    resolver: DeadlineResolver(WorkingDayCalendar.ru()),
    addSubmission: addSubmission,
    updateSubmission: MockUpdateSubmissionUseCase(),
    deleteSubmission: MockDeleteSubmissionUseCase(),
  );

  void stubAdd(Result<AppFailure, Case> result) =>
      when(() => addSubmission(any())).thenAnswer((_) async => result);

  Future<void> settle() => pumpEventQueue();

  group('открытие', () {
    test('лично, сегодня, без ответа; срок от сегодня', () async {
      final bloc = build();
      final state = bloc.state;

      expect(state.isFromPlan, isTrue);
      expect(state.form.channel, SubmissionChannel.inPerson);
      expect(state.form.submittedAt, '20.09.2026');
      expect(state.form.asksResponse, isFalse);
      expect(
        state.dueCaption,
        SubmissionDueCaption(
          date: PlanFormFixture.dueFromToday,
          days: PlanFormFixture.deadline.value,
          kind: SubmissionDueCaptionKind.response,
        ),
      );
      await bloc.close();
    });

    test('у шага нет срока — подписи срока нет', () async {
      final bloc = build(PlanFormFixture.args(deadline: null));

      expect(bloc.state.dueCaption, isNull);
      await bloc.close();
    });

    test('срок в сутках — «Решение ждём», сутки от вручения', () async {
      final bloc = build(
        PlanFormFixture.args(
          deadline: const Deadline(
            kind: DeadlineKind.calendarDays,
            value: 10,
            from: DeadlineFrom.delivery,
          ),
        ),
      );

      // Сегодня 20.09.2026 + 10 суток.
      expect(
        bloc.state.dueCaption,
        SubmissionDueCaption(
          date: DateTime(2026, 9, 30),
          days: 10,
          kind: SubmissionDueCaptionKind.decision,
        ),
      );
      await bloc.close();
    });
  });

  group('срок', () {
    test('почтой — от вручения; пусто — без срока', () async {
      final bloc = build()
        ..add(const SubmissionFormChannelChangedEvent(SubmissionChannel.post));
      await settle();
      expect(bloc.state.dueCaption, isNull);

      bloc.add(
        const SubmissionFormTextChangedEvent(
          SubmissionField.deliveredAt,
          '25.09.2026',
        ),
      );
      await settle();
      // 25.09 — пятница; 16-й рабочий день — 19.10.
      expect(bloc.state.dueCaption?.date, DateTime(2026, 10, 19));
      await bloc.close();
    });

    test('лично — от даты подачи; недописанная — без срока', () async {
      final bloc = build()
        ..add(
          const SubmissionFormTextChangedEvent(
            SubmissionField.submittedAt,
            '18.09.20',
          ),
        );
      await settle();
      expect(bloc.state.dueCaption, isNull);

      bloc.add(
        const SubmissionFormTextChangedEvent(
          SubmissionField.submittedAt,
          '18.09.2026',
        ),
      );
      await settle();
      expect(bloc.state.dueCaption?.date, DateTime(2026, 10, 12));
      await bloc.close();
    });
  });

  group('сохранение', () {
    test('почтой без вручения — уходит без delivered_at (D63)', () async {
      stubAdd(Result.success(PlanFormFixture.caseEntity));
      final bloc = build()
        ..add(const SubmissionFormChannelChangedEvent(SubmissionChannel.post))
        ..add(
          const SubmissionFormTextChangedEvent(
            SubmissionField.trackingNumber,
            '80084512345678',
          ),
        )
        ..add(const SubmissionFormSaveTappedEvent());
      await settle();

      expect(bloc.state.errors, isEmpty);
      final params =
          verify(() => addSubmission(captureAny())).captured.single
              as AddSubmissionParams;
      expect(params.submission.channel, SubmissionChannel.post);
      expect(params.submission.deliveredAt, isNull);
      await bloc.close();
    });

    test('дата раньше дня плана — запроса нет, прокрутка к полю', () async {
      final bloc = build();
      final commands = recordCommands(bloc);

      bloc
        ..add(
          const SubmissionFormTextChangedEvent(
            SubmissionField.submittedAt,
            '14.09.2026',
          ),
        )
        ..add(const SubmissionFormSaveTappedEvent());
      await settle();

      expect(bloc.state.errors, {
        SubmissionField.submittedAt: IntakeError.submittedBeforePlan,
      });
      expect(
        (commands.single as SubmissionFormScrollToFieldCommand).field,
        SubmissionField.submittedAt,
      );
      verifyNever(() => addSubmission(any()));
      await bloc.close();
    });

    test('успех — подача в дело, итог с делом', () async {
      stubAdd(Result.success(PlanFormFixture.caseEntity));
      final bloc = build();
      final commands = recordCommands(bloc);
      final states = <SubmissionFormState>[];
      bloc.stream.listen(states.add);

      bloc.add(const SubmissionFormSaveTappedEvent());
      await settle();

      expect(states.map((state) => state.isSaving), [true, false]);
      expect(
        (commands.single as SubmissionFormFinishCommand).result,
        SubmissionAdded(
          PlanFormFixture.caseEntity,
          submission: PlanFormFixture.sent,
        ),
      );
      final params =
          verify(() => addSubmission(captureAny())).captured.single
              as AddSubmissionParams;
      expect(params.caseId, PlanFormFixture.caseId);
      expect(
        params.submission,
        Submission(
          templateId: CatalogFixture.calc.id,
          submittedAt: DateTime(2026, 9, 20),
          deliveredAt: DateTime(2026, 9, 20),
          channel: SubmissionChannel.inPerson,
        ),
      );
      await bloc.close();
    });

    test('пока пишется — поля, «назад» и второй тап не действуют', () async {
      final pending = Completer<Result<AppFailure, Case>>();
      when(() => addSubmission(any())).thenAnswer((_) => pending.future);
      final bloc = build();
      final commands = recordCommands(bloc);

      bloc.add(const SubmissionFormSaveTappedEvent());
      await settle();
      expect(bloc.state.isSaving, isTrue);

      bloc
        ..add(const SubmissionFormChannelChangedEvent(SubmissionChannel.post))
        ..add(
          const SubmissionFormTextChangedEvent(
            SubmissionField.submittedAt,
            '01.09.2026',
          ),
        )
        ..add(const SubmissionFormBackTappedEvent())
        ..add(const SubmissionFormSaveTappedEvent());
      await settle();

      expect(bloc.state.form.channel, SubmissionChannel.inPerson);
      expect(bloc.state.form.submittedAt, '20.09.2026');
      expect(commands, isEmpty);

      pending.complete(Result.success(PlanFormFixture.caseEntity));
      await settle();
      verify(() => addSubmission(any())).called(1);
      expect(commands.single, isA<SubmissionFormFinishCommand>());
      await bloc.close();
    });

    test(
      '422 почтой по delivered_at — текст сервера у поля вручения',
      () async {
        stubAdd(
          Result.failure(
            FieldValidationFailure(
              message: 'invalid',
              fields: const ['delivered_at'],
              fieldMessages: const {'delivered_at': 'Позже сегодняшней'},
            ),
          ),
        );
        final bloc = build();
        final commands = recordCommands(bloc);

        bloc
          ..add(const SubmissionFormChannelChangedEvent(SubmissionChannel.post))
          ..add(
            const SubmissionFormTextChangedEvent(
              SubmissionField.trackingNumber,
              '80084512345678',
            ),
          )
          ..add(
            const SubmissionFormTextChangedEvent(
              SubmissionField.deliveredAt,
              '20.09.2026',
            ),
          )
          ..add(const SubmissionFormSaveTappedEvent());
        await settle();

        expect(bloc.state.isSaving, isFalse);
        expect(bloc.state.errors, {
          SubmissionField.deliveredAt: IntakeError.rejected,
        });
        expect(bloc.state.rejectedTexts, {
          SubmissionField.deliveredAt: 'Позже сегодняшней',
        });
        expect(
          (commands.single as SubmissionFormScrollToFieldCommand).field,
          SubmissionField.deliveredAt,
        );

        // Правка поля снимает и ошибку, и текст сервера.
        bloc.add(
          const SubmissionFormTextChangedEvent(
            SubmissionField.deliveredAt,
            '19.09.2026',
          ),
        );
        await settle();
        expect(bloc.state.errors, isEmpty);
        expect(bloc.state.rejectedTexts, isEmpty);
        await bloc.close();
      },
    );

    test('422 лично по delivered_at без текста — у даты подачи', () async {
      stubAdd(
        Result.failure(
          FieldValidationFailure(
            message: 'invalid',
            fields: const ['delivered_at'],
            fieldMessages: const {},
          ),
        ),
      );
      final bloc = build()..add(const SubmissionFormSaveTappedEvent());
      await settle();

      expect(bloc.state.errors, {
        SubmissionField.submittedAt: IntakeError.rejected,
      });
      expect(bloc.state.rejectedTexts, isEmpty);
      await bloc.close();
    });

    test('422 не по полям формы — тост без «Повторить»', () async {
      stubAdd(
        Result.failure(
          FieldValidationFailure(
            message: 'invalid',
            fields: const ['template_id'],
            fieldMessages: const {},
          ),
        ),
      );
      final bloc = build();
      final commands = recordCommands(bloc);

      bloc.add(const SubmissionFormSaveTappedEvent());
      await settle();

      expect(bloc.state.errors, isEmpty);
      expect(
        (commands.single as SubmissionFormSaveFailedToast).canRetry,
        isFalse,
      );
      await bloc.close();
    });

    test('404 — итог «дела нет»', () async {
      stubAdd(const Result.failure(CaseNotFoundFailure()));
      final bloc = build();
      final commands = recordCommands(bloc);

      bloc.add(const SubmissionFormSaveTappedEvent());
      await settle();

      expect(
        (commands.single as SubmissionFormFinishCommand).result,
        const SubmissionCaseGone(),
      );
      await bloc.close();
    });

    test(
      '409 case_archived — закрыть с итогом «дело завершено» (Д-112)',
      () async {
        stubAdd(const Result.failure(CaseArchivedFailure()));
        final bloc = build();
        final commands = recordCommands(bloc);

        bloc.add(const SubmissionFormSaveTappedEvent());
        await settle();

        expect(
          (commands.single as SubmissionFormFinishCommand).result,
          const SubmissionCaseArchived(),
        );
        expect(bloc.state.isSaving, isFalse);
        verify(() => addSubmission(any())).called(1);
        await bloc.close();
      },
    );

    test('сеть — тост с «Повторить», введённое на месте', () async {
      stubAdd(const Result.failure(NoConnectionFailure()));
      final bloc = build();
      final commands = recordCommands(bloc);

      bloc
        ..add(const SubmissionFormChannelChangedEvent(SubmissionChannel.post))
        ..add(
          const SubmissionFormTextChangedEvent(
            SubmissionField.trackingNumber,
            '80084512345678',
          ),
        )
        ..add(
          const SubmissionFormTextChangedEvent(
            SubmissionField.deliveredAt,
            '20.09.2026',
          ),
        )
        ..add(const SubmissionFormSaveTappedEvent());
      await settle();

      expect(bloc.state.isSaving, isFalse);
      expect(bloc.state.form.deliveredAt, '20.09.2026');
      expect(
        (commands.single as SubmissionFormSaveFailedToast).canRetry,
        isTrue,
      );
      await bloc.close();
    });

    test('401 — только снять загрузку', () async {
      stubAdd(const Result.failure(UnauthorizedFailure(statusCode: 401)));
      final bloc = build();
      final commands = recordCommands(bloc);

      bloc.add(const SubmissionFormSaveTappedEvent());
      await settle();

      expect(bloc.state.isSaving, isFalse);
      expect(commands, isEmpty);
      await bloc.close();
    });
  });

  test('из анкеты — итог формой, в дело ничего не пишется', () async {
    final bloc = build(SubmissionFormArgs.create(CatalogFixture.calc));
    final commands = recordCommands(bloc);

    bloc
      ..add(
        const SubmissionFormTextChangedEvent(
          SubmissionField.submittedAt,
          '01.06.2024',
        ),
      )
      ..add(const SubmissionFormSaveTappedEvent());
    await settle();

    expect(bloc.state.dueCaption, isNull);
    expect(
      (commands.single as SubmissionFormFinishCommand).result,
      isA<SubmissionSaved>(),
    );
    verifyNever(() => addSubmission(any()));
    await bloc.close();
  });

  test('«назад» — закрыть без итога', () async {
    final bloc = build();
    final commands = recordCommands(bloc);

    bloc.add(const SubmissionFormBackTappedEvent());
    await settle();

    expect(commands.single, isA<SubmissionFormCloseCommand>());
    await bloc.close();
  });
}
