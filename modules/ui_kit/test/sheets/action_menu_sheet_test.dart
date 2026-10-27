import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui_kit/ui_kit.dart';

import '../support/pump_kit.dart';

void main() {
  const sheet = ActionMenuSheet<String>(
    title: 'Пристав бездействует',
    message: 'Иванов П. А.',
    items: <ActionMenuItem<String>>[
      ActionMenuItem<String>(
        value: 'rename',
        icon: AlgIcons.edit,
        label: 'Переименовать',
      ),
      ActionMenuItem<String>(
        value: 'archive',
        icon: AlgIcons.taskAlt,
        label: 'Завершить дело',
        isEnabled: false,
        hint: 'Дождитесь, пока соберём план',
      ),
      ActionMenuItem<String>(
        value: 'delete',
        icon: AlgIcons.delete,
        label: 'Удалить дело',
        isDestructive: true,
      ),
    ],
    closeSemanticsLabel: 'Закрыть',
  );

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

  testWidgets('заголовок, подпись, строки; у неактивной — подпись', (
    tester,
  ) async {
    await pumpHost(tester);

    expect(find.text('Пристав бездействует'), findsOneWidget);
    expect(find.text('Иванов П. А.'), findsOneWidget);
    expect(find.byType(SheetActionRow), findsNWidgets(3));
    expect(find.text('Дождитесь, пока соберём план'), findsOneWidget);
    expect(
      tester
          .widget<SheetActionRow>(
            find.widgetWithText(SheetActionRow, 'Завершить дело'),
          )
          .onTap,
      isNull,
    );
  });

  testWidgets('строка закрывает лист со своим значением', (tester) async {
    final results = await pumpHost(tester);

    await tester.tap(find.text('Удалить дело'));
    await tester.pumpAndSettle();

    expect(results, <String?>['delete']);
  });

  testWidgets('неактивная строка не закрывает лист', (tester) async {
    final results = await pumpHost(tester);

    await tester.tap(find.text('Завершить дело'));
    await tester.pumpAndSettle();

    expect(results, isEmpty);
    expect(find.text('Пристав бездействует'), findsOneWidget);
  });

  testWidgets('крестик — null', (tester) async {
    final results = await pumpHost(tester);

    await tester.tap(find.bySemanticsLabel('Закрыть'));
    await tester.pumpAndSettle();

    expect(results, <String?>[null]);
  });

  testWidgets('строки ≥ 52, деструктивная — тон error', (tester) async {
    await pumpHost(tester);

    expect(
      tester
          .getSize(find.widgetWithText(SheetActionRow, 'Удалить дело'))
          .height,
      greaterThanOrEqualTo(SheetActionRow.minHeight),
    );
    final label = tester.widget<Text>(find.text('Удалить дело'));
    final context = tester.element(find.text('Удалить дело'));
    expect(label.style?.color, context.alg.error);
  });
}
