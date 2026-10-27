import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui_kit/ui_kit.dart';

import '../support/pump_kit.dart';

/// Компоненты и варианты кита из AG-0031: тост с исходом, диалог-вопрос,
/// заголовок «Завершённые», приглушённая карточка с долгим нажатием.
void main() {
  group('Toast.onDismissed', () {
    Future<List<String>> showToast(
      WidgetTester tester, {
      bool withAction = true,
    }) async {
      final events = <String>[];
      await pumpKit(
        tester,
        Builder(
          builder: (context) => AppButton(
            label: 'Показать',
            onTap: () =>
                Toast(
                  icon: AlgIcons.delete,
                  text: 'Дело удалено',
                  actionLabel: withAction ? 'Отменить' : null,
                  onAction: withAction ? () => events.add('undo') : null,
                ).show(
                  context,
                  duration: const Duration(seconds: 5),
                  onDismissed: () => events.add('dismissed'),
                ),
          ),
        ),
      );
      await tester.tap(find.text('Показать'));
      await tester.pump();

      return events;
    }

    testWidgets('ушёл по времени — onDismissed', (tester) async {
      final events = await showToast(tester);

      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();

      expect(events, <String>['dismissed']);
    });

    testWidgets('нажали действие — только действие', (tester) async {
      final events = await showToast(tester);

      await tester.tap(find.text('Отменить'));
      await tester.pumpAndSettle();

      expect(events, <String>['undo']);
    });

    testWidgets('вытеснил следующий тост — onDismissed', (tester) async {
      final events = await showToast(tester);

      await tester.tap(find.text('Показать'));
      await tester.pump();

      expect(events, <String>['dismissed']);
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
    });
  });

  group('ConfirmDialog — вопрос (AG-0031)', () {
    const dialog = ConfirmDialog(
      title: 'Удалить дело?',
      message:
          '«Пристав бездействует» удалится вместе со всем, что в нём есть.',
      details: ConfirmDetailsList(
        rows: <(IconData, String)>[
          (AlgIcons.description, 'План, версия 2'),
          (AlgIcons.history, 'История и факты дела'),
        ],
      ),
      footnote: 'Скачанные .docx на телефоне останутся.',
      actionLabel: 'Удалить',
      actionVariant: ButtonVariant.destructive,
      secondaryLabel: 'Отмена',
      secondaryStyle: ConfirmSecondaryStyle.cancel,
    );

    Future<List<ConfirmDialogAction?>> pumpHost(WidgetTester tester) async {
      final results = <ConfirmDialogAction?>[];
      await pumpKit(
        tester,
        Builder(
          builder: (context) => AppButton(
            label: 'Показать',
            onTap: () => unawaited(dialog.show(context).then(results.add)),
          ),
        ),
      );
      await tester.tap(find.text('Показать'));
      await tester.pumpAndSettle();

      return results;
    }

    testWidgets('без круга тона; плашка, сноска, destructive md50', (
      tester,
    ) async {
      await pumpHost(tester);

      expect(find.byIcon(AlgIcons.checkCircle), findsNothing);
      expect(find.text('План, версия 2'), findsOneWidget);
      expect(
        find.text('Скачанные .docx на телефоне останутся.'),
        findsOneWidget,
      );
      final action = tester.widget<AppButton>(
        find.widgetWithText(AppButton, 'Удалить'),
      );
      expect(action.variant, ButtonVariant.destructive);
      expect(action.size, ButtonSize.md50);
      final cancel = tester.widget<AppButton>(
        find.widgetWithText(AppButton, 'Отмена'),
      );
      expect(cancel.variant, ButtonVariant.text);
    });

    testWidgets('«Удалить» — primary, «Отмена» — secondary', (tester) async {
      final results = await pumpHost(tester);

      await tester.tap(find.text('Отмена'));
      await tester.pumpAndSettle();

      expect(results, <ConfirmDialogAction?>[ConfirmDialogAction.secondary]);
    });
  });

  group('Завершённые (AG-0031)', () {
    testWidgets('заголовок раздела: тап — переключение, без тапа стрелки нет', (
      tester,
    ) async {
      var taps = 0;
      await pumpKit(
        tester,
        Column(
          children: <Widget>[
            CollapsibleSectionHeader(
              title: 'Завершённые',
              count: 2,
              isExpanded: false,
              onTap: () => taps++,
            ),
            const CollapsibleSectionHeader(title: 'Только', isExpanded: true),
          ],
        ),
      );

      expect(find.text('ЗАВЕРШЁННЫЕ · 2'), findsOneWidget);
      expect(find.byIcon(AlgIcons.expandMore), findsOneWidget);
      expect(find.byIcon(AlgIcons.expandLess), findsNothing);
      expect(
        tester.getSize(find.byType(CollapsibleSectionHeader).first).height,
        greaterThanOrEqualTo(AlgShapes.minTouch),
      );

      await tester.tap(find.text('ЗАВЕРШЁННЫЕ · 2'));

      expect(taps, 1);
    });

    testWidgets('карточка: приглушена, долгое нажатие — с вибрацией', (
      tester,
    ) async {
      final haptics = <String>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'HapticFeedback.vibrate') {
            haptics.add(call.arguments as String);
          }

          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
      var longPresses = 0;

      await pumpKit(
        tester,
        CaseCard(
          title: 'Задолженность взыскана',
          isMuted: true,
          onTap: () {},
          onLongPress: () => longPresses++,
        ),
      );

      expect(
        tester.widget<Opacity>(find.byType(Opacity).first).opacity,
        CaseCard.mutedOpacity,
      );

      await tester.longPress(find.text('Задолженность взыскана'));

      expect(longPresses, 1);
      expect(haptics, <String>['HapticFeedbackType.lightImpact']);
    });
  });
}
