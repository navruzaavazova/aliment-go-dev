import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui_kit/gallery/sections/lists_section.dart';

import '../support/pump_kit.dart';

void main() {
  group('Списки', () {
    for (final (String name, Brightness brightness) in <(String, Brightness)>[
      ('light', Brightness.light),
      ('dark', Brightness.dark),
    ]) {
      testWidgets('все нарисованные состояния — $name', (tester) async {
        await pumpKit(
          tester,
          const ListsSection(),
          brightness: brightness,
          surfaceSize: const Size(390, 700),
        );

        await expectLater(
          find.byType(ListsSection),
          matchesGoldenFile('goldens/lists_$name.png'),
        );
      });
    }
  });
}
