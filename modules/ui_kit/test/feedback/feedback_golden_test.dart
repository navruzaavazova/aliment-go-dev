import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui_kit/gallery/sections/feedback_section.dart';

import '../support/pump_kit.dart';

void main() {
  group('Обратная связь', () {
    // Только светлая тема (D48): тёмный снимок группы снят с приходом
    // новых образцов (AG-0011).
    testWidgets('все нарисованные состояния — light', (tester) async {
      await pumpKit(
        tester,
        const FeedbackSection(),
        surfaceSize: const Size(390, 3440),
        settle: false,
      );

      await expectLater(
        find.byType(FeedbackSection),
        matchesGoldenFile('goldens/feedback_light.png'),
      );
    });

    testWidgets('крупный системный шрифт — textScale 1.3', (tester) async {
      await pumpKit(
        tester,
        const FeedbackSection(),
        textScale: 1.3,
        surfaceSize: const Size(390, 4330),
        settle: false,
      );

      await expectLater(
        find.byType(FeedbackSection),
        matchesGoldenFile('goldens/feedback_large_text.png'),
      );
    });
  });
}
