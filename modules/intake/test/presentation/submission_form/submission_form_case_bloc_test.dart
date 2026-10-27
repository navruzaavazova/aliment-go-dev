import 'package:alimony_core/alimony_core.dart';
import 'package:case_data/case_data.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intake/domain/usecases/add_submission_use_case.dart';
import 'package:intake/domain/usecases/delete_submission_use_case.dart';
import 'package:intake/domain/usecases/update_submission_use_case.dart';
import 'package:intake/presentation/shared/intake_error.dart';
import 'package:intake/presentation/submission_form/bloc/submission_form_bloc.dart';
import 'package:intake/presentation/submission_form/submission_due_caption.dart';
import 'package:intake/presentation/submission_form/submission_form.dart';
import 'package:intake/presentation/submission_form/submission_form_args.dart';
import 'package:mocktail/mocktail.dart';

import '../../support/case_form_fixture.dart';
import '../../support/catalog_fixture.dart';
import '../../support/commands.dart';
import '../../support/intake_mocks.dart';

/// Форма подачи S4.5b из «Мои подачи» (AG-0023): новая и правка, сама
/// пишет в дело.
void main() {
  late MockAddSubmissionUseCase addSubmission;
  late MockUpdateSubmissionUseCase updateSubmission;
  late MockDeleteSubmissionUseCase deleteSubmission;

  setUpAll(() {
    registerFallbackValue(
      AddSubmissionParams(caseId: '', submission: CaseFormFixture.submission),
    );
    registerFallbackValue(
      UpdateSubmissionParams(
        caseId: '',
        submissionId: '',
        submission: CaseFormFixture.submission,
      ),
    );
    registerFallbackValue(
      const DeleteSubmissionParams(caseId: '', submissionId: ''),
    );
  });

  setUp(() {
    addSubmission = MockAddSubmissionUseCase();
    updateSubmission = MockUpdateSubmissionUseCase();
    deleteSubmission = MockDeleteSubmissionUseCase();
  });

  SubmissionFormBloc build(SubmissionFormArgs args) => SubmissionFormBloc(
    args: args,
    clock: FixedClock(),
    resolver: DeadlineResolver(WorkingDayCalendar.ru()),
    addSubmission: addSubmission,
    updateSubmission: updateSubmission,
    deleteSubmission: deleteSubmission,
  );

  void stubUpdate(Result<AppFailure, Case> result) =>
      when(() => updateSubmission(any())).thenAnswer((_) async => result);

  void stubDelete(Result<AppFailure, Case> result) =>
      when(() => deleteSubmission(any())).thenAnswer((_) async => result);

  Future<void> settle() => pumpEventQueue();

  SubmissionFormResult finished(List<SubmissionFormCommand> commands) =>
      commands.whereType<SubmissionFormFinishCommand>().single.result;

  group('новая из «Мои подачи»', () {
    test('открытие: блок ответа есть, подписи срока нет', () async {
      final bloc = build(CaseFormFixture.create());

      expect(bloc.state.isFromCase, isTrue);
      expect(bloc.state.isEditing, isFalse);
      expect(bloc.state.form.asksResponse, isTrue);
      expect(bloc.state.dueCaption, isNull);
      await bloc.close();
    });

    test('сохранение — addSubmission в дело, итог SubmissionAdded', () async {
      when(() => addSubmission(any()))
          .thenAnswer((_) async => Result.success(CaseFormFixture.caseEntity));
      final bloc = build(CaseFormFixture.create());
      final commands = recordCommands(bloc);

      bloc
        ..add(
          const SubmissionFormTextChangedEvent(
            SubmissionField.submittedAt,
            '18.09.2026',
          ),
        )
        ..add(const SubmissionFormSaveTappedEvent());
      await settle();

      final params =
          verify(() => addSubmission(captureAny())).captured.single
              as AddSubmissionParams;
      expect(params.caseId, CaseFormFixture.caseId);
      expect(params.submission.submittedAt, DateTime(2026, 9, 18));
      expect(finished(commands), isA<SubmissionAdded>());
      await bloc.close();
    });

    test('404 — SubmissionCaseGone', () async {
      when(() => addSubmission(any()))
          .thenAnswer((_) async => const Result.failure(CaseNotFoundFailure()));
      final bloc = build(CaseFormFixture.create());
      final commands = recordCommands(bloc);

      bloc
        ..add(
          const SubmissionFormTextChangedEvent(
            SubmissionField.submittedAt,
            '18.09.2026',
          ),
        )
        ..add(const SubmissionFormSaveTappedEvent());
      await settle();

      expect(finished(commands), const SubmissionCaseGone());
      await bloc.close();
    });

    test('409 case_archived — закрыть, дело перечитают (Д-112)', () async {
      when(() => addSubmission(any()))
          .thenAnswer((_) async => const Result.failure(CaseArchivedFailure()));
      final bloc = build(CaseFormFixture.create());
      final commands = recordCommands(bloc);

      bloc
        ..add(
          const SubmissionFormTextChangedEvent(
            SubmissionField.submittedAt,
            '18.09.2026',
          ),
        )
        ..add(const SubmissionFormSaveTappedEvent());
      await settle();

      expect(finished(commands), const SubmissionCaseArchived());
      expect(commands, hasLength(1));
      expect(bloc.state.isSaving, isFalse);
      verify(() => addSubmission(any())).called(1);
      verifyNever(() => updateSubmission(any()));
      await bloc.close();
    });
  });

  group('правка — подпись срока из трека', () {
    test('ждём ответа — «Ответ ждём до D» из трека', () async {
      final bloc = build(CaseFormFixture.edit());

      expect(bloc.state.isEditing, isTrue);
      expect(
        bloc.state.dueCaption,
        SubmissionDueCaption(
          date: DateTime(2026, 9, 25),
          days: 16,
          kind: SubmissionDueCaptionKind.response,
        ),
      );
      await bloc.close();
    });

    test(
      'правка даты вручения снимает подпись, возврат — возвращает',
      () async {
        final bloc = build(CaseFormFixture.edit())
          ..add(
            const SubmissionFormTextChangedEvent(
              SubmissionField.deliveredAt,
              '04.09.2026',
            ),
          );
        await settle();
        expect(bloc.state.dueCaption, isNull);

        bloc.add(
          const SubmissionFormTextChangedEvent(
            SubmissionField.deliveredAt,
            '03.09.2026',
          ),
        );
        await settle();
        expect(bloc.state.dueCaption?.date, DateTime(2026, 9, 25));
        await bloc.close();
      },
    );

    test('ответ не трогает подпись срока от вручения', () async {
      final bloc = build(CaseFormFixture.edit())
        ..add(
          const SubmissionFormAnswerSelectedEvent((
            response: SubmissionResponse.formalReply,
            refusalKind: null,
          )),
        );
      await settle();

      expect(bloc.state.dueCaption?.kind, SubmissionDueCaptionKind.response);
      await bloc.close();
    });

    test('проверка 157 УК в сутках — «Решение ждём»', () async {
      final bloc = build(
        CaseFormFixture.edit(
          track: SubmissionTrack(
            submissionId: CaseFormFixture.submissionId,
            state: SubmissionTrackState.check,
            deadlineKind: TrackDeadlineKind.calendarDays,
            deadlineFrom: TrackDeadlineFrom.delivery,
            deadlineTotal: 10,
            dueAt: DateTime(2026, 9, 13),
            exitInPlan: false,
          ),
        ),
      );

      expect(bloc.state.dueCaption?.kind, SubmissionDueCaptionKind.decision);
      expect(bloc.state.dueCaption?.days, 10);
      await bloc.close();
    });

    test(
      'отказ — «Жалобу — до D» под датой ответа; смена ответа снимает',
      () async {
        final bloc = build(
          CaseFormFixture.edit(
            submission: CaseFormFixture.refused,
            track: CaseFormFixture.appealTrack,
          ),
        );

        expect(
          bloc.state.dueCaption,
          SubmissionDueCaption(
            date: DateTime(2026, 9, 24),
            days: 10,
            kind: SubmissionDueCaptionKind.appeal,
          ),
        );
        expect(bloc.state.dueCaption!.isUnderResponse, isTrue);

        bloc.add(
          const SubmissionFormTextChangedEvent(
            SubmissionField.responseAt,
            '11.09.2026',
          ),
        );
        await settle();
        expect(bloc.state.dueCaption, isNull);
        await bloc.close();
      },
    );

    test('определение в сутках — «Жалобу в суд»', () async {
      final bloc = build(
        CaseFormFixture.edit(
          submission: CaseFormFixture.refused,
          track: SubmissionTrack(
            submissionId: CaseFormFixture.submissionId,
            state: SubmissionTrackState.appeal,
            deadlineKind: TrackDeadlineKind.calendarDays,
            deadlineFrom: TrackDeadlineFrom.decision,
            deadlineTotal: 10,
            dueAt: DateTime(2026, 9, 20),
            exitInPlan: false,
          ),
        ),
      );

      expect(bloc.state.dueCaption?.kind, SubmissionDueCaptionKind.courtAppeal);
      await bloc.close();
    });

    test('срок вышел или нет трека — подписи нет', () async {
      final overdue = build(
        CaseFormFixture.edit(
          track: SubmissionTrack(
            submissionId: CaseFormFixture.submissionId,
            state: SubmissionTrackState.overdue,
            deadlineKind: TrackDeadlineKind.workingDays,
            deadlineFrom: TrackDeadlineFrom.delivery,
            deadlineTotal: 16,
            dueAt: DateTime(2026, 9, 10),
            exitInPlan: false,
          ),
        ),
      );
      final noTrack = build(
        SubmissionFormArgs.editInCase(
          caseId: CaseFormFixture.caseId,
          submission: CaseFormFixture.submission,
          item: CatalogFixture.calc,
        ),
      );

      expect(overdue.state.dueCaption, isNull);
      expect(noTrack.state.dueCaption, isNull);
      await overdue.close();
      await noTrack.close();
    });
  });

  group('правка — сохранение', () {
    test('updateSubmission с id подачи, итог SubmissionUpdated', () async {
      stubUpdate(Result.success(CaseFormFixture.caseEntity));
      final bloc = build(CaseFormFixture.edit());
      final commands = recordCommands(bloc);

      bloc
        ..add(
          const SubmissionFormAnswerSelectedEvent((
            response: SubmissionResponse.formalReply,
            refusalKind: null,
          )),
        )
        ..add(
          const SubmissionFormTextChangedEvent(
            SubmissionField.responseAt,
            '15.09.2026',
          ),
        )
        ..add(const SubmissionFormSaveTappedEvent());
      await settle();

      final params =
          verify(() => updateSubmission(captureAny())).captured.single
              as UpdateSubmissionParams;
      expect(params.caseId, CaseFormFixture.caseId);
      expect(params.submissionId, CaseFormFixture.submissionId);
      expect(params.submission.id, CaseFormFixture.submissionId);
      expect(params.submission.response, SubmissionResponse.formalReply);
      expect(finished(commands), SubmissionUpdated(CaseFormFixture.caseEntity));
      expect(bloc.state.isSaving, isFalse);
      verifyNever(() => addSubmission(any()));
      await bloc.close();
    });

    test('404 — SubmissionGone', () async {
      stubUpdate(const Result.failure(SubmissionGoneFailure()));
      final bloc = build(CaseFormFixture.edit());
      final commands = recordCommands(bloc);

      bloc.add(const SubmissionFormSaveTappedEvent());
      await settle();

      expect(finished(commands), const SubmissionGone());
      await bloc.close();
    });

    test('409 case_archived — закрыть, дело перечитают (Д-112)', () async {
      stubUpdate(const Result.failure(CaseArchivedFailure()));
      final bloc = build(CaseFormFixture.edit());
      final commands = recordCommands(bloc);

      bloc.add(const SubmissionFormSaveTappedEvent());
      await settle();

      expect(finished(commands), const SubmissionCaseArchived());
      await bloc.close();
    });

    test('422 по дате ответа — ошибка у поля с текстом сервера', () async {
      stubUpdate(
        Result.failure(
          FieldValidationFailure(
            message: 'invalid',
            fields: const ['response_at'],
            fieldMessages: const {'response_at': 'Раньше вручения'},
          ),
        ),
      );
      final bloc = build(
        CaseFormFixture.edit(
          submission: CaseFormFixture.refused,
          track: CaseFormFixture.appealTrack,
        ),
      );
      final commands = recordCommands(bloc);

      bloc.add(const SubmissionFormSaveTappedEvent());
      await settle();

      expect(bloc.state.errors, {
        SubmissionField.responseAt: IntakeError.rejected,
      });
      expect(bloc.state.rejectedTexts, {
        SubmissionField.responseAt: 'Раньше вручения',
      });
      expect(commands.single, isA<SubmissionFormScrollToFieldCommand>());
      await bloc.close();
    });

    test('сеть — тост с «Повторить», форма на месте', () async {
      stubUpdate(const Result.failure(NoConnectionFailure()));
      final bloc = build(CaseFormFixture.edit());
      final commands = recordCommands(bloc);

      bloc.add(const SubmissionFormSaveTappedEvent());
      await settle();

      expect(
        (commands.single as SubmissionFormSaveFailedToast).canRetry,
        isTrue,
      );
      expect(bloc.state.isSaving, isFalse);
      await bloc.close();
    });
  });

  group('правка — удаление', () {
    test(
      'подтверждено — загрузка, deleteSubmission, итог SubmissionRemoved',
      () async {
        stubDelete(Result.success(CaseFormFixture.caseEntity));
        final bloc = build(CaseFormFixture.edit());
        final commands = recordCommands(bloc);
        final saving = <bool>[];
        bloc.stream.listen((state) => saving.add(state.isSaving));

        bloc
          ..add(const SubmissionFormDeleteTappedEvent())
          ..add(const SubmissionFormDeleteConfirmedEvent());
        await settle();

        expect(commands.first, isA<SubmissionFormConfirmDeleteCommand>());
        expect(saving, [true, false]);
        final params =
            verify(() => deleteSubmission(captureAny())).captured.single
                as DeleteSubmissionParams;
        expect(
          params,
          const DeleteSubmissionParams(
            caseId: CaseFormFixture.caseId,
            submissionId: CaseFormFixture.submissionId,
          ),
        );
        expect(
          finished(commands),
          SubmissionRemoved(CaseFormFixture.caseEntity),
        );
        await bloc.close();
      },
    );

    test('404 — SubmissionGone', () async {
      stubDelete(const Result.failure(SubmissionGoneFailure()));
      final bloc = build(CaseFormFixture.edit());
      final commands = recordCommands(bloc);

      bloc.add(const SubmissionFormDeleteConfirmedEvent());
      await settle();

      expect(finished(commands), const SubmissionGone());
      await bloc.close();
    });

    test('удаление: 409 case_archived — закрыть (Д-112)', () async {
      stubDelete(const Result.failure(CaseArchivedFailure()));
      final bloc = build(CaseFormFixture.edit());
      final commands = recordCommands(bloc);

      bloc.add(const SubmissionFormDeleteConfirmedEvent());
      await settle();

      expect(finished(commands), const SubmissionCaseArchived());
      await bloc.close();
    });

    test('сеть — тост удаления, 401 — тихо', () async {
      stubDelete(const Result.failure(NoConnectionFailure()));
      final bloc = build(CaseFormFixture.edit());
      final commands = recordCommands(bloc);

      bloc.add(const SubmissionFormDeleteConfirmedEvent());
      await settle();
      expect(commands.single, isA<SubmissionFormDeleteFailedToast>());

      stubDelete(const Result.failure(UnauthorizedFailure(statusCode: 401)));
      bloc.add(const SubmissionFormDeleteConfirmedEvent());
      await settle();
      expect(commands, hasLength(1));
      expect(bloc.state.isSaving, isFalse);
      await bloc.close();
    });

    test('из анкеты — итог SubmissionDeleted, в дело не пишется', () async {
      final bloc = build(
        SubmissionFormArgs.edit(
          submission: CaseFormFixture.submission,
          item: CatalogFixture.calc,
        ),
      );
      final commands = recordCommands(bloc);

      bloc.add(const SubmissionFormDeleteConfirmedEvent());
      await settle();

      expect(finished(commands), const SubmissionDeleted());
      verifyNever(() => deleteSubmission(any()));
      await bloc.close();
    });
  });
}
