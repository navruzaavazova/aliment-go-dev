import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui_kit/gallery/sections/question_cards_section.dart';

import '../support/pump_kit.dart';

void main() {
  group('QuestionCard AG-0027 — снимки, светлая тема (D48)', () {
    testWidgets('три вида × пусто, заполнено, «не знаю», ошибка', (
      tester,
    ) async {
      await pumpKit(
        tester,
        const QuestionCardsSection(),
        surfaceSize: const Size(390, 7000),
      );

      await expectLater(
        find.byType(QuestionCardsSection),
        matchesGoldenFile('goldens/question_cards.png'),
      );
    });
  });
}
