import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui_kit/gallery/sections/block_sections_section.dart';

import '../support/pump_kit.dart';

void main() {
  group('Раздел блока AG-0044 — снимки, светлая тема (D48)', () {
    testWidgets(
      'раскрыт, свёрнут, срок прошёл, выполнены, длинное название, архив',
      (tester) async {
        await pumpKit(
          tester,
          const SingleChildScrollView(child: BlockSectionsSection()),
          surfaceSize: const Size(390, 2000),
        );

        await expectLater(
          find.byType(BlockSectionsSection),
          matchesGoldenFile('goldens/block_sections.png'),
        );
      },
    );
  });
}
