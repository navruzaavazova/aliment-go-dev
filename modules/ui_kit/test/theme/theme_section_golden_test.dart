import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui_kit/gallery/sections/theme_section.dart';

import '../support/pump_kit.dart';

void main() {
  group('Тема', () {
    for (final (String name, Brightness brightness) in <(String, Brightness)>[
      ('light', Brightness.light),
      ('dark', Brightness.dark),
    ]) {
      testWidgets('все токены — $name', (tester) async {
        await pumpKit(
          tester,
          const ThemeSection(),
          brightness: brightness,
          surfaceSize: const Size(390, 3000),
        );

        await expectLater(
          find.byType(ThemeSection),
          matchesGoldenFile('goldens/theme_$name.png'),
        );
      });
    }
  });
}
