import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui_kit/gallery/sections/badges_section.dart';

import '../support/pump_kit.dart';

void main() {
  group('Статусы', () {
    for (final (String name, Brightness brightness) in <(String, Brightness)>[
      ('light', Brightness.light),
      ('dark', Brightness.dark),
    ]) {
      testWidgets('все нарисованные состояния — $name', (tester) async {
        await pumpKit(
          tester,
          const BadgesSection(),
          brightness: brightness,
          surfaceSize: const Size(390, 700),
        );

        await expectLater(
          find.byType(BadgesSection),
          matchesGoldenFile('goldens/badges_$name.png'),
        );
      });
    }

    testWidgets('крупный системный шрифт — textScale 1.3', (tester) async {
      await pumpKit(
        tester,
        const BadgesSection(),
        textScale: 1.3,
        surfaceSize: const Size(390, 910),
      );

      await expectLater(
        find.byType(BadgesSection),
        matchesGoldenFile('goldens/badges_large_text.png'),
      );
    });
  });
}
