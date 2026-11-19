import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui_kit/ui_kit.dart';

import '../support/pump_kit.dart';

void main() {
  const button = AppButton(label: 'Дозаполнить', onTap: _noop);

  group('NowCard', () {
    testWidgets('regular — без иконки ошибки и без «Ещё N»', (tester) async {
      await pumpKit(
        tester,
        const NowCard(
          caseLabel: 'Дело',
          title: 'Заголовок',
          text: 'Текст',
          action: button,
        ),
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
          caseLabel: 'Дело',
          title: 'Заголовок',
          text: 'Текст',
          action: button,
        ),
      );

      expect(find.byIcon(AlgIcons.error), findsOneWidget);
      expect(find.byType(GlassPanel), findsOneWidget);
    });

    testWidgets('urgent — иконка от фичи (AG-0030)', (tester) async {
      await pumpKit(
        tester,
        const NowCard(
          tone: NowCardTone.urgent,
          icon: AlgIcons.markEmailUnread,
          caseLabel: 'Дело',
          title: 'Заголовок',
          text: 'Текст',
          action: button,
        ),
      );

      expect(find.byIcon(AlgIcons.markEmailUnread), findsOneWidget);
      expect(find.byIcon(AlgIcons.error), findsNothing);
    });

    testWidgets('regular — иконку не рисует, даже если задана', (tester) async {
      await pumpKit(
        tester,
        const NowCard(
          icon: AlgIcons.gavel,
          caseLabel: 'Дело',
          title: 'Заголовок',
          text: 'Текст',
          action: button,
        ),
      );

      expect(find.byIcon(AlgIcons.gavel), findsNothing);
    });

    testWidgets('строка дела — над заголовком, с иконкой папки', (
      tester,
    ) async {
      await pumpKit(
        tester,
        const NowCard(
          caseLabel: 'Пристав бездействует · Иванов П. А.',
          title: 'Заголовок',
          text: 'Текст',
          action: button,
        ),
      );

      expect(find.text('Пристав бездействует · Иванов П. А.'), findsOneWidget);
      expect(find.byIcon(AlgIcons.folder), findsOneWidget);
      expect(
        tester.getTopLeft(find.text('Пристав бездействует · Иванов П. А.')).dy,
        lessThan(tester.getTopLeft(find.text('Заголовок')).dy),
      );
    });

    testWidgets('без text — пояснения нет, кнопка через 14 от заголовка', (
      tester,
    ) async {
      await pumpKit(
        tester,
        const NowCard(caseLabel: 'Дело', title: 'Заголовок', action: button),
      );

      final column = tester.widget<Column>(
        find
            .ancestor(of: find.text('Заголовок'), matching: find.byType(Column))
            .first,
      );
      expect(column.children, hasLength(1));
      expect(
        tester.getTopLeft(find.byType(AppButton)).dy -
            tester.getBottomLeft(find.text('Заголовок')).dy,
        14,
      );
    });

    testWidgets('urgent — строка дела выше иконки повода, на всю ширину', (
      tester,
    ) async {
      await pumpKit(
        tester,
        const NowCard(
          tone: NowCardTone.urgent,
          caseLabel: 'Дело',
          title: 'Заголовок',
          text: 'Текст',
          action: button,
        ),
      );

      final caseRect = tester.getRect(find.text('Дело'));
      final iconRect = tester.getRect(find.byIcon(AlgIcons.error));
      final folderRect = tester.getRect(find.byIcon(AlgIcons.folder));

      expect(caseRect.bottom, lessThanOrEqualTo(iconRect.top));
      expect(folderRect.left, iconRect.left);
    });

    testWidgets('длинная строка дела — не больше 2 строк с многоточием', (
      tester,
    ) async {
      final label = List<String>.filled(20, 'Очень длинное название').join(' ');
      await pumpKit(
        tester,
        NowCard(caseLabel: label, title: 'Заголовок', action: button),
      );

      final text = tester.widget<Text>(find.text(label));
      expect(text.maxLines, 2);
      expect(text.overflow, TextOverflow.ellipsis);
      // Обрезано на двух строках, а не растянуто вниз.
      expect(
        tester
            .renderObject<RenderParagraph>(find.text(label))
            .didExceedMaxLines,
        isTrue,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('плашка не нажимается и без долгого нажатия', (tester) async {
      await pumpKit(
        tester,
        const NowCard(
          caseLabel: 'Дело',
          title: 'Заголовок',
          text: 'Текст',
          action: button,
        ),
      );

      // Нажимается только кнопка: над текстами и строкой дела нет ни
      // детектора, ни InkWell — ни нажатия, ни долгого нажатия (D78).
      for (final label in <String>['Дело', 'Заголовок', 'Текст']) {
        final inCard = find.ancestor(
          of: find.text(label),
          matching: find.descendant(
            of: find.byType(NowCard),
            matching: find.byWidgetPredicate(
              (widget) => widget is GestureDetector || widget is InkWell,
            ),
          ),
        );
        expect(inCard, findsNothing);
      }
    });

    testWidgets('«Ещё N» нажимается и выше 48', (tester) async {
      var taps = 0;
      await pumpKit(
        tester,
        NowCard(
          caseLabel: 'Дело',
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

    testWidgets('счётчики — пилюли 24 neutral капсом, и у компактной', (
      tester,
    ) async {
      await pumpKit(
        tester,
        const CaseCard(
          title: 'Дело',
          counters: <String>['1 жалоба', '2 ждут данных'],
          isCompact: true,
        ),
      );

      final pills = tester.widgetList<StatusPill>(find.byType(StatusPill));
      expect(pills.map((pill) => pill.label), ['1 жалоба', '2 ждут данных']);
      expect(pills.every((pill) => pill.size == StatusPillSize.s24), isTrue);
      expect(
        pills.every((pill) => pill.tone == AlgStatusTone.inProgress),
        isTrue,
      );
      expect(find.text('1 ЖАЛОБА'), findsOneWidget);
    });

    testWidgets('без счётчиков и пометки — их нет', (tester) async {
      await pumpKit(tester, const CaseCard(title: 'Дело'));

      expect(find.byType(StatusPill), findsNothing);
      expect(find.byIcon(AlgIcons.history), findsNothing);
    });

    testWidgets('пометка над заголовком — history и капс', (tester) async {
      await pumpKit(
        tester,
        const CaseCard(eyebrow: 'Последнее изменённое', title: 'Дело'),
      );

      expect(find.byIcon(AlgIcons.history), findsOneWidget);
      expect(find.text('ПОСЛЕДНЕЕ ИЗМЕНЁННОЕ'), findsOneWidget);
      expect(
        tester.getTopLeft(find.text('ПОСЛЕДНЕЕ ИЗМЕНЁННОЕ')).dy,
        lessThan(tester.getTopLeft(find.text('Дело')).dy),
      );
      expect(find.bySemanticsLabel('Последнее изменённое'), findsOneWidget);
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
