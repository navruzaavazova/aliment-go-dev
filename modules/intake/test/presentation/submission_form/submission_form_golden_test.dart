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
  testWidgets('почтой с идентификатором — ошибка «Нужно 14 цифр» (AG-0026)', (
    tester,
  ) async {
    await harness.pumpSubmissionForm(
      tester,
      edit(
        Submission(
          templateId: CatalogFixture.calc.id,
          submittedAt: DateTime(2024, 8, 14),
          deliveredAt: DateTime(2024, 8, 19),
          channel: SubmissionChannel.post,
          trackingNumber: '8008451234',
        ),
        CatalogFixture.calc,
      ),
    );

    await tester.tap(find.text('Сохранить подачу'));
    await tester.pumpAndSettle();

    await expectGolden('tracking_error');
  });

  testWidgets('отказ — вид, номер и суть из списка (AG-0026)', (tester) async {
    await harness.pumpSubmissionForm(
      tester,
      edit(
        Submission(
          templateId: CatalogFixture.calc.id,
          submittedAt: DateTime(2026, 9, 15),
          deliveredAt: DateTime(2026, 9, 15),
          channel: SubmissionChannel.inPerson,
          response: SubmissionResponse.refusal,
          responseAt: DateTime(2026, 10, 2),
          responseDocKind: ResponseDocKind.ruling,
          responseNumber: '77001/26/558812',
          responseEssence: ResponseEssence.refuseDebtCalc,
        ),
        CatalogFixture.calc,
      ),
    );

    await tester.drag(
      find.byType(SingleChildScrollView),
      const Offset(0, -700),
    );
    await tester.pumpAndSettle();

    await expectGolden('refusal_details');
  });

  testWidgets('отписка — иной ответ, суть «Иное» с текстом (AG-0026)', (
    tester,
  ) async {
    await harness.pumpSubmissionForm(
      tester,
      edit(
        Submission(
          templateId: CatalogFixture.complaint.id,
          submittedAt: DateTime(2026, 9, 15),
          deliveredAt: DateTime(2026, 9, 15),
          channel: SubmissionChannel.inPerson,
          response: SubmissionResponse.formalReply,
          responseAt: DateTime(2026, 10, 5),
          responseDocKind: ResponseDocKind.other,
          responseEssence: ResponseEssence.other,
          responseEssenceText: 'Выход по адресу запланирован',
        ),
        CatalogFixture.complaint,
      ),
    );

    await tester.drag(
      find.byType(SingleChildScrollView),
      const Offset(0, -900),
    );
    await tester.pumpAndSettle();

    await expectGolden('essence_other');
  });

  testWidgets('справка — дата и суть текстом, без номера и вида (D67)', (
    tester,
  ) async {
    await harness.pumpSubmissionForm(
      tester,
      edit(
        Submission(
          templateId: CatalogFixture.calc.id,
          submittedAt: DateTime(2026, 9, 15),
          deliveredAt: DateTime(2026, 9, 15),
          channel: SubmissionChannel.inPerson,
          response: SubmissionResponse.certificate,
          responseAt: DateTime(2026, 10, 5),
          responseEssenceText: 'Расчёт задолженности будет позже',
        ),
        CatalogFixture.calc,
      ),
    );

    await tester.drag(
      find.byType(SingleChildScrollView),
      const Offset(0, -700),
    );
    await tester.pumpAndSettle();

    await expectGolden('certificate');
  });

  testWidgets('уведомление — номер, дата и суть текстом (D67)', (tester) async {
    await harness.pumpSubmissionForm(
      tester,
      edit(
        Submission(
          templateId: CatalogFixture.calc.id,
          submittedAt: DateTime(2026, 9, 15),
          deliveredAt: DateTime(2026, 9, 15),
          channel: SubmissionChannel.inPerson,
          response: SubmissionResponse.notice,
          responseAt: DateTime(2026, 10, 5),
          responseNumber: '77001/26/558812',
          responseEssenceText: 'Исполнительные действия запланированы',
        ),
        CatalogFixture.calc,
      ),
    );

    await tester.drag(
      find.byType(SingleChildScrollView),
      const Offset(0, -700),
    );
    await tester.pumpAndSettle();

    await expectGolden('notice');
  });

  testWidgets('почтой без идентификатора — ошибка при сохранении (D67)', (
    tester,
  ) async {
    await harness.pumpSubmissionForm(
      tester,
      edit(
        Submission(
          templateId: CatalogFixture.calc.id,
          submittedAt: DateTime(2024, 8, 14),
          deliveredAt: DateTime(2024, 8, 19),
          channel: SubmissionChannel.post,
        ),
        CatalogFixture.calc,
      ),
    );

    await tester.tap(find.text('Сохранить подачу'));
    await tester.pumpAndSettle();

    await expectGolden('tracking_missing');
  });

  testWidgets('из плана — лично, сегодня, срок ответа (AG-0022)', (
    tester,
  ) async {
    await harness.pumpSubmissionForm(tester, PlanFormFixture.args());

    await expectGolden('from_plan');
  });
}
