import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui_kit/gallery/sections/inputs_section.dart';

import '../support/pump_kit.dart';

void main() {
  group('Поля, чипы, контролы', () {
    // Только светлая тема (D48): тёмный снимок группы снят с приходом
    // новых образцов (AG-0011).
    testWidgets('все нарисованные состояния — light', (tester) async {
      await pumpKit(
        tester,
        const InputsSection(),
        // Высота — под содержимое секции с запасом: витрина растёт
        // с каждым новым образцом, а переполнение здесь не падает тестом,
        // а тихо уезжает в снимок полосатой лентой.
        surfaceSize: const Size(390, 2650),
      );

      await expectLater(
        find.byType(InputsSection),
        matchesGoldenFile('goldens/inputs_light.png'),
      );
    });
  });
}
