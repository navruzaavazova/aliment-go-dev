import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui_kit/ui_kit.dart';

import '../support/pump_kit.dart';

void main() {
  const longTitle =
      'Заявление о возбуждении уголовного дела по статье 157 УК РФ '
      'в отношении должника по алиментам';

  group('HistoryEventRow', () {
    testWidgets('с нажатием — строка целиком и не ниже 48', (tester) async {
      var taps = 0;
      await pumpKit(
        tester,
        HistoryEventRow.dot(
          title: 'План · версия 1',
          isPrimary: true,
          trailing: const HistoryEventChevron(),
          onTap: () => taps++,
        ),
      );

      await tester.tap(find.byType(HistoryEventRow));

      expect(taps, 1);
      expect(
        tester.getSize(find.byType(HistoryEventRow)).height,
        greaterThanOrEqualTo(AlgShapes.minTouch),
      );
      expect(find.byIcon(AlgIcons.chevronRight), findsOneWidget);
    });

    testWidgets('без нажатия — не кнопка', (tester) async {
      await pumpKit(
        tester,
        const HistoryEventRow.dot(title: 'Дело создано', subtitle: '14:05'),
      );

      expect(
        tester.getSemantics(find.text('Дело создано')),
        isNot(matchesSemantics(isButton: true)),
      );
      expect(find.text('14:05'), findsOneWidget);
    });

    testWidgets(
      'раскрытие: иконка и признак expanded, содержимое под заголовком',
      (tester) async {
        final handle = tester.ensureSemantics();
        await pumpKit(
          tester,
          HistoryEventRow.icon(
            icon: AlgIcons.chatBubble,
            tone: HistoryEventTone.accent,
            title: 'Ситуация изменилась',
            trailing: const HistoryEventToggle(isExpanded: true),
            details: const Text('уточнения'),
            onTap: () {},
          ),
        );

        expect(find.byIcon(AlgIcons.expandLess), findsOneWidget);
        expect(find.text('уточнения'), findsOneWidget);
        expect(
          tester.getTopLeft(find.text('уточнения')).dx,
          tester.getTopLeft(find.text('Ситуация изменилась')).dx,
        );
        expect(
          find.bySemanticsLabel(RegExp('Ситуация изменилась')),
          findsOneWidget,
        );
        expect(
          tester.getSemantics(find.byType(GestureDetector).first),
          matchesSemantics(
            isButton: true,
            hasExpandedState: true,
            isExpanded: true,
            hasTapAction: true,
            label: 'Ситуация изменилась\nуточнения',
          ),
        );
        handle.dispose();
      },
    );

    testWidgets('у точки и у иконки текст на одной вертикали (⏳ Д-132)', (
      tester,
    ) async {
      await pumpKit(
        tester,
        const HistoryEventGroup(
          rows: <Widget>[
            HistoryEventRow.dot(title: 'Дело создано'),
            HistoryEventRow.icon(
              icon: AlgIcons.eventAvailable,
              tone: HistoryEventTone.success,
              title: 'Подано 5 документов',
            ),
          ],
        ),
      );

      expect(
        tester.getTopLeft(find.text('Дело создано')).dx,
        tester.getTopLeft(find.text('Подано 5 документов')).dx,
      );
    });

    for (final (String name, double width, double scale)
        in <(String, double, double)>[('320', 320, 1), ('шрифт ×2', 390, 2)]) {
      testWidgets('$name — длинный текст переносится без переполнения', (
        tester,
      ) async {
        await pumpKit(
          tester,
          HistoryEventGroup(
            rows: <Widget>[
              HistoryEventRow.dot(
                title: longTitle,
                subtitle: longTitle,
                isPrimary: true,
                trailing: const HistoryEventStatus(
                  StatusPill(label: 'Текущая', tone: AlgStatusTone.needsUser),
                ),
                onTap: () {},
              ),
              const HistoryEventRow.icon(
                icon: AlgIcons.chatBubble,
                tone: HistoryEventTone.accent,
                title: longTitle,
                trailing: HistoryEventToggle(isExpanded: true),
                details: ClarificationList(
                  title: 'Уточнения · 1',
                  entries: <ClarificationEntry>[
                    ClarificationEntry(question: longTitle, answer: longTitle),
                  ],
                  note: longTitle,
                ),
              ),
            ],
          ),
          surfaceSize: Size(width, 2800),
          textScale: scale,
        );

        expect(tester.takeException(), isNull);
      });
    }
  });

  group('ClarificationList', () {
    testWidgets('заголовок капсом, пары и строка о допущении', (tester) async {
      await pumpKit(
        tester,
        const ClarificationList(
          title: 'Уточнения · 2',
          entries: <ClarificationEntry>[
            ClarificationEntry(question: 'Чем занимается?', answer: 'Не знаю'),
            ClarificationEntry(question: 'Ездит ли?', answer: 'Да'),
          ],
          note: '«Не знаю» стало допущением в версии 2.',
        ),
      );

      expect(find.text('УТОЧНЕНИЯ · 2'), findsOneWidget);
      expect(find.text('Не знаю'), findsOneWidget);
      expect(find.text('Да'), findsOneWidget);
      expect(
        find.text('«Не знаю» стало допущением в версии 2.'),
        findsOneWidget,
      );
    });

    testWidgets('без строки о допущении — её нет', (tester) async {
      await pumpKit(
        tester,
        const ClarificationList(
          title: 'Уточнения · 1',
          entries: <ClarificationEntry>[
            ClarificationEntry(question: 'Ездит ли?', answer: 'Да'),
          ],
        ),
      );

      expect(find.byType(Text), findsNWidgets(3));
    });
  });
}
