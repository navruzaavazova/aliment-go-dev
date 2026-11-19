import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui_kit/gallery/sections/step_help_section.dart';

import '../support/pump_kit.dart';

void main() {
  group('Справка в шаге AG-0047 — снимки, светлая тема (D48)', () {
    testWidgets('инструкция, HowToRow, CopyQuote, HowToSheet, юрист, SiteRow, '
        'AlertCard neutral, порядок слотов', (tester) async {
      await pumpKit(
        tester,
        const SingleChildScrollView(child: StepHelpSection()),
        surfaceSize: const Size(390, 4200),
      );

      await expectLater(
        find.byType(StepHelpSection),
        matchesGoldenFile('goldens/step_help.png'),
      );
    });
  });
}
