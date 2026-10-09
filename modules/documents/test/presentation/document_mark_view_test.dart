import 'package:alimony_core/alimony_core.dart';
import 'package:documents/domain/entities/document_outcome.dart';
import 'package:documents/domain/entities/document_target.dart';
import 'package:documents/domain/entities/mark_submission_outcome.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui_kit/ui_kit.dart';

import '../support/document_fixture.dart';
import '../support/document_harness.dart';

/// S9: плашка «Отметить» и S9-submitted (AG-0022).
void main() {
  late DocumentHarness harness;

  setUp(() async => harness = await DocumentHarness.setUp());

  DocumentRendered rendered({Submission? submission, DateTime? dueAt}) =>
      DocumentRendered(
        DocumentFixture.passport,
        item: DocumentFixture.item,
        caseTitle: DocumentFixture.caseTitle,
        file: DocumentFixture.file,
        submission: submission,
        track: submission == null || dueAt == null
            ? null
            : DocumentFixture.track(submission.id, dueAt: dueAt),
      );

  AppButton button(WidgetTester tester, String label) => tester.widget(
    find.ancestor(of: find.text(label), matching: find.byType(AppButton)),
  );

  testWidgets('S9-ready — плашка с числом дней, «Отметить» открывает форму', (
    tester,
  ) async {
    harness.mocks.whenLoaded(rendered());
    await harness.pump(tester, target: DocumentFixture.markTarget);

    expect(
      find.text(
        'После подачи отметьте дату — с неё пойдёт отсчёт 16 рабочих дней.',
      ),
      findsOneWidget,
    );
    expect(button(tester, 'Скачать .docx').variant, ButtonVariant.primaryGlow);

    await tester.tap(find.text('Отметить'));
    await tester.pumpAndSettle();

    expect(harness.router.marks.single.$1, DocumentFixture.markTarget);
    expect(harness.router.marks.single.$2, DocumentFixture.item);
  });

  testWidgets('отмечено — S9-submitted и тост с датой', (tester) async {
    harness.mocks.whenLoaded(rendered());
    harness.router.nextMark = SubmissionMarked(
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
    );
    await harness.pump(tester, target: DocumentFixture.markTarget);

    await tester.tap(find.text('Отметить'));
    await tester.pump();
    await tester.pump();

    expect(
      find.text('Подача отмечена. Ответ ждём до 28 октября'),
      findsOneWidget,
    );
    expect(find.text('ПОДАНО 06.10.2026'), findsOneWidget);
    expect(find.textContaining('После подачи отметьте'), findsNothing);
    await tester.pumpAndSettle(const Duration(seconds: 4));
  });

  testWidgets('S9-submitted: «Подано», «Ответ до» из трека, «Мои подачи»', (
    tester,
  ) async {
    harness.mocks.whenLoaded(
      rendered(
        submission: DocumentFixture.submission,
        dueAt: DocumentFixture.submissionDue,
      ),
    );
    await harness.pump(tester, target: DocumentFixture.markTarget);

    expect(find.text('ПОДАНО 06.10.2026'), findsOneWidget);
    expect(find.text('Подано'), findsOneWidget);
    expect(find.text('Лично, 06.10.2026'), findsOneWidget);
    expect(find.text('Ответ до'), findsOneWidget);
    expect(find.text('28 ОКТЯБРЯ'), findsOneWidget);
    expect(find.text('Срок ответа'), findsNothing);
    expect(find.text('Отметить'), findsNothing);
    expect(button(tester, 'Поделиться').variant, ButtonVariant.secondary);
    // Подан — главное действие выполнено: пара `secondary` (AG-0023 §7).
    expect(button(tester, 'Скачать .docx').variant, ButtonVariant.secondary);
    expect(
      find.text('Срок и ответ пристава отслеживаем в «Мои подачи».'),
      findsOneWidget,
    );

    await tester.ensureVisible(find.text('Отметить ещё раз'));
    await tester.tap(find.text('Отметить ещё раз'));
    await tester.pumpAndSettle();

    expect(harness.router.marks, hasLength(1));
  });

  testWidgets('плашка «Мои подачи» · «Открыть» — экран подач', (tester) async {
    harness.mocks.whenLoaded(
      rendered(
        submission: DocumentFixture.submission,
        dueAt: DocumentFixture.submissionDue,
      ),
    );
    await harness.pump(tester, target: DocumentFixture.markTarget);

    await tester.ensureVisible(find.text('Открыть'));
    await tester.tap(find.text('Открыть'));
    await tester.pumpAndSettle();

    expect(harness.router.submissions, [DocumentFixture.caseTitle]);
  });

  testWidgets('«из каталога» — шапка дела, без «Отметить»', (tester) async {
    harness.mocks.whenLoaded(rendered());
    await harness.pump(
      tester,
      target: DocumentTarget.fromCatalog(
        caseId: DocumentFixture.caseId,
        templateId: DocumentFixture.item.id,
      ),
    );

    expect(find.text(DocumentFixture.caseTitle), findsOneWidget);
    expect(find.text('Отметить'), findsNothing);
    expect(find.textContaining('После подачи отметьте'), findsNothing);
  });

  testWidgets('подан, срок не посчитан — «Срок ответа» как был', (
    tester,
  ) async {
    harness.mocks.whenLoaded(rendered(submission: DocumentFixture.submission));
    await harness.pump(tester);

    expect(find.text('Ответ до'), findsNothing);
    expect(find.text('Срок ответа'), findsOneWidget);
  });

  testWidgets('без срока шага — «сохраним подачу в «Мои подачи»»', (
    tester,
  ) async {
    harness.mocks.whenLoaded(rendered());
    await harness.pump(tester);

    expect(
      find.text('После подачи отметьте дату — сохраним подачу в «Мои подачи».'),
      findsOneWidget,
    );
  });

  testWidgets('срок шага в сутках — плашка с сутками', (tester) async {
    harness.mocks.whenLoaded(rendered());
    await harness.pump(
      tester,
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

    expect(
      find.text('После подачи отметьте дату — с неё пойдёт отсчёт 10 суток.'),
      findsOneWidget,
    );
  });

  testWidgets('дела нет при отметке — «Вернуться к плану»', (tester) async {
    harness.mocks.whenLoaded(rendered());
    harness.router.nextMark = const SubmissionMarkCaseGone();
    await harness.pump(tester, target: DocumentFixture.markTarget);

    await tester.tap(find.text('Отметить'));
    await tester.pumpAndSettle();

    expect(find.text('Документ больше недоступен'), findsOneWidget);
    expect(find.text('Вернуться к плану'), findsOneWidget);
  });

  testWidgets('360 × 640 — S9-submitted без переполнения', (tester) async {
    harness.mocks.whenLoaded(rendered(submission: DocumentFixture.submission));
    await harness.pump(
      tester,
      target: DocumentFixture.markTarget,
      surfaceSize: const Size(360, 640),
    );

    expect(tester.takeException(), isNull);
  });
}
