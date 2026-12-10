import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui_kit/ui_kit.dart';

import '../support/pump_kit.dart';

/// Справка в шаге AG-0047: кнопка-инструкция, шит, цитата, юрист, ссылки
/// с условием, `AlertCard` neutral и порядок слотов `StepCard` (SPEC §1).
void main() {
  group('HowToRow', () {
    testWidgets('подпись и нажатие', (tester) async {
      var taps = 0;
      await pumpKit(
        tester,
        HowToRow(label: 'Как подать обращение', onTap: () => taps++),
      );

      await tester.tap(find.text('Как подать обращение'));

      expect(taps, 1);
      expect(
        tester.getSize(find.byType(HowToRow)).height,
        greaterThanOrEqualTo(AlgShapes.minTouch),
      );
    });

    testWidgets('длинная подпись переносится, без многоточия', (tester) async {
      await pumpKit(
        tester,
        SizedBox(
          width: 220,
          child: HowToRow(
            label: 'Как подать обращение в ТУ Росимущества вашего региона',
            onTap: () {},
          ),
        ),
      );

      final text = tester.widget<Text>(
        find.text('Как подать обращение в ТУ Росимущества вашего региона'),
      );
      expect(text.overflow, isNot(TextOverflow.ellipsis));
      expect(text.maxLines, isNull);
      expect(tester.takeException(), isNull);
    });
  });

  group('CopyQuote', () {
    testWidgets('«Скопировать» → «Скопировано» на 2 секунды, колбэк один раз', (
      tester,
    ) async {
      var copies = 0;
      await pumpKit(
        tester,
        CopyQuote(
          text: '«Прошу сообщить»',
          copyLabel: 'Скопировать',
          copiedLabel: 'Скопировано',
          onCopy: () => copies++,
        ),
      );

      await tester.tap(find.text('Скопировать'));
      await tester.pump();

      expect(copies, 1);
      expect(find.text('Скопировано'), findsOneWidget);
      expect(find.byIcon(AlgIcons.check), findsOneWidget);

      await tester.pump(const Duration(milliseconds: 1900));
      expect(find.text('Скопировано'), findsOneWidget);

      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('Скопировать'), findsOneWidget);
      expect(find.byIcon(AlgIcons.contentCopy), findsOneWidget);
    });

    testWidgets('повторное нажатие продлевает «Скопировано»', (tester) async {
      await pumpKit(
        tester,
        CopyQuote(
          text: 'Текст',
          copyLabel: 'Скопировать',
          copiedLabel: 'Скопировано',
          onCopy: () {},
        ),
      );

      await tester.tap(find.text('Скопировать'));
      await tester.pump(const Duration(milliseconds: 1500));
      await tester.tap(find.text('Скопировано'));
      await tester.pump(const Duration(milliseconds: 1500));

      expect(find.text('Скопировано'), findsOneWidget);

      await tester.pump(const Duration(seconds: 1));
      expect(find.text('Скопировать'), findsOneWidget);
    });
  });

  group('HowToSheet', () {
    testWidgets('шаги с номерами, цитата, совет и кнопка сайта', (
      tester,
    ) async {
      var opened = 0;
      await pumpKit(
        tester,
        SingleChildScrollView(
          child: HowToSheet(
            steps: const <HowToSheetStep>[
              HowToSheetStep(text: 'Откройте сайт.'),
              HowToSheetStep(text: 'Вставьте текст:', quote: Text('Цитата')),
            ],
            note: 'Ответ — на почту',
            actionLabel: 'Открыть сайт',
            onAction: () => opened++,
          ),
        ),
      );

      expect(find.text('1'), findsOneWidget);
      expect(find.text('2'), findsOneWidget);
      // Диктор читает шаг с номером: круг скрыт, номер — в подписи.
      expect(find.bySemanticsLabel('1. Откройте сайт.'), findsOneWidget);
      expect(find.bySemanticsLabel('2. Вставьте текст:'), findsOneWidget);
      expect(find.text('Цитата'), findsOneWidget);
      expect(find.text('Ответ — на почту'), findsOneWidget);
      expect(find.byIcon(AlgIcons.mail), findsOneWidget);

      await tester.tap(find.text('Открыть сайт'));

      expect(opened, 1);
    });

    testWidgets('show: шапка, крестик закрывает, сайт лист не закрывает', (
      tester,
    ) async {
      var opened = 0;
      await pumpKit(
        tester,
        Builder(
          builder: (context) => AppButton(
            label: 'Открыть',
            onTap: () =>
                HowToSheet(
                  steps: const <HowToSheetStep>[HowToSheetStep(text: 'Шаг')],
                  actionLabel: 'Открыть сайт',
                  onAction: () => opened++,
                ).show(
                  context,
                  title: 'Как подать обращение',
                  subtitle: 'В ТУ вашего региона',
                  closeSemanticsLabel: 'Закрыть',
                ),
          ),
        ),
      );

      await tester.tap(find.text('Открыть'));
      await tester.pumpAndSettle();

      expect(find.text('Как подать обращение'), findsOneWidget);
      expect(find.text('В ТУ вашего региона'), findsOneWidget);

      await tester.tap(find.text('Открыть сайт'));
      await tester.pumpAndSettle();

      expect(opened, 1);
      expect(find.text('Как подать обращение'), findsOneWidget);

      await tester.tap(find.bySemanticsLabel('Закрыть'));
      await tester.pumpAndSettle();

      expect(find.text('Как подать обращение'), findsNothing);
    });
  });

  group('LawyerButton и SiteRow', () {
    testWidgets('LawyerButton: подпись, нажатие, высота ≥ 48', (tester) async {
      var taps = 0;
      await pumpKit(
        tester,
        LawyerButton(label: 'Обратиться к юристу', onTap: () => taps++),
      );

      await tester.tap(find.text('Обратиться к юристу'));

      expect(taps, 1);
      expect(
        tester.getSize(find.byType(LawyerButton)).height,
        greaterThanOrEqualTo(AlgShapes.minTouch),
      );
    });

    testWidgets('SiteRow: название, условие второй строкой, высота ≥ 56', (
      tester,
    ) async {
      var taps = 0;
      await pumpKit(
        tester,
        SiteRow(
          icon: AlgIcons.calculate,
          title: 'Калькулятор индексации',
          condition: 'если алименты в ТДС',
          onTap: () => taps++,
        ),
      );

      final title = tester.getRect(find.text('Калькулятор индексации'));
      final condition = tester.getRect(find.text('если алименты в ТДС'));
      await tester.tap(find.byType(SiteRow));

      expect(taps, 1);
      expect(condition.top, greaterThan(title.bottom - 1));
      expect(
        tester.getSize(find.byType(SiteRow)).height,
        greaterThanOrEqualTo(56),
      );
      expect(
        find.bySemanticsLabel('Калькулятор индексации, если алименты в ТДС'),
        findsOneWidget,
      );
    });
  });

  group('AlertCard tone neutral', () {
    testWidgets('одна кнопка работает', (tester) async {
      var taps = 0;
      await pumpKit(
        tester,
        AlertCard(
          icon: AlgIcons.warning,
          tone: AlertTone.neutral,
          title: 'Досудебный этап не пройден',
          text: 'Суд может вернуть иск.',
          primaryLabel: 'Сначала подать жалобы',
          onPrimary: () => taps++,
        ),
      );

      await tester.tap(find.text('Сначала подать жалобы'));

      expect(taps, 1);
    });

    testWidgets('без кнопки — только текст', (tester) async {
      await pumpKit(
        tester,
        const AlertCard(
          icon: AlgIcons.warning,
          tone: AlertTone.neutral,
          title: 'Досудебный этап не пройден',
          text: 'Суд может вернуть иск.',
        ),
      );

      expect(find.byType(AppButton), findsNothing);
      expect(find.text('Суд может вернуть иск.'), findsOneWidget);
    });
  });

  testWidgets('StepCard — порядок слотов по SPEC AG-0047 §1 и AG-0054 §1', (
    tester,
  ) async {
    await pumpKit(
      tester,
      SingleChildScrollView(
        child: StepCard(
          number: 1,
          title: 'Шаг',
          condition: 'условие',
          caption: 'текст',
          badge: const Text('бейдж'),
          documents: const <Widget>[Text('документ')],
          choice: const Text('или'),
          instruction: const Text('инструкция'),
          links: const <Widget>[Text('сайт')],
          checklist: const Text('чек-лист'),
          howTo: const Text('кнопка-инструкция'),
          guide: const Text('pdf'),
          notes: const <Widget>[Text('плашка')],
          mark: const Text('отметка'),
          goToLabel: 'переход',
          onGoTo: () {},
          actionLabel: 'Пришёл ответ',
          onAction: () {},
        ),
      ),
      surfaceSize: const Size(390, 1200),
    );

    final order = <String>[
      'условие',
      'Шаг',
      'текст',
      'бейдж',
      'документ',
      'или',
      'инструкция',
      'сайт',
      'чек-лист',
      'кнопка-инструкция',
      'pdf',
      'плашка',
      'отметка',
      'переход',
      'Пришёл ответ',
    ];
    final tops = [
      for (final text in order) tester.getRect(find.text(text)).top,
    ];

    for (var index = 1; index < tops.length; index++) {
      expect(
        tops[index],
        greaterThan(tops[index - 1]),
        reason: '${order[index]} ниже ${order[index - 1]}',
      );
    }
  });
}
