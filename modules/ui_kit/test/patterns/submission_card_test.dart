import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui_kit/ui_kit.dart';

import '../support/pump_kit.dart';

void main() {
  group('SubmissionCard', () {
    testWidgets('нажатие на карточку и на «Открыть» — разные действия', (
      tester,
    ) async {
      var cardTaps = 0;
      var exitTaps = 0;
      await pumpKit(
        tester,
        SubmissionCard(
          title: 'Расчёт задолженности',
          subtitle: 'Подано лично 01.06.2024',
          exit: SubmissionCardExit(
            text: 'Отписка — основание для жалобы начальнику ОСП.',
            actionLabel: 'Открыть',
            onAction: () => exitTaps++,
          ),
          onTap: () => cardTaps++,
        ),
      );

      await tester.tap(find.text('Открыть'));
      await tester.tap(find.text('Расчёт задолженности'));

      expect(exitTaps, 1);
      expect(cardTaps, 1);
    });

    testWidgets('тач-зона «Открыть» не меньше 48', (tester) async {
      await pumpKit(
        tester,
        SubmissionCard(
          title: 'Расчёт задолженности',
          subtitle: 'Подано лично 01.06.2024',
          exit: SubmissionCardExit(
            text: 'Отписка — основание для жалобы.',
            actionLabel: 'Открыть',
            onAction: () {},
          ),
        ),
      );

      final zone = tester.getSize(
        find
            .ancestor(
              of: find.text('Открыть'),
              matching: find.byType(GestureDetector),
            )
            .first,
      );
      expect(zone.height, greaterThanOrEqualTo(AlgShapes.minTouch));
      expect(zone.width, greaterThanOrEqualTo(AlgShapes.minTouch));
    });

    testWidgets('без статуса, прогресса и выхода — только шапка', (
      tester,
    ) async {
      await pumpKit(
        tester,
        const SubmissionCard(
          title: 'Документ',
          subtitle: 'Подано лично 05.09.2026',
        ),
      );

      expect(find.byType(StepProgress), findsNothing);
      expect(find.byIcon(AlgIcons.arrowForward), findsNothing);
      expect(find.bySemanticsLabel(RegExp('.')), findsWidgets);
    });
  });
}
