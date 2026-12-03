import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui_kit/gallery/sections/step_mark_section.dart';

import '../support/pump_kit.dart';

void main() {
  group('Шаг-отметка AG-0054 — снимки, светлая тема (D48)', () {
    testWidgets('StepMark в трёх видах, StepCard с mark, плашка not_before', (
      tester,
    ) async {
      await pumpKit(
        tester,
        const SingleChildScrollView(child: StepMarkSection()),
        surfaceSize: const Size(390, 1900),
      );

      await expectLater(
        find.byType(StepMarkSection),
        matchesGoldenFile('goldens/step_mark.png'),
      );
    });
  });
}
