import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui_kit/ui_kit.dart';

import '../../support/auth_harness.dart';
import '../../support/pump_auth.dart';

/// S1.2 как в пакете: почта и пароль введены, обязательные правила
/// выполнены, заглавной нет, согласие отмечено. Обе темы на эталоне
/// и два снимка на пределе — 360 × 640 и `textScale 1.3`.
void main() {
  late AuthHarness harness;

  setUp(() async => harness = await AuthHarness.setUp());
  tearDown(() => harness.dispose());

  Future<void> expectGolden(String name) => expectLater(
    find.byType(MaterialApp),
    matchesGoldenFile('goldens/register_$name.png'),
  );

  Future<void> fill(WidgetTester tester) async {
    final fields = find.byType(AppTextField);
    await tester.enterText(fields.first, 'm.ivanova@mail.ru');
    await tester.enterText(fields.last, 'пароль2026');
    // На узком экране строка согласия ниже края скролла — сначала к ней.
    final policy = find.text('Согласен с политикой и обработкой данных');
    await tester.ensureVisible(policy);
    await tester.pump();
    await tester.tap(policy);
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
  }

  for (final (String name, Brightness brightness) in <(String, Brightness)>[
    ('light', Brightness.light),
    ('dark', Brightness.dark),
  ]) {
    testWidgets('S1.2 — $name', (tester) async {
      await harness.pumpRegister(tester, brightness: brightness);
      await fill(tester);

      await expectGolden(name);
    });
  }

  testWidgets('S1.2 — до ввода', (tester) async {
    await harness.pumpRegister(tester);
    await tester.pumpAndSettle();

    await expectGolden('empty_light');
  });

  testWidgets('S1.2 — 360 × 640', (tester) async {
    await harness.pumpRegister(tester, surfaceSize: authNarrowSize);
    await fill(tester);

    await expectGolden('narrow_light');
  });

  testWidgets('S1.2 — textScale 1.3', (tester) async {
    await harness.pumpRegister(tester, textScale: 1.3);
    await fill(tester);

    await expectGolden('scaled_light');
  });
}
