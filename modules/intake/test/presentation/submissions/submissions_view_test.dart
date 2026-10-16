import 'dart:async';

import 'package:alimony_core/alimony_core.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intake/domain/entities/intake_draft.dart';
import 'package:intake/domain/entities/intake_step.dart';
import 'package:intake/domain/entities/sync_outcome.dart';
import 'package:intake/domain/failures/intake_failure.dart';
import 'package:intake/presentation/submission_form/submission_form_args.dart';
import 'package:mocktail/mocktail.dart';
import 'package:reference/reference.dart';
import 'package:ui_kit/ui_kit.dart';

import '../../support/catalog_fixture.dart';
import '../../support/intake_harness.dart';

void main() {
  late IntakeHarness harness;

  setUp(() async => harness = await IntakeHarness.setUp());
  tearDown(() => harness.dispose());

  final june1 = DateTime(2024, 6);
  final calcId = CatalogFixture.calc.id;
  final calc = Submission(
    templateId: calcId,
    submittedAt: june1,
    deliveredAt: june1,
    channel: SubmissionChannel.inPerson,
  );

  final withSubmissions = IntakeDraft(
    submissions: [
      Submission(
        templateId: calcId,
        submittedAt: june1,
        deliveredAt: june1,
        channel: SubmissionChannel.inPerson,
        response: SubmissionResponse.formalReply,
        responseAt: DateTime(2024, 6, 20),
      ),
      Submission(
        templateId: CatalogFixture.complaint.id,
        submittedAt: DateTime(2024, 8, 14),
        deliveredAt: DateTime(2024, 8, 19),
        channel: SubmissionChannel.post,
      ),
    ],
  );

  testWidgets('пусто: шаг 6 из 6, прогресс 1, тексты макета', (tester) async {
    await harness.pumpSubmissions(tester);

    expect(find.text('Что уже подавалось'), findsOneWidget);
    expect(find.text('Анкета · шаг 6 из 6'), findsOneWidget);
    expect(tester.widget<StepProgress>(find.byType(StepProgress)).value, 1);
    expect(find.text('Ничего не подавали?'), findsOneWidget);
    expect(find.text('Добавить подачу'), findsOneWidget);
    expect(find.text('Ничего не подавали — к ситуации'), findsOneWidget);
  });

  testWidgets('«Добавить подачу» → итог формы → строка списка', (tester) async {
    harness.router.nextFormResult = SubmissionSaved(calc);
    await harness.pumpSubmissions(tester);

    await tester.tap(find.text('Добавить подачу'));
    await tester.pumpAndSettle();

    expect(harness.router.addCalls, 1);
    expect(find.text(CatalogFixture.calc.title), findsOneWidget);
    expect(find.text('Подано лично 01.06.2024'), findsOneWidget);
    expect(find.text('К описанию ситуации'), findsOneWidget);
    expect(harness.session.draft.submissions, [calc]);
  });

  testWidgets('«назад» из выбора документа — ничего не меняется', (
    tester,
  ) async {
    await harness.pumpSubmissions(tester);

    await tester.tap(find.text('Добавить подачу'));
    await tester.pumpAndSettle();

    expect(find.text('Ничего не подавали?'), findsOneWidget);
    verifyNever(() => harness.mocks.saveSubmissions(any()));
  });

  testWidgets('список: строки, пилюли, «Добавить подачу» под карточкой', (
    tester,
  ) async {
    await harness.pumpSubmissions(tester, draft: withSubmissions);
    await tester.pump();

    expect(find.textContaining('Что уже подавали приставу'), findsOneWidget);
    expect(find.text(CatalogFixture.calc.title), findsOneWidget);
    expect(find.text('Почтой 14.08.2024'), findsOneWidget);
    expect(find.text('ОТПИСКА · 20.06.2024'), findsOneWidget);
    expect(find.text('ОТВЕТА НЕТ'), findsOneWidget);
    expect(find.text('Добавить подачу'), findsOneWidget);
    expect(find.text('К описанию ситуации'), findsOneWidget);
  });

  testWidgets('справка и уведомление — свои пилюли с датой (D67)', (
    tester,
  ) async {
    await harness.pumpSubmissions(
      tester,
      draft: IntakeDraft(
        submissions: [
          Submission(
            templateId: calcId,
            submittedAt: june1,
            deliveredAt: june1,
            channel: SubmissionChannel.inPerson,
            response: SubmissionResponse.certificate,
            responseAt: DateTime(2024, 6, 20),
          ),
          Submission(
            templateId: CatalogFixture.complaint.id,
            submittedAt: june1,
            deliveredAt: june1,
            channel: SubmissionChannel.inPerson,
            response: SubmissionResponse.notice,
            responseAt: DateTime(2024, 6, 21),
          ),
        ],
      ),
    );
    await tester.pump();

    expect(find.text('СПРАВКА · 20.06.2024'), findsOneWidget);
    expect(find.text('УВЕДОМЛЕНИЕ · 21.06.2024'), findsOneWidget);
    for (final pill in tester.widgetList<StatusPill>(find.byType(StatusPill))) {
      expect(pill.tone, AlgStatusTone.deadEnd);
    }
  });

  testWidgets('строка → форма правки; удаление последней → «пусто»', (
    tester,
  ) async {
    harness.router.nextFormResult = const SubmissionDeleted();
    await harness.pumpSubmissions(
      tester,
      draft: IntakeDraft(submissions: [calc]),
    );
    await tester.pump();

    await tester.tap(find.text(CatalogFixture.calc.title));
    await tester.pumpAndSettle();

    expect(
      harness.router.editRequests.single,
      SubmissionFormArgs.edit(submission: calc, item: CatalogFixture.calc),
    );
    expect(find.text('Ничего не подавали?'), findsOneWidget);
  });

  testWidgets('документа нет в каталоге — строка с id и пометкой', (
    tester,
  ) async {
    await harness.pumpSubmissions(
      tester,
      draft: IntakeDraft(
        submissions: [
          Submission(
            templateId: 'req_removed',
            submittedAt: DateTime(2024, 6),
            channel: SubmissionChannel.inPerson,
          ),
        ],
      ),
    );
    await tester.pump();

    expect(find.text('req_removed — документа нет в каталоге'), findsOneWidget);
  });

  testWidgets('подачи не записались — тост, список прежний', (tester) async {
    when(() => harness.mocks.saveSubmissions(any())).thenAnswer(
      (_) async => const Result<AppFailure, void>.failure(
        IntakeDraftNotSavedFailure(cause: 'keychain'),
      ),
    );
    harness.router.nextFormResult = SubmissionSaved(calc);
    await harness.pumpSubmissions(tester);

    await tester.tap(find.text('Добавить подачу'));
    await tester.pumpAndSettle();

    expect(find.text('Ничего не подавали?'), findsOneWidget);
    expect(
      find.text('Не удалось сохранить черновик. Проверьте подключение'),
      findsOneWidget,
    );
  });

  testWidgets('липкая кнопка — сохранение и сразу ситуация (D51)', (
    tester,
  ) async {
    await harness.pumpSubmissions(tester);

    await tester.tap(find.text('Ничего не подавали — к ситуации'));
    await tester.pumpAndSettle();

    expect(harness.router.situationCalls, 1);
    expect(harness.stepOf(tester), IntakeStep.submissions);
  });

  testWidgets('отправка не ушла — всё равно к ситуации, без тоста', (
    tester,
  ) async {
    when(() => harness.mocks.syncDraft(any())).thenAnswer(
      (_) async =>
          const Result<AppFailure, SyncOutcome>.success(SyncDeferred()),
    );
    await harness.pumpSubmissions(tester);

    await tester.tap(find.text('Ничего не подавали — к ситуации'));
    await tester.pumpAndSettle();

    expect(harness.router.situationCalls, 1);
    expect(find.text('Нет сети. Проверьте подключение'), findsNothing);
  });

  testWidgets('Ревью, итерация 1: пока грузится каталог — спиннер, строк нет', (
    tester,
  ) async {
    final catalog = Completer<Result<AppFailure, Catalog>>();
    when(() => harness.mocks.loadCatalog(any()))
        .thenAnswer((_) => catalog.future);
    await harness.pumpSubmissions(tester, draft: withSubmissions);
    await tester.pump();

    expect(find.byType(Spinner), findsOneWidget);
    expect(find.textContaining('документа нет в каталоге'), findsNothing);

    catalog.complete(
      Result<AppFailure, Catalog>.success(CatalogFixture.catalog),
    );
    await tester.pumpAndSettle();

    expect(find.byType(Spinner), findsNothing);
    expect(find.text(CatalogFixture.calc.title), findsOneWidget);
  });
}
