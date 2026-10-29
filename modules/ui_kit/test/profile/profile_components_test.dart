import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui_kit/ui_kit.dart';

import '../support/pump_kit.dart';

void main() {
  group('AccountCard', () {
    testWidgets('длинная почта режется в одну строку, без overflow', (
      tester,
    ) async {
      const email = 'maria.alexandrovna.ivanova.vzyskatel@long-domain-mail.ru';
      await pumpKit(
        tester,
        const AccountCard(title: email),
        surfaceSize: const Size(360, 640),
        textScale: 1.3,
      );

      final text = tester.widget<Text>(find.text(email));
      expect(text.maxLines, 1);
      expect(text.overflow, TextOverflow.ellipsis);
      expect(tester.takeException(), isNull);
    });

    testWidgets('аватар аккаунта залит, гостя — контуром', (
      tester,
    ) async {
      await pumpKit(
        tester,
        const Column(
          children: <Widget>[
            AccountCard(title: 'a@mail.ru'),
            AccountCard(
              title: 'Вы вошли как гость',
              variant: AccountCardVariant.guest,
            ),
          ],
        ),
      );

      final fills = tester
          .widgetList<Icon>(find.byIcon(AlgIcons.person))
          .map((icon) => icon.fill);
      expect(fills, <double?>[1, 0]);
    });
  });

  group('SettingsRow', () {
    testWidgets('нажимается целиком, высота не меньше 52', (tester) async {
      var taps = 0;
      await pumpKit(
        tester,
        SettingsGroup(
          title: 'Аккаунт',
          rows: <SettingsRow>[
            SettingsRow(
              icon: AlgIcons.logout,
              title: 'Выйти',
              tone: SettingsRowTone.accent,
              onTap: () => taps++,
            ),
          ],
        ),
      );

      await tester.tap(find.text('Выйти'));

      expect(taps, 1);
      expect(
        tester.getSize(find.byType(SettingsRow)).height,
        greaterThanOrEqualTo(52),
      );
      expect(find.text('АККАУНТ'), findsOneWidget);
    });

    testWidgets('без onTap — не кнопка, значение справа', (tester) async {
      await pumpKit(
        tester,
        const SettingsRow(
          icon: AlgIcons.info,
          title: 'Версия',
          value: '1.0.0 (42)',
        ),
      );

      expect(find.text('1.0.0 (42)'), findsOneWidget);
      expect(find.byType(GestureDetector), findsNothing);
    });

    testWidgets('между строками группы — грань, у одной строки — нет', (
      tester,
    ) async {
      await pumpKit(
        tester,
        const SettingsGroup(
          rows: <SettingsRow>[
            SettingsRow(icon: AlgIcons.info, title: 'Один'),
            SettingsRow(icon: AlgIcons.info, title: 'Два'),
          ],
        ),
      );

      expect(
        find.descendant(
          of: find.byType(SettingsGroup),
          matching: find.byType(ColoredBox),
        ),
        findsOneWidget,
      );
    });
  });
}
