import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui_kit/gallery/sections/blocks_section.dart';

import '../support/pump_kit.dart';

void main() {
  group('Блоки каркаса', () {
    for (final (String name, Brightness brightness) in <(String, Brightness)>[
      ('light', Brightness.light),
      ('dark', Brightness.dark),
    ]) {
      testWidgets('все нарисованные состояния — $name', (tester) async {
        await pumpKit(
          tester,
          const BlocksSection(),
          brightness: brightness,
          surfaceSize: const Size(390, 1500),
        );

        await expectLater(
          find.byType(BlocksSection),
          matchesGoldenFile('goldens/blocks_$name.png'),
        );
      });
    }

    testWidgets('крупный системный шрифт — textScale 1.3', (tester) async {
      await pumpKit(
        tester,
        const BlocksSection(),
        textScale: 1.3,
        surfaceSize: const Size(390, 1950),
      );

      await expectLater(
        find.byType(BlocksSection),
        matchesGoldenFile('goldens/blocks_large_text.png'),
      );
    });
  });
}
