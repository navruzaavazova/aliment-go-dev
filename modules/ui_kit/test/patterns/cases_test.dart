import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui_kit/ui_kit.dart';

import '../support/pump_kit.dart';

void main() {
  const button = AppButton(label: 'Дозаполнить', onTap: _noop);

  group('NowCard', () {
    testWidgets('regular — без иконки ошибки и без «Ещё N»', (tester) async {
      await pumpKit(
        tester,
        const NowCard(title: 'Заголовок', text: 'Текст', action: button),
      );

      expect(find.text('Заголовок'), findsOneWidget);
      expect(find.text('Дозаполнить'), findsOneWidget);
      expect(find.byIcon(AlgIcons.error), findsNothing);
      expect(find.byType(GlassPanel), findsNothing);
    });

    testWidgets('urgent — стекло и иконка error', (tester) async {
      await pumpKit(
        tester,
        const NowCard(
          tone: NowCardTone.urgent,
          title: 'Заголовок',
          text: 'Текст',
          action: button,
        ),
      );

      expect(find.byIcon(AlgIcons.error), findsOneWidget);
      expect(find.byType(GlassPanel), findsOneWidget);
    });

    testWidgets('«Ещё N» нажимается и выше 48', (tester) async {
      var taps = 0;
      await pumpKit(
        tester,
        NowCard(
          title: 'Заголовок',
          text: 'Текст',
          action: button,
          moreLabel: 'Ещё 2 дела требуют действия',
          onMore: () => taps++,
        ),
      );

      await tester.tap(find.text('Ещё 2 дела требуют действия'));

      expect(taps, 1);
      expect(
        tester
            .getSize(
              find
                  .ancestor(
                    of: find.text('Ещё 2 дела требуют действия'),
                    matching: find.byType(ConstrainedBox),
                  )
                  .first,
            )
            .height,
        greaterThanOrEqualTo(AlgShapes.minTouch),
      );
    });
  });

  group('CaseCard', () {
    testWidgets('полная — прогресс и мета', (tester) async {
      await pumpKit(
        tester,
        const CaseCard(
          title: 'Дело',
          progress: 0.5,
          metaStart: 'шаг 1 из 10',
          metaEnd: '2 готовы',
        ),
      );

      expect(find.byType(StepProgress), findsOneWidget);
      expect(find.text('шаг 1 из 10'), findsOneWidget);
      expect(find.text('2 готовы'), findsOneWidget);
    });

    testWidgets('компактная — без прогресса и меты', (tester) async {
      await pumpKit(
        tester,
        const CaseCard(
          title: 'Дело',
          progress: 0.5,
          metaStart: 'шаг 1 из 10',
          isCompact: true,
        ),
      );

      expect(find.byType(StepProgress), findsNothing);
      expect(find.text('шаг 1 из 10'), findsNothing);
    });

    testWidgets('нажатие на карточку и на кнопку — разные', (tester) async {
      var cardTaps = 0;
      var actionTaps = 0;
      await pumpKit(
        tester,
        CaseCard(
          title: 'Дело',
          action: AppButton(label: 'Скачать', onTap: () => actionTaps++),
          onTap: () => cardTaps++,
        ),
      );

      await tester.tap(find.text('Скачать'));
      await tester.tap(find.text('Дело'));

      expect(actionTaps, 1);
      expect(cardTaps, 1);
    });
  });

  group('Факты', () {
    testWidgets('FactRow — нажатие и шеврон', (tester) async {
      var taps = 0;
      await pumpKit(
        tester,
        FactList(
          children: <Widget>[
            FactRow(title: 'Стороны', summary: 'Сводка', onTap: () => taps++),
          ],
        ),
      );

      await tester.tap(find.text('Стороны'));

      expect(taps, 1);
      expect(find.byIcon(AlgIcons.expandMore), findsOneWidget);
    });

    testWidgets('FactRow.unfilled — edit_note и пилюля вместо шеврона', (
      tester,
    ) async {
      await pumpKit(
        tester,
        const FactRow.unfilled(
          title: 'Прошлые подачи',
          fillLabel: 'Заполнить',
          onTap: _noop,
        ),
      );

      expect(find.byIcon(AlgIcons.editNote), findsOneWidget);
      expect(find.text('ЗАПОЛНИТЬ'), findsOneWidget);
      expect(find.byIcon(AlgIcons.expandMore), findsNothing);
    });

    testWidgets('FactExpanded — строки и сворачивание', (tester) async {
      var collapsed = 0;
      await pumpKit(
        tester,
        FactExpanded(
          title: 'Производство и долг',
          entries: const <(String, String)>[('Долг', '320 000 ₽')],
          onCollapse: () => collapsed++,
        ),
      );

      expect(find.text('Долг'), findsOneWidget);
      expect(find.text('320 000 ₽'), findsOneWidget);

      await tester.tap(find.text('Производство и долг'));

      expect(collapsed, 1);
    });
  });

  group('SummaryCard', () {
    testWidgets('S3 — только метрики и ссылка', (tester) async {
      var taps = 0;
      await pumpKit(
        tester,
        SummaryCard(
          metrics: const <MetricItem>[
            MetricItem(value: '6', label: 'готовы'),
            MetricItem(value: '3', label: 'нужны данные'),
          ],
          link: LinkRow(title: 'Все документы', onTap: () => taps++),
        ),
      );

      await tester.tap(find.text('Все документы'));

      expect(find.byType(MetricStrip), findsOneWidget);
      expect(taps, 1);
    });

    testWidgets('S3 — устаревший план без метрик', (tester) async {
      await pumpKit(
        tester,
        const SummaryCard(text: 'Резюме', isTextMuted: true),
      );

      expect(find.text('Резюме'), findsOneWidget);
      expect(find.byType(MetricStrip), findsNothing);
    });
  });

  testWidgets('CallToPlan — без прогресса', (tester) async {
    await pumpKit(
      tester,
      const CallToPlan(title: 'Плана пока нет', text: 'Опишите ситуацию'),
    );

    expect(find.text('Плана пока нет'), findsOneWidget);
    expect(find.byType(StepProgress), findsNothing);
  });
}

void _noop() {}
