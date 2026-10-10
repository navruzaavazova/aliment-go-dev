import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui_kit/ui_kit.dart';

import '../../support/intake_harness.dart';
import '../../support/pump_intake.dart';

void main() {
  late IntakeHarness harness;

  setUp(() async => harness = await IntakeHarness.setUp());
  tearDown(() => harness.dispose());

  Finder search() => find.descendant(
    of: find.byType(SearchField),
    matching: find.byType(EditableText),
  );

  testWidgets('шапка, поиск и строки «название + код»', (tester) async {
    await harness.pumpRegionPicker(tester);

    expect(find.text('Регион'), findsOneWidget);
    expect(find.text('Производство'), findsOneWidget);
    expect(find.text('Название или код'), findsOneWidget);
    expect(find.text('Республика Адыгея'), findsOneWidget);
    expect(find.text('01'), findsOneWidget);
  });

  testWidgets('поиск «мос» → два совпадения, тап — код роутеру', (
    tester,
  ) async {
    await harness.pumpRegionPicker(tester);

    await tester.enterText(search(), 'мос');
    await tester.pump();

    expect(find.byType(SheetOptionRow), findsNWidgets(2));
    await tester.tap(find.text('Московская область'));

    expect(harness.regionRouter.picked, <String>['50']);
  });

  testWidgets('текущий регион отмечен и прокручен на экран', (tester) async {
    await harness.pumpRegionPicker(tester, currentCode: '89');
    await tester.pumpAndSettle();

    final row = find.ancestor(
      of: find.text('Ямало-Ненецкий автономный округ'),
      matching: find.byType(SheetOptionRow),
    );
    expect(tester.widget<SheetOptionRow>(row).selected, isTrue);
    expect(
      tester.getRect(row).bottom,
      lessThanOrEqualTo(intakeSurfaceSize.height),
    );
  });

  testWidgets('ничего не нашлось — «Сбросить поиск» возвращает список', (
    tester,
  ) async {
    await harness.pumpRegionPicker(tester);

    await tester.enterText(search(), 'мсква');
    await tester.pump();

    expect(find.text('Ничего не нашлось'), findsOneWidget);
    expect(
      find.text('Проверьте название или введите код региона, например 77.'),
      findsOneWidget,
    );

    await tester.tap(find.text('Сбросить поиск'));
    await tester.pump();

    expect(find.text('Ничего не нашлось'), findsNothing);
    expect(find.text('Республика Адыгея'), findsOneWidget);
    expect(tester.widget<EditableText>(search()).controller.text, isEmpty);
  });

  testWidgets('«назад» — роутеру, без выбора', (tester) async {
    await harness.pumpRegionPicker(tester);

    await tester.tap(find.byType(IconCircleButton));

    expect(harness.regionRouter.closeCalls, 1);
    expect(harness.regionRouter.picked, isEmpty);
  });
}
