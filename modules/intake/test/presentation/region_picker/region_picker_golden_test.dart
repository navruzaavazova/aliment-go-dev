import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui_kit/ui_kit.dart';

import '../../support/intake_harness.dart';

/// Снимки выбора региона — только светлая тема, 402 × 874 (D48).
void main() {
  late IntakeHarness harness;

  setUp(() async => harness = await IntakeHarness.setUp());
  tearDown(() => harness.dispose());

  Future<void> expectGolden(String name) => expectLater(
    find.byType(MaterialApp),
    matchesGoldenFile('goldens/region_picker_$name.png'),
  );

  Future<void> searchFor(WidgetTester tester, String query) async {
    await tester.enterText(
      find.descendant(
        of: find.byType(SearchField),
        matching: find.byType(EditableText),
      ),
      query,
    );
    await tester.pump();
  }

  testWidgets('список без запроса', (tester) async {
    await harness.pumpRegionPicker(tester);

    await expectGolden('list');
  });

  testWidgets('поиск «мос», Москва отмечена', (tester) async {
    await harness.pumpRegionPicker(tester, currentCode: '77');
    await searchFor(tester, 'мос');

    await expectGolden('search');
  });

  testWidgets('ничего не нашлось', (tester) async {
    await harness.pumpRegionPicker(tester);
    await searchFor(tester, 'мсква');

    await expectGolden('empty');
  });
}
