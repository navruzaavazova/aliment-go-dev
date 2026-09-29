import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui_kit/ui_kit.dart';

import '../support/pump_kit.dart';

void main() {
  const sheet = ActionSheet(
    title: 'Готово 2 из 3',
    message: '1 документ не войдёт в архив: для него не хватает данных.',
    primaryLabel: 'Скачать готовые',
    primaryIcon: AlgIcons.download,
    secondaryLabel: 'Дозаполнить',
    closeSemanticsLabel: 'Закрыть',
    child: Text('Арест счетов и имущества'),
  );

  /// Экран с кнопкой, которая показывает лист; итоги копятся в списке.
  Future<List<ActionSheetAction?>> pumpHost(WidgetTester tester) async {
    final results = <ActionSheetAction?>[];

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

  testWidgets('заголовок, пояснение, содержимое и две кнопки', (tester) async {
    await pumpHost(tester);

    expect(find.text('Готово 2 из 3'), findsOneWidget);
    expect(
      find.text('1 документ не войдёт в архив: для него не хватает данных.'),
      findsOneWidget,
    );
    expect(find.text('Арест счетов и имущества'), findsOneWidget);
    final primary = tester.widget<AppButton>(
      find.widgetWithText(AppButton, 'Скачать готовые'),
    );
    expect(primary.variant, ButtonVariant.primaryGlow);
    expect(primary.leading, AlgIcons.download);
    expect(
      tester
          .widget<AppButton>(find.widgetWithText(AppButton, 'Дозаполнить'))
          .variant,
      ButtonVariant.secondary,
    );
  });

  testWidgets('главная кнопка — primary, лист закрыт', (tester) async {
    final results = await pumpHost(tester);

    await tester.tap(find.text('Скачать готовые'));
    await tester.pumpAndSettle();

    expect(results, [ActionSheetAction.primary]);
    expect(find.byType(ActionSheet), findsNothing);
  });

  testWidgets('вторая кнопка — secondary', (tester) async {
    final results = await pumpHost(tester);

    await tester.tap(find.text('Дозаполнить'));
    await tester.pumpAndSettle();

    expect(results, [ActionSheetAction.secondary]);
  });

  testWidgets('крестик, скрим и «назад» — null', (tester) async {
    final results = await pumpHost(tester);

    await tester.tap(find.bySemanticsLabel('Закрыть'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Показать'));
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(20, 20));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Показать'));
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(results, [null, null, null]);
  });
}
