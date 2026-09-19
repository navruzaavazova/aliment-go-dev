import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui_kit/gallery/sections/buttons_section.dart';

import '../support/pump_kit.dart';

/// Эталон группы — её секция галереи: снимок проверяет ровно то, что
/// разработчик видит в галерее, и обе картинки не могут разойтись.
void main() {
  group('Кнопки', () {
    for (final (String name, Brightness brightness) in <(String, Brightness)>[
      ('light', Brightness.light),
      ('dark', Brightness.dark),
    ]) {
      testWidgets('все нарисованные состояния — $name', (tester) async {
        await pumpKit(
          tester,
          const ButtonsSection(),
          brightness: brightness,
          surfaceSize: const Size(390, 1100),
          settle: false,
        );

        await expectLater(
          find.byType(ButtonsSection),
          matchesGoldenFile('goldens/buttons_$name.png'),
        );
      });
    }
  });
}
