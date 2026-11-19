import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui_kit/ui_kit.dart';

import '../support/pump_kit.dart';

/// Содержимое шага спецблока AG-0038 (D74): бейдж срока взыскателя,
/// плашки, чек-лист, сайты, выбор «или», «Действий не требуется».
void main() {
  group('SubmitBadge', () {
    testWidgets('капсом; скринридер читает исходную подпись', (tester) async {
      await pumpKit(tester, const SubmitBadge(label: 'Подать до 14 ноября'));

      expect(find.text('ПОДАТЬ ДО 14 НОЯБРЯ'), findsOneWidget);
      expect(find.bySemanticsLabel('Подать до 14 ноября'), findsOneWidget);
    });
  });

  group('StepNote', () {
    testWidgets(
      'юрист: заголовок, текст и LawyerButton — нажатие зовёт onLawyer',
      (tester) async {
        var taps = 0;
        await pumpKit(
          tester,
          StepNote(
            icon: AlgIcons.gavel,
            tone: StepNoteTone.lawyer,
            title: 'Нужна помощь юриста',
            text: 'Иск подаётся в суд.',
            lawyerLabel: 'Обратиться к юристу',
            onLawyer: () => taps++,
          ),
        );

        expect(find.text('Нужна помощь юриста'), findsOneWidget);
        expect(find.text('Иск подаётся в суд.'), findsOneWidget);
        expect(find.byType(LawyerButton), findsOneWidget);

        await tester.tap(find.byType(LawyerButton));

        expect(taps, 1);
      },
    );

    testWidgets('нейтральная — без кнопки юриста, даже с подписью', (
      tester,
    ) async {
      await pumpKit(
        tester,
        StepNote(
          icon: AlgIcons.payments,
          text: 'Госпошлина — 3 000 ₽',
          lawyerLabel: 'Обратиться к юристу',
          onLawyer: () {},
        ),
      );

      expect(find.byType(LawyerButton), findsNothing);
    });

    testWidgets('юрист без onLawyer — без кнопки', (tester) async {
      await pumpKit(
        tester,
        const StepNote(
          icon: AlgIcons.gavel,
          tone: StepNoteTone.lawyer,
          text: 'Иск подаётся в суд.',
          lawyerLabel: 'Обратиться к юристу',
        ),
      );

      expect(find.byType(LawyerButton), findsNothing);
    });
  });

  group('StepChecklist', () {
    testWidgets('заголовок капсом и все пункты, без чекбоксов', (tester) async {
      await pumpKit(
        tester,
        const StepChecklist(
          title: 'Что приложить',
          items: <String>['Копия ИП', 'Квитанция'],
        ),
      );

      expect(find.text('ЧТО ПРИЛОЖИТЬ'), findsOneWidget);
      expect(find.text('Копия ИП'), findsOneWidget);
      expect(find.text('Квитанция'), findsOneWidget);
      expect(find.byType(AppCheckbox), findsNothing);
    });
  });

  testWidgets('StepChecklist — точка по центру первой строки и при 1.3', (
    tester,
  ) async {
    for (final scale in <double>[1, 1.3]) {
      await pumpKit(
        tester,
        const StepChecklist(
          title: 'Что приложить',
          items: <String>['Копия ИП'],
        ),
        textScale: scale,
      );

      final text = tester.getRect(find.text('Копия ИП'));
      final dot = tester.getRect(
        find
            .descendant(
              of: find.byType(StepChecklist),
              matching: find.byWidgetPredicate(
                (widget) =>
                    widget is DecoratedBox &&
                    widget.decoration is BoxDecoration &&
                    (widget.decoration as BoxDecoration).shape ==
                        BoxShape.circle,
              ),
            )
            .first,
      );

      expect(
        (dot.center.dy - text.center.dy).abs(),
        lessThan(1),
        reason: 'textScale $scale',
      );
    }
  });

  group('SiteButton', () {
    testWidgets('нажатие зовёт onTap', (tester) async {
      var taps = 0;
      await pumpKit(
        tester,
        Center(
          child: SiteButton(
            label: 'Калькулятор неустойки',
            onTap: () => taps++,
          ),
        ),
      );

      await tester.tap(find.text('Калькулятор неустойки'));

      expect(taps, 1);
    });
  });

  group('StepAlternatives', () {
    const options = <StepAlternativeOption>[
      StepAlternativeOption(
        title: 'Жалоба прокурору',
        caption: 'По ст. 124 УПК РФ',
        documents: <Widget>[
          DocRow(icon: AlgIcons.description, title: 'Жалоба прокурору'),
        ],
      ),
      StepAlternativeOption(title: 'Жалоба в суд'),
    ];

    testWidgets(
      'свёрнуты; тап раскрывает пояснение и документы, повтор — сворачивает',
      (tester) async {
        await pumpKit(
          tester,
          const StepAlternatives(options: options, orLabel: 'или'),
        );

        expect(find.text('ИЛИ'), findsOneWidget);
        expect(find.text('По ст. 124 УПК РФ'), findsNothing);

        await tester.tap(find.text('Жалоба прокурору'));
        await tester.pump();

        expect(find.text('По ст. 124 УПК РФ'), findsOneWidget);
        expect(find.byType(DocRow), findsOneWidget);

        await tester.tap(find.text('Жалоба прокурору').first);
        await tester.pump();

        expect(find.text('По ст. 124 УПК РФ'), findsNothing);
      },
    );

    testWidgets('вариант без пояснения и документов не раскрывается', (
      tester,
    ) async {
      await pumpKit(
        tester,
        const StepAlternatives(options: options, orLabel: 'или'),
      );

      expect(find.byIcon(AlgIcons.expandMore), findsOneWidget);
    });
  });

  group('StepCard — содержимое шага', () {
    testWidgets('выбор, сайты, плашки и чек-лист — все на месте', (
      tester,
    ) async {
      await pumpKit(
        tester,
        SingleChildScrollView(
          child: StepCard(
            number: 3,
            title: 'Подайте иск',
            badge: const SubmitBadge(label: 'Подать до 1 декабря'),
            choice: const StepAlternatives(
              options: <StepAlternativeOption>[
                StepAlternativeOption(title: 'Путь А'),
                StepAlternativeOption(title: 'Путь Б'),
              ],
              orLabel: 'или',
            ),
            links: <Widget>[SiteButton(label: 'Сайт', onTap: () {})],
            notes: const <Widget>[
              StepNote(icon: AlgIcons.payments, text: 'Госпошлина'),
            ],
            checklist: const StepChecklist(
              title: 'Что приложить',
              items: <String>['Копия ИП'],
            ),
          ),
        ),
      );

      expect(find.text('ПОДАТЬ ДО 1 ДЕКАБРЯ'), findsOneWidget);
      expect(find.text('Путь Б'), findsOneWidget);
      expect(find.text('Сайт'), findsOneWidget);
      expect(find.text('Госпошлина'), findsOneWidget);
      expect(find.text('Копия ИП'), findsOneWidget);
    });
  });

  group('CalmState', () {
    testWidgets('заголовок и суть', (tester) async {
      await pumpKit(
        tester,
        const CalmState(title: 'Действий не требуется', text: 'Долг погашен.'),
      );

      expect(find.text('Действий не требуется'), findsOneWidget);
      expect(find.text('Долг погашен.'), findsOneWidget);
      expect(find.byIcon(AlgIcons.taskAlt), findsOneWidget);
    });
  });
}
