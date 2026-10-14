import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui_kit/ui_kit.dart';

import '../support/pump_kit.dart';

void main() {
  const sheet = OptionSheet<String>(
    title: 'Суть ответа',
    options: <(String, String)>[
      ('calc', 'Отказ в расчёте задолженности'),
      ('arrest', 'Отказ в аресте счетов'),
      ('other', 'Иное'),
    ],
    selected: 'arrest',
    closeSemanticsLabel: 'Закрыть',
  );

  /// Экран с кнопкой, которая показывает лист; итоги копятся в списке.
  Future<List<String?>> pumpHost(WidgetTester tester) async {
    final results = <String?>[];

    await pumpKit(
      tester,
      Builder(
        builder: (context) => AppButton(
          label: 'Показать',
          onTap: () => unawaited(sheet.show(context).then(results.add)),
        ),
      ),
    );
    await tester.tap(find.text('Показать'));
    await tester.pumpAndSettle();

    return results;
  }

  testWidgets('заголовок и строки, выбранная отмечена', (tester) async {
    await pumpHost(tester);

    expect(find.text('Суть ответа'), findsOneWidget);
    expect(find.byType(SheetOptionRow), findsNWidgets(3));
    expect(
      tester
          .widget<SheetOptionRow>(
            find.widgetWithText(SheetOptionRow, 'Отказ в аресте счетов'),
          )
          .selected,
      isTrue,
    );
    expect(
      tester
          .widget<SheetOptionRow>(find.widgetWithText(SheetOptionRow, 'Иное'))
          .selected,
      isFalse,
    );
  });

  testWidgets('нажатие на строку закрывает лист с её значением', (
    tester,
  ) async {
    final results = await pumpHost(tester);

    await tester.tap(find.text('Иное'));
    await tester.pumpAndSettle();

    expect(results, <String?>['other']);
    expect(find.byType(OptionSheet<String>), findsNothing);
  });

  testWidgets('крестик закрывает с null', (tester) async {
    final results = await pumpHost(tester);

    await tester.tap(find.bySemanticsLabel('Закрыть'));
    await tester.pumpAndSettle();

    expect(results, <String?>[null]);
  });

  testWidgets('снимок листа', (tester) async {
    await pumpKit(tester, sheet, surfaceSize: const Size(390, 420));

    await expectLater(
      find.byType(OptionSheet<String>),
      matchesGoldenFile('goldens/option_sheet.png'),
    );
  });
}
