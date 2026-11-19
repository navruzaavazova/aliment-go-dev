import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui_kit/gallery/sections/cases_section.dart';
import 'package:ui_kit/ui_kit.dart';

import '../support/pump_kit.dart';

void main() {
  group('Дела S2 и S3 — снимки, светлая тема (D48)', () {
    testWidgets('все компоненты секции', (tester) async {
      await pumpKit(
        tester,
        const SingleChildScrollView(child: CasesSection(animate: false)),
        surfaceSize: const Size(390, 5300),
      );

      await expectLater(
        find.byType(CasesSection),
        matchesGoldenFile('goldens/cases.png'),
      );
    });

    testWidgets('360 и длинные тексты — без переполнения', (tester) async {
      const long =
          'Заявление о возбуждении уголовного дела по статье 157 УК РФ '
          'в отношении должника по алиментам';

      await pumpKit(
        tester,
        const Column(
          key: Key('narrow'),
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            NowCard(
              tone: NowCardTone.urgent,
              caseLabel: '$long · Константинопольский-Задунайский В. В.',
              title: long,
              text: long,
              action: AppButton(
                label: 'Открыть жалобу',
                onTap: _noop,
                size: ButtonSize.md50,
              ),
              moreLabel: 'Ещё 12 дел требуют действия',
              onMore: _noop,
            ),
            SizedBox(height: 10),
            CaseCard(
              eyebrow: 'Последнее изменённое',
              title: long,
              subtitle: long,
              counters: <String>['12 жалоб', '11 ждут данных'],
              status: StatusPill(
                label: 'Нужны данные',
                tone: AlgStatusTone.needsUser,
                size: StatusPillSize.s28,
              ),
              progress: 0.5,
              metaStart: 'шаг 5 из 10',
              metaEnd: '12 документов готовы',
            ),
            SizedBox(height: 10),
            CaseSummaryCard(
              title: long,
              status: WaitBadge(label: 'Ждём ответ'),
              metric: CaseSummaryValue(
                value: '12 320 000 ₽',
                caption: 'долг на 1 сентября',
              ),
              detail: CaseSummaryValue(value: 'ИП возбуждено', caption: long),
            ),
          ],
        ),
        surfaceSize: const Size(360, 1200),
        padding: const EdgeInsets.all(16),
      );

      expect(tester.takeException(), isNull);
      await expectLater(
        find.byKey(const Key('narrow')),
        matchesGoldenFile('goldens/cases_360.png'),
      );
    });
  });
}

void _noop() {}
