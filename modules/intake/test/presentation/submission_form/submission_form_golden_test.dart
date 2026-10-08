import 'package:alimony_core/alimony_core.dart';
import 'package:common_base/localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intake/presentation/submission_form/submission_form_args.dart';
import 'package:reference/reference.dart';

import '../../support/catalog_fixture.dart';
import '../../support/intake_harness.dart';
import '../../support/plan_form_fixture.dart';

/// Снимки формы подачи S4.5b — только светлая тема, 402 × 874 (D48).
void main() {
  late IntakeHarness harness;

  setUpAll(AppDateFormat.ensureInitialized);
  setUp(() async => harness = await IntakeHarness.setUp());
  tearDown(() => harness.dispose());

  Future<void> expectGolden(String name) => expectLater(
    find.byType(MaterialApp),
    matchesGoldenFile('goldens/submission_form_$name.png'),
  );

  SubmissionFormArgs edit(Submission submission, CatalogItem item) =>
      SubmissionFormArgs.edit(submission: submission, item: item);

  testWidgets('лично, ответа нет — новая', (tester) async {
    await harness.pumpSubmissionForm(
      tester,
      SubmissionFormArgs.create(CatalogFixture.calc),
    );

    await expectGolden('in_person');
  });

  testWidgets('почтой, отписка — правка с «Удалить подачу»', (tester) async {
    await harness.pumpSubmissionForm(
      tester,
      edit(
        Submission(
          templateId: CatalogFixture.complaint.id,
          submittedAt: DateTime(2024, 8, 14),
          deliveredAt: DateTime(2024, 8, 19),
          channel: SubmissionChannel.post,
          response: SubmissionResponse.formalReply,
          responseAt: DateTime(2024, 9, 5),
        ),
        CatalogFixture.complaint,
      ),
    );

    await expectGolden('post_edit');
  });

  testWidgets('5.35.1 КоАП, мотивированное определение', (tester) async {
    await harness.pumpSubmissionForm(
      tester,
      edit(
        Submission(
          templateId: CatalogFixture.koap.id,
          submittedAt: DateTime(2024, 7, 3),
          deliveredAt: DateTime(2024, 7, 3),
          channel: SubmissionChannel.inPerson,
          response: SubmissionResponse.refusal,
          responseAt: DateTime(2024, 7, 17),
          refusalKind: RefusalKind.motivated,
        ),
        CatalogFixture.koap,
      ),
    );

    // Подпись про обжалование и «Дата ответа» — внизу формы.
    await tester.drag(
      find.byType(SingleChildScrollView),
      const Offset(0, -600),
    );
    await tester.pumpAndSettle();

    await expectGolden('koap');
  });

  testWidgets('ошибка — вручение раньше отправки', (tester) async {
    await harness.pumpSubmissionForm(
      tester,
      edit(
        Submission(
          templateId: CatalogFixture.complaint.id,
          submittedAt: DateTime(2024, 8, 14),
          deliveredAt: DateTime(2024, 8, 10),
          channel: SubmissionChannel.post,
        ),
        CatalogFixture.complaint,
      ),
    );

    await tester.tap(find.text('Сохранить подачу'));
    await tester.pumpAndSettle();

    await expectGolden('error');
  });

  testWidgets('подтверждение удаления', (tester) async {
    await harness.pumpSubmissionForm(
      tester,
      edit(
        Submission(
          templateId: CatalogFixture.calc.id,
          submittedAt: DateTime(2024, 6),
          deliveredAt: DateTime(2024, 6),
          channel: SubmissionChannel.inPerson,
          response: SubmissionResponse.formalReply,
          responseAt: DateTime(2024, 6, 20),
        ),
        CatalogFixture.calc,
      ),
    );

    await tester.tap(find.text('Удалить подачу'));
    await tester.pumpAndSettle();

    await expectGolden('delete_confirm');
  });
  testWidgets('из плана — лично, сегодня, срок ответа (AG-0022)', (
    tester,
  ) async {
    await harness.pumpSubmissionForm(tester, PlanFormFixture.args());

    await expectGolden('from_plan');
  });
}
