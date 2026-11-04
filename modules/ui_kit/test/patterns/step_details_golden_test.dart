import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui_kit/gallery/sections/step_details_section.dart';

import '../support/pump_kit.dart';

void main() {
  group('Шаг спецблока AG-0038 — снимки, светлая тема (D48)', () {
    testWidgets(
      '«Подать до», юрист, госпошлина, чек-лист, сайты, «или», CalmState',
      (tester) async {
        await pumpKit(
          tester,
          const SingleChildScrollView(child: StepDetailsSection()),
          surfaceSize: const Size(390, 3000),
        );

        await expectLater(
          find.byType(StepDetailsSection),
          matchesGoldenFile('goldens/step_details.png'),
        );
      },
    );
  });
}
