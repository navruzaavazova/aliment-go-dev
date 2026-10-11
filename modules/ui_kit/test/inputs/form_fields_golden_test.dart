import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui_kit/gallery/sections/form_fields_section.dart';

import '../support/pump_kit.dart';

void main() {
  // Только светлая тема (D48): тёмные снимки новых компонентов не заводим.
  group('Поля анкеты', () {
    testWidgets('все нарисованные состояния — light', (tester) async {
      await pumpKit(
        tester,
        const FormFieldsSection(),
        // Высота — под содержимое секции с запасом, как у соседних витрин.
        surfaceSize: const Size(390, 1800),
      );

      await expectLater(
        find.byType(FormFieldsSection),
        matchesGoldenFile('goldens/form_fields_light.png'),
      );
    });
  });
}
