import 'package:auth/auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui_kit/ui_kit.dart';

import '../../support/auth_harness.dart';
import '../../support/fake_routers.dart';
import '../../support/pump_auth.dart';

void main() {
  late AuthHarness harness;

  setUp(() async => harness = await AuthHarness.setUp());
  tearDown(() => harness.dispose());

  Future<void> expectGolden(String name) => expectLater(
    find.byType(MaterialApp),
    matchesGoldenFile('goldens/created_$name.png'),
  );

  testWidgets('тексты S1.4 — из пакета дизайна', (tester) async {
    await harness.pumpAccountCreated(tester);

    expect(find.text('Аккаунт готов'), findsOneWidget);
    expect(find.text('ПОНАДОБИТСЯ ПОД РУКОЙ'), findsOneWidget);
    expect(
      find.text('Исполнительный лист или судебный приказ'),
      findsOneWidget,
    );
    expect(find.text('ФИО и дата рождения должника'), findsOneWidget);
    expect(
      find.text('Номер производства, если оно возбуждено'),
      findsOneWidget,
    );
    expect(find.text('Заполнить анкету'), findsOneWidget);
    expect(
      find.text(
        'Документов под рукой нет? Начните — поля можно заполнить позже',
      ),
      findsOneWidget,
    );
    expect(find.byType(ScreenHeader), findsNothing);
  });

  testWidgets('«Заполнить анкету» — анкета; иконка слева', (tester) async {
    await harness.pumpAccountCreated(tester);

    final button = tester.widget<AppButton>(
      find.widgetWithText(AppButton, 'Заполнить анкету'),
    );
    expect(button.leading, AlgIcons.arrowForward);

    await tester.tap(find.text('Заполнить анкету'));

    expect(harness.createdRouter.intakeCalls, 1);
  });

  testWidgets('системная «назад» не уводит с S1.4', (tester) async {
    final router = FakeAccountCreatedRouter();
    await pumpAuth(
      tester,
      Builder(
        builder: (context) => TextButton(
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => AccountCreatedScreen(router: router),
            ),
          ),
          child: const Text('открыть'),
        ),
      ),
    );
    await tester.tap(find.text('открыть'));
    await tester.pumpAndSettle();

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(find.byType(AccountCreatedScreen), findsOneWidget);
  });

  testWidgets('360 × 640 и крупный шрифт — без overflow', (tester) async {
    await harness.pumpAccountCreated(
      tester,
      surfaceSize: authNarrowSize,
      textScale: 1.3,
    );

    expect(tester.takeException(), isNull);
  });

  for (final (String name, Brightness brightness) in <(String, Brightness)>[
    ('light', Brightness.light),
    ('dark', Brightness.dark),
  ]) {
    testWidgets('снимок S1.4 — $name', (tester) async {
      await harness.pumpAccountCreated(tester, brightness: brightness);
      await tester.pumpAndSettle();

      await expectGolden(name);
    });
  }
}
