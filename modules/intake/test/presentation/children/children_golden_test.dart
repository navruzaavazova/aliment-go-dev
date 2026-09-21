import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intake/domain/entities/child_draft.dart';
import 'package:intake/domain/entities/intake_draft.dart';
import 'package:ui_kit/ui_kit.dart';

import '../../support/intake_harness.dart';

/// Снимки S4.2 — только светлая тема, 402 × 874 (D48).
void main() {
  late IntakeHarness harness;

  setUp(() async => harness = await IntakeHarness.setUp());
  tearDown(() => harness.dispose());

  Future<void> expectGolden(String name) => expectLater(
    find.byType(MaterialApp),
    matchesGoldenFile('goldens/children_$name.png'),
  );

  testWidgets('один ребёнок с долей по закону', (tester) async {
    await harness.pumpChildren(
      tester,
      draft: IntakeDraft(
        children: <ChildDraft>[
          ChildDraft(
            fullName: 'Иванов Артём Павлович',
            birthDate: DateTime(2018, 3, 2),
          ),
        ],
      ),
    );

    await expectGolden('one');
  });

  testWidgets('двое, один совершеннолетний', (tester) async {
    await harness.pumpChildren(
      tester,
      draft: IntakeDraft(
        children: <ChildDraft>[
          ChildDraft(
            fullName: 'Иванов Артём Павлович',
            birthDate: DateTime(2018, 3, 2),
          ),
          ChildDraft(
            fullName: 'Иванова Ольга Павловна',
            birthDate: DateTime(2007, 6, 11),
          ),
        ],
      ),
    );
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -300));
    await tester.pumpAndSettle();

    await expectGolden('two');
  });

  testWidgets('ни одного ребёнка — ошибка под «Добавить ребёнка»', (
    tester,
  ) async {
    await harness.pumpChildren(tester);
    await tester.tap(find.byType(IconAction));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Дальше'));
    await tester.pumpAndSettle();

    await expectGolden('no_children');
  });
}
