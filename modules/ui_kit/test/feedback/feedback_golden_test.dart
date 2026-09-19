import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui_kit/gallery/sections/feedback_section.dart';

import '../support/pump_kit.dart';

void main() {
  group('Обратная связь', () {
    for (final (String name, Brightness brightness) in <(String, Brightness)>[
      ('light', Brightness.light),
      ('dark', Brightness.dark),
    ]) {
      testWidgets('все нарисованные состояния — $name', (tester) async {
        await pumpKit(
          tester,
          const FeedbackSection(),
          brightness: brightness,
          surfaceSize: const Size(390, 2250),
          settle: false,
        );

        await expectLater(
          find.byType(FeedbackSection),
          matchesGoldenFile('goldens/feedback_$name.png'),
        );
      });
    }

    testWidgets('крупный системный шрифт — textScale 1.3', (tester) async {
      await pumpKit(
        tester,
        const FeedbackSection(),
        textScale: 1.3,
        surfaceSize: const Size(390, 2750),
        settle: false,
      );

      await expectLater(
        find.byType(FeedbackSection),
        matchesGoldenFile('goldens/feedback_large_text.png'),
      );
    });
  });
}
