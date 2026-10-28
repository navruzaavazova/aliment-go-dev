import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui_kit/gallery/sections/profile_section.dart';

import '../support/pump_kit.dart';

/// Снимок компонентов профиля AG-0032 отдельно от снимков секций галереи:
/// те плывут от рендеринга и не перегенерируются в задачах фич.
void main() {
  testWidgets('секция «Профиль» — light', (tester) async {
    await pumpKit(
      tester,
      const SingleChildScrollView(child: ProfileSection()),
      surfaceSize: const Size(390, 1400),
      settle: false,
    );

    await expectLater(
      find.byType(SingleChildScrollView).first,
      matchesGoldenFile('goldens/ag0032_light.png'),
    );
  });
}
