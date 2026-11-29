import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui_kit/ui_kit.dart';

import '../support/pump_kit.dart';

/// Шит спецблоков AG-0051 (SPEC §3): строки, выбор, закрытие без выбора.
void main() {
  const sheet = BlockSheet<String>(
    title: 'Что ещё можно сделать',
    items: <BlockSheetItem<String>>[
      BlockSheetItem<String>(
        value: 'penalty',
        title: 'Неустойка',
        subtitle: 'Взыскать неустойку',
      ),
      BlockSheetItem<String>(value: 'land_plot', title: 'Земельный участок'),
      BlockSheetItem<String>(
        value: 'uk_157',
        title: '157 УК',
        subtitle: 'Нет оснований для привлечения.',
        isClosed: true,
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

  BlockRow row(WidgetTester tester, String title) =>
      tester.widget<BlockRow>(find.widgetWithText(BlockRow, title));

  testWidgets('заголовок и строки по порядку; у закрытого — «Пройти заново»', (
    tester,
  ) async {
    await pumpHost(tester);

    expect(find.text('Что ещё можно сделать'), findsOneWidget);
    expect(
      tester
          .widgetList<BlockRow>(find.byType(BlockRow))
          .map((row) => (row.title, row.subtitle, row.state)),
      <(String, String?, BlockRowState)>[
        ('Неустойка', 'Взыскать неустойку', BlockRowState.notStarted),
        ('Земельный участок', null, BlockRowState.notStarted),
        (
          '157 УК',
          'Нет оснований для привлечения.',
          BlockRowState.closed,
        ),
      ],
    );
    expect(find.text('Пройти заново'), findsOneWidget);
    // Без капса со счётчиком и без «Ещё N» — все строки сразу.
    expect(find.byType(SectionCaps), findsNothing);
    expect(find.textContaining('Ещё'), findsNothing);
  });

  testWidgets('строка закрывает лист со своим значением', (tester) async {
    final results = await pumpHost(tester);

    await tester.tap(find.text('Неустойка'));
    await tester.pumpAndSettle();

    expect(results, <String?>['penalty']);
    expect(find.text('Что ещё можно сделать'), findsNothing);
  });

  testWidgets('«Пройти заново» у закрытого — его значение', (tester) async {
    final results = await pumpHost(tester);

    await tester.tap(find.text('Пройти заново'));
    await tester.pumpAndSettle();

    expect(results, <String?>['uk_157']);
  });

  testWidgets('крестик и скрим — null', (tester) async {
    final results = await pumpHost(tester);

    await tester.tap(find.bySemanticsLabel('Закрыть'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Показать'));
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(20, 20));
    await tester.pumpAndSettle();

    expect(results, <String?>[null, null]);
  });

  testWidgets('без onSelected — строки не нажимаются', (tester) async {
    await pumpKit(tester, sheet, surfaceSize: const Size(390, 600));

    expect(row(tester, 'Неустойка').onTap, isNull);
    expect(row(tester, '157 УК').onTap, isNull);
  });

  testWidgets('строки — не ниже 60', (tester) async {
    await pumpHost(tester);

    expect(
      tester.getSize(find.widgetWithText(BlockRow, 'Земельный участок')).height,
      greaterThanOrEqualTo(BlockRow.minHeight),
    );
  });
}
