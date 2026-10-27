import 'package:alimony_core/alimony_core.dart';
import 'package:case_data/case_data.dart';
import 'package:documents/domain/entities/document_outcome.dart';
import 'package:documents/domain/entities/document_target.dart';
import 'package:documents/domain/entities/mark_submission_outcome.dart';
import 'package:documents/presentation/bloc/document_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../support/document_fixture.dart';
import '../support/document_mocks.dart';

/// S9: отметка подачи (AG-0022).
void main() {
  late DocumentMocks mocks;

  setUpAll(DocumentMocks.registerFallbacks);
  setUp(() => mocks = DocumentMocks());

  Future<void> settle() async {
    for (var i = 0; i < 10; i++) {
      await Future<void>.delayed(Duration.zero);
    }
  }

  DocumentRendered rendered({Submission? submission}) => DocumentRendered(
    DocumentFixture.passport,
    item: DocumentFixture.item,
    caseTitle: DocumentFixture.caseTitle,
    file: DocumentFixture.file,
    submission: submission,
    track: submission == null
        ? null
        : DocumentFixture.track(
            submission.id,
            dueAt: DocumentFixture.submissionDue,
          ),
  );

  Future<(DocumentBloc, List<DocumentCommand>)> opened(
    DocumentOutcome outcome, {
    DocumentTarget? target,
  }) async {
    mocks.whenLoaded(outcome);
    final bloc = mocks.bloc(target ?? DocumentFixture.markTarget);
    final commands = <DocumentCommand>[];
    final sub = bloc.uiCommandsStream.listen(commands.add);
    addTearDown(() async {
      await sub.cancel();
      await bloc.close();
    });
    bloc.add(const DocumentRequested());
    await settle();

    return (bloc, commands);
  }

  group('открытие', () {
    test('собран и подан по плану — S9-submitted, «Ответ до»', () async {
      final (bloc, _) = await opened(
        rendered(submission: DocumentFixture.submission),
      );

      expect(bloc.state.isSubmitted, isTrue);
      expect(bloc.state.submissionDue, DocumentFixture.submissionDue);
      expect(bloc.state.item, DocumentFixture.item);
    });

    test('собран, не подан — S9-ready, плашка по рабочим дням', () async {
      final (bloc, _) = await opened(rendered());

      expect(bloc.state.phase, DocumentPhase.ready);
      expect(bloc.state.isSubmitted, isFalse);
      expect(bloc.state.canMark, isTrue);
      expect(bloc.state.markBanner, MarkBannerKind.workingDays);
    });

    test(
      'срок шага в сутках — плашка с сутками; без срока — «Мои подачи»',
      () async {
        final (noDeadline, _) = await opened(
          rendered(),
          target: DocumentFixture.arrestTarget,
        );
        final (calendar, _) = await opened(
          rendered(),
          target: DocumentTarget(
            caseId: DocumentFixture.caseId,
            templateId: DocumentFixture.item.id,
            deadline: const Deadline(
              kind: DeadlineKind.calendarDays,
              value: 10,
              from: DeadlineFrom.delivery,
            ),
          ),
        );

        expect(noDeadline.state.markBanner, MarkBannerKind.noDeadline);
        expect(calendar.state.markBanner, MarkBannerKind.calendarDays);
      },
    );
  });

  group('«Отметить»', () {
    test('в S9-ready — форма с целью и документом каталога', () async {
      final (bloc, commands) = await opened(rendered());

      bloc.add(const DocumentMarkTapped());
      await settle();

      final command = commands.single as DocumentOpenMarkCommand;
      expect(command.target, DocumentFixture.markTarget);
      expect(command.item, DocumentFixture.item);
    });

    test('не собран — ничего', () async {
      final (bloc, commands) = await opened(
        const DocumentNeedsFields(
          DocumentFixture.passport,
          fields: DocumentFixture.arrestFields,
          item: DocumentFixture.item,
          caseTitle: DocumentFixture.caseTitle,
        ),
      );

      bloc.add(const DocumentMarkTapped());
      await settle();

      expect(commands, isEmpty);
    });

    test(
      'записано — S9-submitted, тост с датой трека, S8 перечитает',
      () async {
        final (bloc, commands) = await opened(rendered());

        bloc.add(
          DocumentMarkFinished(
            SubmissionMarked(
              DocumentFixture.caseEntity(
                submissions: [DocumentFixture.submission],
                tracks: [
                  DocumentFixture.track(
                    DocumentFixture.submission.id,
                    dueAt: DocumentFixture.submissionDue,
                  ),
                ],
              ),
              submission: DocumentFixture.submission,
            ),
          ),
        );
        await settle();

        expect(bloc.state.isSubmitted, isTrue);
        expect(bloc.state.submission, DocumentFixture.submission);
        expect(bloc.state.changed, isTrue);
        expect(bloc.state.file, DocumentFixture.file);
        expect(
          (commands.single as DocumentMarkedToast).dueDate,
          DocumentFixture.submissionDue,
        );
        verify(() => mocks.loadDocument(any())).called(1);
      },
    );

    test('«Отметить ещё раз» — последняя подача', () async {
      final (bloc, _) = await opened(
        rendered(submission: DocumentFixture.submission),
      );
      final again = Submission(
        id: 'sub-2',
        templateId: DocumentFixture.item.id,
        submittedAt: DateTime(2026, 10, 8),
        deliveredAt: DateTime(2026, 10, 12),
        channel: SubmissionChannel.post,
      );

      bloc.add(
        DocumentMarkFinished(
          SubmissionMarked(
            DocumentFixture.caseEntity(
              submissions: [DocumentFixture.submission, again],
              tracks: [
                DocumentFixture.track(
                  'sub-1',
                  dueAt: DocumentFixture.submissionDue,
                ),
                DocumentFixture.track('sub-2', dueAt: DateTime(2026, 11, 3)),
              ],
            ),
            submission: again,
          ),
        ),
      );
      await settle();

      expect(bloc.state.submission, again);
      expect(bloc.state.submissionDue, DateTime(2026, 11, 3));
    });

    test(
      'ещё раз датой раньше прошлой — тост по отправленной, S9 — по делу',
      () async {
        final (bloc, commands) = await opened(
          rendered(submission: DocumentFixture.submission),
        );
        final earlier = Submission(
          id: 'sub-2',
          templateId: DocumentFixture.item.id,
          submittedAt: DateTime(2026, 10, 2),
          deliveredAt: DateTime(2026, 10, 2),
          channel: SubmissionChannel.inPerson,
        );

        bloc.add(
          DocumentMarkFinished(
            SubmissionMarked(
              DocumentFixture.caseEntity(
                submissions: [DocumentFixture.submission, earlier],
                tracks: [
                  DocumentFixture.track(
                    'sub-1',
                    dueAt: DocumentFixture.submissionDue,
                  ),
                  DocumentFixture.track('sub-2', dueAt: DateTime(2026, 10, 26)),
                ],
              ),
              submission: earlier,
            ),
          ),
        );
        await settle();

        // Последняя в деле — прошлая отметка от 06.10, как покажет и S8.
        expect(bloc.state.submission, DocumentFixture.submission);
        expect(bloc.state.submissionDue, DocumentFixture.submissionDue);
        // Тост — по отправленной: она последняя в `facts.submissions`.
        expect(
          (commands.single as DocumentMarkedToast).dueDate,
          DateTime(2026, 10, 26),
        );
      },
    );

    test('у трека нет срока (в пути) — тост без даты', () async {
      final (bloc, commands) = await opened(
        rendered(),
        target: DocumentFixture.arrestTarget,
      );

      bloc.add(
        DocumentMarkFinished(
          SubmissionMarked(
            DocumentFixture.caseEntity(
              submissions: [DocumentFixture.submission],
            ),
            submission: DocumentFixture.submission,
          ),
        ),
      );
      await settle();

      // Без дня плана — последняя подача документа: её только что записали.
      expect(bloc.state.isSubmitted, isTrue);
      expect((commands.single as DocumentMarkedToast).dueDate, isNull);
    });

    test('срок трека в сутках — тост «Решение ждём»', () async {
      final (bloc, commands) = await opened(rendered());

      bloc.add(
        DocumentMarkFinished(
          SubmissionMarked(
            DocumentFixture.caseEntity(
              submissions: [DocumentFixture.submission],
              tracks: [
                DocumentFixture.track(
                  DocumentFixture.submission.id,
                  dueAt: DateTime(2026, 10, 16),
                  kind: TrackDeadlineKind.calendarDays,
                  state: SubmissionTrackState.check,
                ),
              ],
            ),
            submission: DocumentFixture.submission,
          ),
        ),
      );
      await settle();

      final toast = commands.single as DocumentMarkedToast;
      expect(toast.dueDate, DateTime(2026, 10, 16));
      expect(toast.isDecision, isTrue);
    });

    test('S9-submitted «Мои подачи» — команда с названием дела', () async {
      final (bloc, commands) = await opened(
        rendered(submission: DocumentFixture.submission),
      );

      bloc.add(const DocumentSubmissionsTapped());
      await settle();

      expect(
        (commands.single as DocumentOpenSubmissionsCommand).caseTitle,
        DocumentFixture.caseTitle,
      );
    });

    test('с «Мои подачи» с изменениями — S9 перечитан, changed', () async {
      final (bloc, _) = await opened(
        rendered(submission: DocumentFixture.submission),
      );

      bloc.add(const DocumentSubmissionsClosed(changed: true));
      await settle();

      expect(bloc.state.changed, isTrue);
      verify(() => mocks.loadDocument(any())).called(2);
    });

    test('«из каталога» — плашки «Отметить» нет', () async {
      final (bloc, _) = await opened(
        rendered(),
        target: DocumentTarget.fromCatalog(
          caseId: DocumentFixture.caseId,
          templateId: DocumentFixture.item.id,
        ),
      );

      expect(bloc.state.phase, DocumentPhase.ready);
      expect(bloc.state.canMark, isFalse);
      expect(bloc.state.caseTitle, DocumentFixture.caseTitle);
    });

    test('дела нет — ошибка без повтора', () async {
      final (bloc, commands) = await opened(rendered());

      bloc.add(const DocumentMarkFinished(SubmissionMarkCaseGone()));
      await settle();

      expect(bloc.state.phase, DocumentPhase.loadError);
      expect(bloc.state.canRetry, isFalse);
      expect(commands, isEmpty);
    });

    test(
      'завершили на другом устройстве — S9 перечитывается (Д-112)',
      () async {
        final (bloc, _) = await opened(rendered());
        clearInteractions(mocks.loadDocument);
        mocks.whenLoaded(
          DocumentRendered(
            DocumentFixture.passport,
            item: DocumentFixture.item,
            caseTitle: DocumentFixture.caseTitle,
            file: DocumentFixture.file,
            isArchived: true,
          ),
        );

        bloc.add(const DocumentMarkFinished(SubmissionMarkCaseArchived()));
        await settle();

        verify(() => mocks.loadDocument(any())).called(1);
        // S8 под S9 перечитается.
        expect(bloc.state.changed, isTrue);
        expect(bloc.state.isReadOnly, isTrue);
      },
    );

    test('«назад» с формы — ничего', () async {
      final (bloc, commands) = await opened(rendered());
      final before = bloc.state;

      bloc.add(const DocumentMarkFinished(null));
      await settle();

      expect(bloc.state, before);
      expect(commands, isEmpty);
    });

    test('правка поля после отметки — дозаполнение, не S9-submitted', () async {
      final (bloc, _) = await opened(
        rendered(submission: DocumentFixture.submission),
      );

      bloc.add(const DocumentFieldChanged(field: 'a', text: 'b'));
      await settle();

      expect(bloc.state.phase, DocumentPhase.fill);
      expect(bloc.state.isSubmitted, isFalse);
    });
  });

  test('toString — без дат подачи', () async {
    final (bloc, _) = await opened(
      rendered(submission: DocumentFixture.submission),
    );

    expect(bloc.state.toString(), isNot(contains('2026')));
    expect(bloc.state.toString(), contains('submitted: true'));
  });
}
