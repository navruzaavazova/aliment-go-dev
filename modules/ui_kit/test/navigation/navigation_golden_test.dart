import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui_kit/gallery/sections/navigation_section.dart';

import '../support/pump_kit.dart';

void main() {
  group('Навигация', () {
    for (final (String name, Brightness brightness) in <(String, Brightness)>[
      ('light', Brightness.light),
      ('dark', Brightness.dark),
    ]) {
      testWidgets('все нарисованные состояния — $name', (tester) async {
        await pumpKit(
          tester,
          const NavigationSection(),
          brightness: brightness,
          surfaceSize: const Size(390, 500),
          settle: false,
        );

        await expectLater(
          find.byType(NavigationSection),
          matchesGoldenFile('goldens/navigation_$name.png'),
        );
      });
    }

    testWidgets('крупный шрифт системы не ломает шапку', (tester) async {
      await pumpKit(
        tester,
        const NavigationSection(),
        textScale: 1.3,
        surfaceSize: const Size(390, 600),
        settle: false,
      );

      await expectLater(
        find.byType(NavigationSection),
        matchesGoldenFile('goldens/navigation_text_scale.png'),
      );
    });
  });
}
