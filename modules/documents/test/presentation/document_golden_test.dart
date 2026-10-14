import 'package:documents/domain/entities/document_outcome.dart';
import 'package:documents/domain/entities/document_passport.dart';
import 'package:documents/presentation/document_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui_kit/ui_kit.dart';

import '../support/document_fixture.dart';
import '../support/document_harness.dart';

/// Снимки S9 — только светлая тема (D48), корпус макета 402 × 874.
/// Тексты паспорта и полей — заглушки по кадрам макета, не тексты клиента:
/// принимать тексты по этим снимкам нельзя.
void main() {
  late DocumentHarness harness;

  setUp(() async => harness = await DocumentHarness.setUp());

  Future<void> expectGolden(String name) => expectLater(
    find.byType(DocumentScreen),
    matchesGoldenFile('goldens/document_$name.png'),
  );

  testWidgets('S9-missing — обязательное и условный абзац', (tester) async {
    harness.mocks.whenLoaded(
      const DocumentNeedsFields(
        DocumentFixture.passport,
        fields: DocumentFixture.arrestFields,
        item: DocumentFixture.item,
        caseTitle: DocumentFixture.caseTitle,
      ),
    );
    await harness.pump(tester);

    await expectGolden('missing');
  });

  testWidgets('S9-pii — реквизиты взыскателя', (tester) async {
    harness.mocks.whenLoaded(
      const DocumentNeedsFields(
        DocumentPassport(
          title: 'Заявление о возбуждении исполнительного производства',
          addressee: DocumentAddressee(ospName: 'Тверской ОСП'),
          howToSubmit: 'Лично под штамп или почтой с описью',
          responseTerm: '3 рабочих дня',
        ),
        fields: DocumentFixture.piiFields,
        item: DocumentFixture.item,
        caseTitle: DocumentFixture.caseTitle,
      ),
    );
    await harness.pump(
      tester,
      target: DocumentFixture.piiTarget,
      surfaceSize: const Size(402, 1100),
    );

    await expectGolden('pii');
  });

  testWidgets('S9-missing — жалоба 2-го уровня: плашка ГУФССП (AG-0026)', (
    tester,
  ) async {
    harness.mocks.whenLoaded(
      DocumentNeedsFields(
        DocumentFixture.complaintPassport,
        fields: DocumentFixture.complaintFields,
        item: DocumentFixture.item,
        caseTitle: DocumentFixture.caseTitle,
        regionSite: DocumentFixture.regionSite,
      ),
    );
    await harness.pump(
      tester,
      target: DocumentFixture.complaintTarget,
      surfaceSize: const Size(402, 1300),
    );

    await expectGolden('complaint_ufssp');
  });

  testWidgets('S9-filled — новые обстоятельства заполнены (AG-0026)', (
    tester,
  ) async {
    harness.mocks.whenLoaded(
      const DocumentNeedsFields(
        DocumentFixture.complaintPassport,
        fields: [DocumentFixture.newCircumstances, DocumentFixture.newProperty],
        item: DocumentFixture.item,
        caseTitle: DocumentFixture.caseTitle,
      ),
    );
    await harness.pump(
      tester,
      target: DocumentFixture.complaintTarget,
      surfaceSize: const Size(402, 1000),
    );
    await tester.enterText(
      find.byType(AppTextArea).first,
      'С марта 2026 работает водителем такси, получает наличными',
    );
    await tester.pumpAndSettle();

    await expectGolden('complaint_circumstances');
  });

  testWidgets('S9-ready', (tester) async {
    harness.mocks.whenLoaded(
      DocumentRendered(
        DocumentFixture.passport,
        file: DocumentFixture.file,
        item: DocumentFixture.item,
        caseTitle: DocumentFixture.caseTitle,
      ),
    );
    await harness.pump(tester);

    await expectGolden('ready');
  });

  testWidgets('S9-wait', (tester) async {
    harness.mocks.whenLoaded(
      const DocumentWaiting(
        DocumentFixture.waitPassport,
        item: DocumentFixture.item,
        caseTitle: DocumentFixture.caseTitle,
      ),
    );
    await harness.pump(tester);

    await expectGolden('wait');
  });

  testWidgets('360 × 640, удвоенные строки — переносы, а не обрезка', (
    tester,
  ) async {
    String twice(String text) => '$text $text';
    const passport = DocumentFixture.passport;
    final doubled = DocumentPassport(
      title: twice(passport.title),
      purpose: twice(passport.purpose ?? ''),
      addressee: passport.addressee,
      howToSubmit: twice(passport.howToSubmit ?? ''),
      responseTerm: passport.responseTerm,
    );
    harness.mocks.whenLoaded(
      DocumentNeedsFields(
        doubled,
        fields: DocumentFixture.arrestFields,
        item: DocumentFixture.item,
        caseTitle: DocumentFixture.caseTitle,
      ),
    );
    await harness.pump(tester, surfaceSize: const Size(360, 640));

    expect(tester.takeException(), isNull);
    expect(find.byType(StickyActionBar), findsOneWidget);
    await expectGolden('narrow_doubled');
  });
  testWidgets('S9-ready — плашка «Отметить» с числом дней (AG-0022)', (
    tester,
  ) async {
    harness.mocks.whenLoaded(
      DocumentRendered(
        DocumentFixture.passport,
        item: DocumentFixture.item,
        caseTitle: DocumentFixture.caseTitle,
        file: DocumentFixture.file,
      ),
    );
    await harness.pump(tester, target: DocumentFixture.markTarget);

    await expectGolden('ready_mark');
  });

  testWidgets('S9-submitted — подача отмечена (AG-0022, AG-0023)', (
    tester,
  ) async {
    harness.mocks.whenLoaded(
      DocumentRendered(
        DocumentFixture.passport,
        item: DocumentFixture.item,
        caseTitle: DocumentFixture.caseTitle,
        file: DocumentFixture.file,
        submission: DocumentFixture.submission,
        track: DocumentFixture.track(
          DocumentFixture.submission.id,
          dueAt: DocumentFixture.submissionDue,
        ),
      ),
    );
    await harness.pump(tester, target: DocumentFixture.markTarget);

    await expectGolden('submitted');
  });
}
