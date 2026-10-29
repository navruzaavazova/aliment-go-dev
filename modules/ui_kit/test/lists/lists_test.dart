import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui_kit/ui_kit.dart';

import '../support/pump_kit.dart';

void main() {
  group('ChecklistRow', () {
    testWidgets('пункт отмечается нажатием по всей строке', (tester) async {
      final changes = <bool>[];

      await pumpKit(
        tester,
        ChecklistRow(
          title: 'Корпус без трещин',
          checked: false,
          onChanged: changes.add,
        ),
      );
      await tester.tap(find.text('Корпус без трещин'));

      expect(changes, <bool>[true]);
    });

    testWidgets('ссылка в подписи открывает документ и не переключает', (
      tester,
    ) async {
      final changes = <bool>[];
      var linkTaps = 0;

      await pumpKit(
        tester,
        ChecklistRow(
          title: 'Согласен с политикой и обработкой данных',
          checked: false,
          onChanged: changes.add,
          link: 'политикой',
          onLinkTap: () => linkTaps++,
        ),
      );
      await tester.tapOnText(find.textRange.ofSubstring('политикой'));

      expect(linkTaps, 1);
      expect(changes, isEmpty);

      await tester.tap(find.byType(AppCheckbox));

      expect(changes, <bool>[true]);
    });

    testWidgets('отметка и подпись пункта — один узел семантики', (
      tester,
    ) async {
      await pumpKit(
        tester,
        ChecklistRow(
          title: 'Корпус без трещин',
          checked: true,
          onChanged: (_) {},
        ),
      );

      expect(
        tester.getSemantics(find.bySemanticsLabel('Корпус без трещин')),
        isSemantics(label: 'Корпус без трещин', isChecked: true),
      );
    });

    testWidgets('факт не переключается и не показывает чекбокс', (
      tester,
    ) async {
      await pumpKit(
        tester,
        const ChecklistRow(
          title: 'Паспорт',
          checked: true,
          variant: ChecklistVariant.fact,
        ),
      );

      expect(find.byType(AppCheckbox), findsNothing);
      expect(find.byIcon(AlgIcons.check), findsOneWidget);
    });

    testWidgets('отмеченный пункт уходит в зелёный тинт', (tester) async {
      await pumpKit(
        tester,
        ChecklistRow(
          title: 'Корпус без трещин',
          checked: true,
          onChanged: (_) {},
        ),
      );

      final decoration =
          tester
                  .widget<DecoratedBox>(
                    find
                        .descendant(
                          of: find.byType(ChecklistRow),
                          matching: find.byType(DecoratedBox),
                        )
                        .first,
                  )
                  .decoration
              as BoxDecoration;

      expect(decoration.color, AlgColors.light.tintOf(AlgColors.light.success));
    });
  });

  group('SheetOptionRow', () {
    testWidgets('выбор варианта и его название — один узел семантики', (
      tester,
    ) async {
      await pumpKit(
        tester,
        SheetOptionRow(
          label: 'Работает официально',
          selected: true,
          onTap: () {},
        ),
      );

      expect(
        tester.getSemantics(
          find.bySemanticsLabel(RegExp('Работает официально')),
        ),
        isSemantics(isChecked: true, isInMutuallyExclusiveGroup: true),
      );
    });

    testWidgets('нажатие по всей строке выбирает вариант', (tester) async {
      var taps = 0;

      await pumpKit(
        tester,
        SheetOptionRow(
          label: 'Не работает',
          selected: false,
          onTap: () => taps++,
        ),
      );
      await tester.tap(find.text('Не работает'));

      expect(taps, 1);
    });

    testWidgets('selected: тинт бренда вместо стекла', (tester) async {
      await pumpKit(
        tester,
        SheetOptionRow(label: 'Да', selected: true, onTap: () {}),
      );

      final decoration =
          tester
                  .widget<DecoratedBox>(
                    find
                        .descendant(
                          of: find.byType(SheetOptionRow),
                          matching: find.byType(DecoratedBox),
                        )
                        .first,
                  )
                  .decoration
              as BoxDecoration;

      expect(decoration.color, AlgColors.light.tintOf(AlgColors.light.primary));
    });

    testWidgets('строка выбора не ниже минимальной тач-зоны', (tester) async {
      await pumpKit(
        tester,
        SheetOptionRow(label: 'Нет', selected: false, onTap: () {}),
      );

      expect(
        tester.getSize(find.byType(SheetOptionRow)).height,
        greaterThanOrEqualTo(AlgShapes.minTouch),
      );
    });

    testWidgets('360 × 640, крупный шрифт и длинная подпись — без overflow', (
      tester,
    ) async {
      await pumpKit(
        tester,
        SheetOptionRow(
          label: 'Работает неофициально, доход подтвердить нечем ' * 2,
          selected: false,
          onTap: () {},
        ),
        surfaceSize: const Size(360, 640),
        textScale: 1.3,
      );

      expect(tester.takeException(), isNull);
    });
  });
}
