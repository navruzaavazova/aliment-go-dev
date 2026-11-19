import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui_kit/ui_kit.dart';

import '../support/pump_kit.dart';

void main() {
  BlockSection section({
    bool isExpanded = true,
    BlockSectionTone tone = BlockSectionTone.normal,
    VoidCallback? onToggle,
  }) => BlockSection(
    icon: AlgIcons.personSearch,
    title: 'Розыск должника',
    caption: '2 шага · подать до 20 ноября',
    isExpanded: isExpanded,
    tone: tone,
    onToggle: onToggle ?? () {},
    children: const <Widget>[Text('Шаг раздела')],
  );

  group('BlockSection', () {
    testWidgets('раскрыт — шапка и содержимое, стрелка вверх', (tester) async {
      await pumpKit(tester, section());

      expect(find.text('Розыск должника'), findsOneWidget);
      expect(find.text('2 шага · подать до 20 ноября'), findsOneWidget);
      expect(find.text('Шаг раздела'), findsOneWidget);
      expect(find.byIcon(AlgIcons.expandLess), findsOneWidget);
      expect(find.byIcon(AlgIcons.personSearch), findsOneWidget);
    });

    testWidgets('свёрнут — только шапка, стрелка вниз', (tester) async {
      await pumpKit(tester, section(isExpanded: false));

      expect(find.text('Шаг раздела'), findsNothing);
      expect(find.byIcon(AlgIcons.expandMore), findsOneWidget);
    });

    testWidgets('тап по шапке — onToggle', (tester) async {
      var taps = 0;
      await pumpKit(tester, section(onToggle: () => taps++));

      await tester.tap(find.text('2 шага · подать до 20 ноября'));

      expect(taps, 1);
    });

    testWidgets('шапка не ниже 52', (tester) async {
      await pumpKit(tester, section(isExpanded: false));

      final header = find.ancestor(
        of: find.text('Розыск должника'),
        matching: find.byType(GestureDetector),
      );
      expect(
        tester.getSize(header.first).height,
        greaterThanOrEqualTo(BlockSection.headerMinHeight),
      );
    });

    testWidgets('срок прошёл — подпись в цвете ошибки', (tester) async {
      await pumpKit(tester, section(tone: BlockSectionTone.error));

      final caption = tester.widget<Text>(
        find.text('2 шага · подать до 20 ноября'),
      );
      final context = tester.element(find.byType(BlockSection));
      expect(caption.style?.color, context.alg.error);
    });

    testWidgets('все выполнены — check вместо иконки блока', (tester) async {
      await pumpKit(tester, section(tone: BlockSectionTone.success));

      expect(find.byIcon(AlgIcons.check), findsOneWidget);
      expect(find.byIcon(AlgIcons.personSearch), findsNothing);
    });

    testWidgets('скринридер — кнопка с состоянием и меткой', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpKit(tester, section(isExpanded: false));

      expect(
        tester.getSemantics(
          find.bySemanticsLabel(
            'Розыск должника, 2 шага · подать до 20 ноября',
          ),
        ),
        matchesSemantics(
          isButton: true,
          hasExpandedState: true,
          hasTapAction: true,
          label: 'Розыск должника, 2 шага · подать до 20 ноября',
        ),
      );
      handle.dispose();
    });
  });
}
