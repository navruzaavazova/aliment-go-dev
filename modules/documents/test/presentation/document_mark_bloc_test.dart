import 'package:alimony_core/alimony_core.dart';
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
    file: DocumentFixture.file,
    submission: submission,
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

    test('собран, не подан — S9-ready, плашка с числом дней', () async {
      final (bloc, _) = await opened(rendered());

      expect(bloc.state.phase, DocumentPhase.ready);
      expect(bloc.state.isSubmitted, isFalse);
      expect(bloc.state.markDays, 16);
    });

    test('срок шага в сутках или нет — плашка без числа', () async {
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

      expect(noDeadline.state.markDays, isNull);
      expect(calendar.state.markDays, isNull);
    });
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
        ),
      );

      bloc.add(const DocumentMarkTapped());
      await settle();

      expect(commands, isEmpty);
    });

    test('записано — S9-submitted, тост с датой, S8 перечитает', () async {
      final (bloc, commands) = await opened(rendered());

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

      expect(bloc.state.isSubmitted, isTrue);
      expect(bloc.state.submission, DocumentFixture.submission);
      expect(bloc.state.changed, isTrue);
      expect(bloc.state.file, DocumentFixture.file);
      expect(
        (commands.single as DocumentMarkedToast).dueDate,
        DocumentFixture.submissionDue,
      );
      verify(() => mocks.loadDocument(any())).called(1);
    });

    test('«Отметить ещё раз» — последняя подача', () async {
      final (bloc, _) = await opened(
        rendered(submission: DocumentFixture.submission),
      );
      final again = Submission(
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
            ),
            submission: again,
          ),
        ),
      );
      await settle();

      expect(bloc.state.submission, again);
      // Срок — от вручения 12.10: 16-й рабочий день — 03.11.
      expect(bloc.state.submissionDue, DateTime(2026, 11, 3));
    });

    test(
      'ещё раз датой раньше прошлой — тост по отправленной, S9 — по делу',
      () async {
        final (bloc, commands) = await opened(
          rendered(submission: DocumentFixture.submission),
        );
        final earlier = Submission(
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
              ),
              submission: earlier,
            ),
          ),
        );
        await settle();

        // Последняя в деле — прошлая отметка от 06.10, как покажет и S8.
        expect(bloc.state.submission, DocumentFixture.submission);
        expect(bloc.state.submissionDue, DocumentFixture.submissionDue);
        // Тост — по отправленной 02.10: 16-й рабочий день — 26.10.
        expect(
          (commands.single as DocumentMarkedToast).dueDate,
          DateTime(2026, 10, 26),
        );
      },
    );

    test('срок не считается — тост без даты', () async {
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

    test('срок шага в сутках — тост без даты до текстов AG-0023', () async {
      final (bloc, commands) = await opened(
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

      expect(bloc.state.isSubmitted, isTrue);
      expect((commands.single as DocumentMarkedToast).dueDate, isNull);
    });

    test('дела нет — ошибка без повтора', () async {
      final (bloc, commands) = await opened(rendered());

      bloc.add(const DocumentMarkFinished(SubmissionMarkCaseGone()));
      await settle();

      expect(bloc.state.phase, DocumentPhase.loadError);
      expect(bloc.state.canRetry, isFalse);
      expect(commands, isEmpty);
    });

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
