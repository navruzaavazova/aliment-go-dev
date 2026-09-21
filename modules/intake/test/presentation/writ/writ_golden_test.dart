import 'package:alimony_core/alimony_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intake/domain/entities/intake_draft.dart';
import 'package:intake/domain/entities/writ_draft.dart';

import '../../support/intake_harness.dart';

/// Снимки S4.3 — только светлая тема, 402 × 874 (D48).
void main() {
  late IntakeHarness harness;

  setUp(() async => harness = await IntakeHarness.setUp());
  tearDown(() => harness.dispose());

  WritDraft writ({
    AlimonyKind? kind,
    String? share,
    int? fixedAmount,
    DateTime? fixedSince,
  }) => WritDraft(
    type: WritType.courtDecision,
    issuedBy: 'Тверской районный суд г. Москвы',
    issuedAt: DateTime(2024, 3, 12),
    number: 'ФС 034567891',
    alimonyKind: kind,
    share: share,
    fixedAmount: fixedAmount,
    fixedSince: fixedSince,
  );

  Future<void> expectGolden(String name) => expectLater(
    find.byType(MaterialApp),
    matchesGoldenFile('goldens/writ_$name.png'),
  );

  testWidgets('в долях, выбрана 1/4', (tester) async {
    await harness.pumpWrit(
      tester,
      draft: IntakeDraft(
        writ: writ(kind: AlimonyKind.share, share: '1/4'),
      ),
    );

    await expectGolden('share');
  });

  testWidgets('в твёрдой сумме', (tester) async {
    await harness.pumpWrit(
      tester,
      draft: IntakeDraft(
        writ: writ(
          kind: AlimonyKind.fixed,
          fixedAmount: 15000,
          fixedSince: DateTime(2024, 4, 2),
        ),
      ),
    );
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -300));
    await tester.pumpAndSettle();

    await expectGolden('fixed');
  });

  testWidgets('смешанно', (tester) async {
    await harness.pumpWrit(
      tester,
      draft: IntakeDraft(
        writ: writ(kind: AlimonyKind.mixed, share: '1/6', fixedAmount: 5000),
      ),
    );
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -300));
    await tester.pumpAndSettle();

    await expectGolden('mixed');
  });

  testWidgets('ошибки по «Дальше»', (tester) async {
    await harness.pumpWrit(tester);
    await tester.tap(find.text('Дальше'));
    await tester.pumpAndSettle();

    await expectGolden('errors');
  });
}
