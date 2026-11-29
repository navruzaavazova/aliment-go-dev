import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui_kit/gallery/sections/special_blocks_section.dart';

import '../support/pump_kit.dart';

void main() {
  group('Спецблоки AG-0037 — снимки, светлая тема (D48)', () {
    testWidgets(
      'BlockRow × 2, BlockSheet × 2, переход в шаге, раскрытия × состояния',
      (tester) async {
        await pumpKit(
          tester,
          const SingleChildScrollView(child: SpecialBlocksSection()),
          surfaceSize: const Size(390, 5600),
        );

        await expectLater(
          find.byType(SpecialBlocksSection),
          matchesGoldenFile('goldens/special_blocks.png'),
        );
      },
    );
  });
}
