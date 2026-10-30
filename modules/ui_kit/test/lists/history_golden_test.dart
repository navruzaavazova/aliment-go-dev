import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui_kit/gallery/sections/history_section.dart';

import '../support/pump_kit.dart';

void main() {
  group('История S10 — снимки, светлая тема (D48)', () {
    testWidgets('события по видам, раскрытый ход, длинные подписи', (
      tester,
    ) async {
      await pumpKit(
        tester,
        const HistorySection(),
        surfaceSize: const Size(390, 1240),
      );

      await expectLater(
        find.byType(HistorySection),
        matchesGoldenFile('goldens/history.png'),
      );
    });
  });
}
