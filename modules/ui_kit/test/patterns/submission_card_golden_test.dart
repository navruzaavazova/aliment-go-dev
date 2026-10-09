import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui_kit/gallery/sections/submission_cards_section.dart';
import 'package:ui_kit/ui_kit.dart';

import '../support/pump_kit.dart';

void main() {
  group('SubmissionCard — снимки, светлая тема (D48)', () {
    testWidgets('все состояния кадра #card и скелет', (tester) async {
      await pumpKit(
        tester,
        const SubmissionCardsSection(animate: false),
        surfaceSize: const Size(390, 2600),
      );

      await expectLater(
        find.byType(SubmissionCardsSection),
        matchesGoldenFile('goldens/submission_cards.png'),
      );
    });

    testWidgets('360 и удвоенное название — без переполнения', (tester) async {
      const title =
          'Заявление о возбуждении уголовного дела по статье 157 УК РФ '
          'Заявление о возбуждении уголовного дела по статье 157 УК РФ';

      await pumpKit(
        tester,
        const Column(
          key: Key('narrow'),
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            SubmissionCard(
              title: title,
              subtitle: 'Почтой 01.09.2026 · отказ 02.10.2026',
              status: StatusPill(
                label: 'Определение',
                tone: AlgStatusTone.deadEnd,
                size: StatusPillSize.s28,
              ),
              progress: 0.1,
              metaStart: '1 из 10 суток',
              metaEnd: 'жалобу в суд — до 16 октября',
              isMetaStartStrong: true,
              exit: SubmissionCardExit(
                text:
                    'Жалоба в районный суд. Срок в сутках, выходные считаются.',
                actionLabel: 'Открыть',
              ),
            ),
            SizedBox(height: 12),
            SubmissionCard(
              title: title,
              subtitle: 'Подано лично 18.09.2026',
              status: WaitBadge(label: 'Ждём'),
              progress: 0.94,
              metaStart: '15 из 16 рабочих дней',
              metaEnd: 'ответ до 12 октября',
            ),
          ],
        ),
        surfaceSize: const Size(360, 640),
        padding: const EdgeInsets.all(16),
      );

      expect(tester.takeException(), isNull);
      await expectLater(
        find.byKey(const Key('narrow')),
        matchesGoldenFile('goldens/submission_card_360.png'),
      );
    });
  });
}
