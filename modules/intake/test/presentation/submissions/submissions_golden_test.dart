import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/intake_harness.dart';

/// Снимок S4.5 · пусто — только светлая тема, 402 × 874 (D48).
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
}
