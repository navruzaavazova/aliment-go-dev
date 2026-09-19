import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui_kit/ui_kit.dart';

import '../support/pump_kit.dart';

void main() {
  group('RuleChips', () {
    const length = 'От 8 символов';
    const capital = 'Желательно — заглавная';

    AlgStatusTone toneOf(WidgetTester tester, String label) => tester
        .widget<StatusPill>(
          find.widgetWithText(StatusPill, label.toUpperCase()),
        )
        .tone;

    bool hasCheck(WidgetTester tester, String label) =>
        tester
            .widget<StatusPill>(
              find.widgetWithText(StatusPill, label.toUpperCase()),
            )
            .icon ==
        AlgIcons.check;

    testWidgets(
      'обязательное: нет — inProgress без галки, да — done с галкой',
      (tester) async {
        await pumpKit(
          tester,
          const RuleChips(
            rules: <RuleChipItem>[
              RuleChipItem(label: length, isMet: false),
              RuleChipItem(label: 'Есть цифра', isMet: true),
            ],
          ),
        );

        expect(toneOf(tester, length), AlgStatusTone.inProgress);
        expect(hasCheck(tester, length), isFalse);
        expect(toneOf(tester, 'Есть цифра'), AlgStatusTone.done);
        expect(hasCheck(tester, 'Есть цифра'), isTrue);
      },
    );

    testWidgets(
      'необязательное всегда нейтральное, выполнение — только галка',
      (tester) async {
        await pumpKit(
          tester,
          const RuleChips(
            rules: <RuleChipItem>[
              RuleChipItem(label: capital, isMet: true, isRequired: false),
            ],
          ),
        );

        expect(toneOf(tester, capital), AlgStatusTone.inProgress);
        expect(hasCheck(tester, capital), isTrue);
      },
    );

    testWidgets('красного нет ни в одном сочетании', (tester) async {
      await pumpKit(
        tester,
        const RuleChips(
          rules: <RuleChipItem>[
            RuleChipItem(label: length, isMet: false),
            RuleChipItem(label: 'Есть цифра', isMet: true),
            RuleChipItem(label: capital, isMet: false, isRequired: false),
          ],
        ),
      );

      final tones = tester
          .widgetList<StatusPill>(find.byType(StatusPill))
          .map((pill) => pill.tone);

      expect(tones, isNot(contains(AlgStatusTone.deadEnd)));
    });

    testWidgets('скринридер слышит состояние словами', (tester) async {
      final handle = tester.ensureSemantics();

      await pumpKit(
        tester,
        const RuleChips(
          rules: <RuleChipItem>[
            RuleChipItem(label: length, isMet: true),
            RuleChipItem(label: 'Есть цифра', isMet: false),
          ],
        ),
      );

      expect(find.bySemanticsLabel('От 8 символов, выполнено'), findsOneWidget);
      expect(find.bySemanticsLabel('Есть цифра, не выполнено'), findsOneWidget);
      handle.dispose();
    });

    testWidgets('узкий экран и крупный шрифт — переносятся, без overflow', (
      tester,
    ) async {
      await pumpKit(
        tester,
        const RuleChips(
          rules: <RuleChipItem>[
            RuleChipItem(label: length, isMet: true),
            RuleChipItem(label: 'Есть цифра', isMet: true),
            RuleChipItem(label: capital, isMet: false, isRequired: false),
          ],
        ),
        surfaceSize: const Size(360, 640),
        textScale: 1.3,
      );

      expect(tester.takeException(), isNull);
    });
  });

  group('DocRow', () {
    testWidgets('высота 40, иконка 18 accentText, название — row', (
      tester,
    ) async {
      await pumpKit(
        tester,
        const DocRow(icon: AlgIcons.gavel, title: 'Исполнительный лист'),
      );

      final icon = tester.widget<Icon>(find.byIcon(AlgIcons.gavel));

      expect(tester.getSize(find.byType(DocRow)).height, 40);
      expect(icon.size, AlgShapes.iconXs);
      expect(icon.color, AlgColors.light.accentText);
      expect(
        tester.widget<Text>(find.text('Исполнительный лист')).style?.fontSize,
        AlgTypography.row.fontSize,
      );
    });

    testWidgets('длинное название переносится, строка растёт', (tester) async {
      await pumpKit(
        tester,
        const DocRow(
          icon: AlgIcons.receipt,
          title:
              'Номер производства, если оно возбуждено, и дата постановления '
              'о возбуждении',
        ),
        surfaceSize: const Size(360, 640),
        textScale: 1.3,
      );

      expect(tester.takeException(), isNull);
      expect(tester.getSize(find.byType(DocRow)).height, greaterThan(40));
    });
  });

  group('RequirementsCard', () {
    testWidgets('капс-заголовок и строки на стекле', (tester) async {
      final handle = tester.ensureSemantics();

      await pumpKit(
        tester,
        const RequirementsCard(
          title: 'Понадобится под рукой',
          items: <RequirementItem>[
            RequirementItem(icon: AlgIcons.gavel, title: 'Исполнительный лист'),
            RequirementItem(icon: AlgIcons.person, title: 'ФИО должника'),
          ],
        ),
      );

      expect(find.text('ПОНАДОБИТСЯ ПОД РУКОЙ'), findsOneWidget);
      expect(find.byType(DocRow), findsNWidgets(2));
      expect(find.byType(GlassPanel), findsOneWidget);
      expect(
        tester.getSemantics(find.bySemanticsLabel('Понадобится под рукой')),
        isSemantics(label: 'Понадобится под рукой', isHeader: true),
      );
      handle.dispose();
    });
  });
}
