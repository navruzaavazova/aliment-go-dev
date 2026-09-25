import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui_kit/gallery/sections/patterns_section.dart';
import 'package:ui_kit/ui_kit.dart';

import '../support/pump_kit.dart';

void main() {
  group('Доменные паттерны', () {
    for (final (String name, Brightness brightness) in <(String, Brightness)>[
      ('light', Brightness.light),
      ('dark', Brightness.dark),
    ]) {
      testWidgets('все нарисованные состояния — $name', (tester) async {
        await pumpKit(
          tester,
          const PatternsSection(),
          brightness: brightness,
          surfaceSize: const Size(390, 2500),
          // В секции живёт шиммер PlanSkeleton — снимок после одного кадра.
          settle: false,
        );

        await expectLater(
          find.byType(PatternsSection),
          matchesGoldenFile('goldens/patterns_$name.png'),
        );
      });
    }

    testWidgets('крупный системный шрифт — textScale 1.3', (tester) async {
      await pumpKit(
        tester,
        const PatternsSection(),
        textScale: 1.3,
        surfaceSize: const Size(390, 3300),
        settle: false,
      );

      await expectLater(
        find.byType(PatternsSection),
        matchesGoldenFile('goldens/patterns_large_text.png'),
      );
    });
  });

  group('PlanSkeleton', () {
    testWidgets('скелет плана — светлая тема (D48)', (tester) async {
      await pumpKit(
        tester,
        const PlanSkeleton(animate: false),
        surfaceSize: const Size(390, 240),
      );

      await expectLater(
        find.byType(PlanSkeleton),
        matchesGoldenFile('goldens/plan_skeleton.png'),
      );
    });
  });
}
