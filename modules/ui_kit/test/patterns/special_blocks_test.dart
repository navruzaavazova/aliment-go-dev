import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui_kit/ui_kit.dart';

import '../support/pump_kit.dart';

/// Спецблоки AG-0037 (D74): строки и список S8, метка и переход в шаге,
/// раскрытия S7 блока.
void main() {
  List<BlockRow> rows(int count, List<String> taps) => <BlockRow>[
    for (var index = 0; index < count; index++)
      BlockRow(
        title: 'Блок $index',
        subtitle: 'Пояснение $index',
        state: BlockRowState.notStarted,
        onTap: () => taps.add('$index'),
      ),
  ];

  group('BlockList', () {
    testWidgets('больше 4 строк — 4 видны, «Ещё N» раскрывает и сворачивает', (
      tester,
    ) async {
      await pumpKit(
        tester,
        SingleChildScrollView(
          child: BlockList(title: 'Что ещё можно сделать', rows: rows(6, [])),
        ),
        surfaceSize: const Size(390, 1200),
      );

      expect(find.text('ЧТО ЕЩЁ МОЖНО СДЕЛАТЬ · 6'), findsOneWidget);
      expect(find.text('Блок 3'), findsOneWidget);
      expect(find.text('Блок 4'), findsNothing);

      await tester.tap(find.text('Ещё 2'));
      await tester.pump();

      expect(find.text('Блок 5'), findsOneWidget);
      expect(find.text('Свернуть'), findsOneWidget);

      await tester.tap(find.text('Свернуть'));
      await tester.pump();

      expect(find.text('Блок 4'), findsNothing);
    });

    testWidgets('до 4 строк — без «Ещё»', (tester) async {
      await pumpKit(tester, BlockList(title: 'Блоки', rows: rows(4, [])));

      expect(find.text('Блок 3'), findsOneWidget);
      expect(find.textContaining('Ещё'), findsNothing);
      expect(find.text('Свернуть'), findsNothing);
    });

    testWidgets('тап по строке — её действие', (tester) async {
      final taps = <String>[];
      await pumpKit(tester, BlockList(title: 'Блоки', rows: rows(2, taps)));

      await tester.tap(find.text('Блок 1'));

      expect(taps, ['1']);
    });
  });

  group('BlockRow', () {
    testWidgets('в плане — пилюля «В плане»; закрыт — «Пройти заново»', (
      tester,
    ) async {
      final taps = <String>[];
      await pumpKit(
        tester,
        Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const BlockRow(
              title: 'Розыск',
              subtitle: 'Шаги 5–6 в плане',
              state: BlockRowState.inPlan,
              onTap: null,
            ),
            BlockRow(
              title: '5.35.1 КоАП',
              subtitle: 'Нет оснований',
              state: BlockRowState.closed,
              onTap: () => taps.add('restart'),
            ),
          ],
        ),
      );

      expect(find.text('В ПЛАНЕ'), findsOneWidget);
      await tester.tap(find.text('Пройти заново'));

      expect(taps, ['restart']);
    });
  });

  group('StepCard спецблока', () {
    testWidgets('метка капсом; переход — только с onGoTo', (tester) async {
      var taps = 0;
      await pumpKit(
        tester,
        Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            StepCard(
              number: 3,
              blockLabel: '5.35.1 КоАП',
              title: 'Шаг',
              goToLabel: 'Перейти к блоку «157 УК»',
              onGoTo: () => taps++,
            ),
            const StepCard(
              number: 4,
              title: 'Без перехода',
              goToLabel: 'Перейти к блоку «Розыск»',
            ),
          ],
        ),
      );

      expect(find.text('5.35.1 КОАП'), findsOneWidget);
      expect(find.text('Перейти к блоку «Розыск»'), findsNothing);
      await tester.tap(find.text('Перейти к блоку «157 УК»'));

      expect(taps, 1);
    });
  });

  group('Раскрытия S7 блока', () {
    testWidgets('дата — маска дд.мм.гггг', (tester) async {
      final values = <String>[];
      await pumpKit(
        tester,
        QuestionDateField(value: '', onChanged: values.add),
      );

      await tester.enterText(find.byType(TextField), '14032026');

      expect(values.last, '14.03.2026');
      expect(find.text('Дата'), findsWidgets);
    });

    testWidgets('месяц — маска мм.гггг; «По сегодня» выключает «По месяц»', (
      tester,
    ) async {
      final values = <String>[];
      final toToday = <bool>[];
      await pumpKit(
        tester,
        QuestionMonthPeriodField(
          from: '',
          to: '',
          onFromChanged: values.add,
          onToChanged: values.add,
          onToTodayChanged: toToday.add,
        ),
      );

      await tester.enterText(find.byType(TextField).first, '0320245');
      await tester.tap(find.text('По сегодня'));

      expect(values.last, '03.2024');
      expect(toToday, [true]);
    });

    testWidgets('текст — режется по maxLength, подсказка про имена', (
      tester,
    ) async {
      final values = <String>[];
      await pumpKit(
        tester,
        QuestionTextField(value: '', onChanged: values.add, maxLength: 5),
      );

      await tester.enterText(find.byType(TextField), 'Не учли платёж');

      expect(values.last, 'Не уч');
      expect(find.text('Без имён и адресов'), findsOneWidget);
    });
  });
}
