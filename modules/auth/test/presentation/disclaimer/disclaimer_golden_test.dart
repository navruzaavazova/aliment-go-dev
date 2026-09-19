import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/auth_harness.dart';
import '../../support/pump_auth.dart';

/// S0 в обеих темах на эталоне 402 × 874 и два снимка на пределе:
/// 360 × 640 и `textScale 1.3` (SPEC §8).
void main() {
  late AuthHarness harness;

  setUp(() async => harness = await AuthHarness.setUp());
  tearDown(() => harness.dispose());

  Future<void> expectGolden(String name) => expectLater(
    find.byType(MaterialApp),
    matchesGoldenFile('goldens/disclaimer_$name.png'),
  );

  for (final (String name, Brightness brightness) in <(String, Brightness)>[
    ('light', Brightness.light),
    ('dark', Brightness.dark),
  ]) {
    testWidgets('S0 — $name', (tester) async {
      await harness.pumpDisclaimer(tester, brightness: brightness);
      await tester.pumpAndSettle();

      await expectGolden(name);
    });

    testWidgets('S0 — обе отметки, кнопка активна — $name', (tester) async {
      await harness.pumpDisclaimer(tester, brightness: brightness);
      await tester.tap(find.text('Понимаю, что приложение не заменяет юриста'));
      await tester.tap(find.text('Мне есть 18 лет, я взыскатель алиментов'));
      await tester.pumpAndSettle();

      await expectGolden('checked_$name');
    });
  }

  testWidgets('S0 — 360 × 640', (tester) async {
    await harness.pumpDisclaimer(tester, surfaceSize: authNarrowSize);
    await tester.pumpAndSettle();

    await expectGolden('narrow_light');
  });

  testWidgets('S0 — textScale 1.3', (tester) async {
    await harness.pumpDisclaimer(tester, textScale: 1.3);
    await tester.pumpAndSettle();

    await expectGolden('scaled_light');
  });
}
