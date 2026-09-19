import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui_kit/gallery/sections/inputs_section.dart';

import '../support/pump_kit.dart';

void main() {
  group('Поля, чипы, контролы', () {
    for (final (String name, Brightness brightness) in <(String, Brightness)>[
      ('light', Brightness.light),
      ('dark', Brightness.dark),
    ]) {
      testWidgets('все нарисованные состояния — $name', (tester) async {
        await pumpKit(
          tester,
          const InputsSection(),
          brightness: brightness,
          // Высота — под содержимое секции с запасом: витрина растёт
          // с каждым новым образцом, а переполнение здесь не падает тестом,
          // а тихо уезжает в снимок полосатой лентой.
          surfaceSize: const Size(390, 2000),
        );

        await expectLater(
          find.byType(InputsSection),
          matchesGoldenFile('goldens/inputs_$name.png'),
        );
      });
    }
  });
}
