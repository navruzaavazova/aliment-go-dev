import 'package:alimony_core/alimony_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intake/domain/entities/intake_draft.dart';

import '../../support/catalog_fixture.dart';
import '../../support/intake_harness.dart';

/// Снимки S4.5 · пусто и список со всеми видами ответа — только светлая
/// тема, 402 × 874 (D48).
void main() {
  late IntakeHarness harness;

  setUp(() async => harness = await IntakeHarness.setUp());
  tearDown(() => harness.dispose());

  testWidgets('пусто', (tester) async {
    await harness.pumpSubmissions(tester);

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/submissions_empty.png'),
    );
  });

  testWidgets('список — все виды ответа', (tester) async {
    Submission submission(
      String id,
      DateTime submittedAt, {
      SubmissionChannel channel = SubmissionChannel.inPerson,
      SubmissionResponse response = SubmissionResponse.none,
      DateTime? responseAt,
      RefusalKind? refusalKind,
    }) => Submission(
      templateId: id,
      submittedAt: submittedAt,
      deliveredAt: submittedAt,
      channel: channel,
      response: response,
      responseAt: responseAt,
      refusalKind: refusalKind,
    );

    await harness.pumpSubmissions(
      tester,
      draft: IntakeDraft(
        submissions: [
          submission(
            CatalogFixture.calc.id,
            DateTime(2024, 6),
            response: SubmissionResponse.formalReply,
            responseAt: DateTime(2024, 6, 20),
          ),
          submission(
            CatalogFixture.koap.id,
            DateTime(2024, 7, 3),
            response: SubmissionResponse.refusal,
            responseAt: DateTime(2024, 7, 17),
            refusalKind: RefusalKind.motivated,
          ),
          submission(
            CatalogFixture.complaint.id,
            DateTime(2024, 8, 19),
            channel: SubmissionChannel.post,
            response: SubmissionResponse.refusal,
            responseAt: DateTime(2024, 9, 2),
          ),
          submission(
            CatalogFixture.uk.id,
            DateTime(2024, 9, 5),
            response: SubmissionResponse.fulfilled,
            responseAt: DateTime(2024, 9, 19),
          ),
          submission(
            CatalogFixture.calc.id,
            DateTime(2024, 9, 10),
            channel: SubmissionChannel.post,
          ),
        ],
      ),
    );
    await tester.pump();

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/submissions_list.png'),
    );
  });
}
