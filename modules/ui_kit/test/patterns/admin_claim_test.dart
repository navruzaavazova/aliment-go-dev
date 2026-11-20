import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui_kit/ui_kit.dart';

import '../support/pump_kit.dart';

/// Административный иск AG-0047, часть 2: строка PDF-инструкции
/// `GuideFileRow` в четырёх состояниях (SPEC §4) и подпись под строкой
/// документа любого статуса (§6).
void main() {
  const title = 'Скачать инструкцию по иску (PDF)';

  Future<int Function()> pumpRow(
    WidgetTester tester,
    GuideFileState state, {
    String subtitle = 'PDF · 1,2 МБ · для вас, в суд не подаётся',
    String? actionLabel,
  }) async {
    var taps = 0;
    await pumpKit(
      tester,
      GuideFileRow(
        title: title,
        subtitle: subtitle,
        state: state,
        actionLabel: actionLabel,
        onTap: () => taps++,
      ),
      settle: state != GuideFileState.downloading,
    );

    return () => taps;
  }

  group('GuideFileRow', () {
    testWidgets('обычное: download справа, нажимается, высота ≥ 60', (
      tester,
    ) async {
      final taps = await pumpRow(tester, GuideFileState.idle);

      expect(find.byIcon(AlgIcons.download), findsOneWidget);
      expect(find.byIcon(AlgIcons.pictureAsPdf), findsOneWidget);
      await tester.tap(find.byType(GuideFileRow));
      expect(taps(), 1);
      expect(
        tester.getSize(find.byType(GuideFileRow)).height,
        greaterThanOrEqualTo(60),
      );
      expect(
        find.bySemanticsLabel(
          '$title, PDF · 1,2 МБ · для вас, в суд не подаётся',
        ),
        findsOneWidget,
      );
    });

    testWidgets('скачивается: индикатор, нажатия нет', (tester) async {
      final taps = await pumpRow(
        tester,
        GuideFileState.downloading,
        subtitle: 'Скачивается…',
        actionLabel: 'Открыть',
      );

      expect(find.byType(Spinner), findsOneWidget);
      expect(find.byIcon(AlgIcons.download), findsNothing);
      expect(find.text('Открыть'), findsNothing);
      await tester.tap(find.byType(GuideFileRow));
      expect(taps(), 0);
    });

    testWidgets('скачано: «Открыть» вместо иконки, нажимается', (tester) async {
      final taps = await pumpRow(
        tester,
        GuideFileState.downloaded,
        subtitle: 'Скачано · 1,2 МБ',
        actionLabel: 'Открыть',
      );

      expect(find.text('Открыть'), findsOneWidget);
      expect(find.byIcon(AlgIcons.download), findsNothing);
      await tester.tap(find.byType(GuideFileRow));
      expect(taps(), 1);
      expect(
        find.bySemanticsLabel('$title, Скачано · 1,2 МБ, Открыть'),
        findsOneWidget,
      );
    });

    testWidgets('ошибка: вторая строка error, «Повторить»', (tester) async {
      final taps = await pumpRow(
        tester,
        GuideFileState.failed,
        subtitle: 'Не скачалось. Проверьте интернет',
        actionLabel: 'Повторить',
      );

      final element = tester.element(find.byType(GuideFileRow));
      final subtitle = tester.widget<Text>(
        find.text('Не скачалось. Проверьте интернет'),
      );
      expect(subtitle.style?.color, element.alg.error);
      await tester.tap(find.text('Повторить'));
      expect(taps(), 1);
    });

    testWidgets('длинные подписи переносятся без многоточия', (tester) async {
      await pumpKit(
        tester,
        SizedBox(
          width: 220,
          child: GuideFileRow(
            title: title,
            subtitle: 'PDF · 1,2 МБ · для вас, в суд не подаётся',
            state: GuideFileState.idle,
            onTap: () {},
          ),
        ),
      );

      final text = tester.widget<Text>(find.text(title));
      expect(text.overflow, isNot(TextOverflow.ellipsis));
      expect(text.maxLines, isNull);
      expect(tester.takeException(), isNull);
    });
  });

  group('DocRow — подпись у любого статуса (AG-0047 §6)', () {
    testWidgets('ready и missing рисуют подпись под названием', (tester) async {
      await pumpKit(
        tester,
        Column(
          children: <Widget>[
            DocRow.ready(
              title: 'Ходатайство о восстановлении срока',
              caption: 'Укажите уважительную причину',
              onDownload: () {},
            ),
            const DocRow.missing(
              title: 'Ходатайство',
              statusLabel: 'Нужны данные',
              caption: 'Приложите доказательства',
            ),
            const DocRow.submitted(
              title: 'Иск',
              statusLabel: 'Подано',
              caption: 'Вместе с иском',
            ),
          ],
        ),
      );

      expect(find.text('Укажите уважительную причину'), findsOneWidget);
      expect(find.text('Приложите доказательства'), findsOneWidget);
      expect(find.text('Вместе с иском'), findsOneWidget);
    });
  });
}
