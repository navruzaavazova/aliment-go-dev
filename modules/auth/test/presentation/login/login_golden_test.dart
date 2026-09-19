import 'package:auth/domain/failures/auth_failure.dart';
import 'package:auth/domain/usecases/login_use_case.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../support/auth_harness.dart';
import '../../support/fixtures.dart';

/// S1.1 и S1.1-e в обеих темах на эталоне 402 × 874.
void main() {
  late AuthHarness harness;

  setUpAll(
    () => registerFallbackValue(
      LoginParams(email: testEmail, password: testPassword),
    ),
  );

  setUp(() async => harness = await AuthHarness.setUp());
  tearDown(() => harness.dispose());

  Future<void> expectGolden(String name) => expectLater(
    find.byType(MaterialApp),
    matchesGoldenFile('goldens/login_$name.png'),
  );

  Future<void> fill(WidgetTester tester) async {
    final fields = find.byType(TextField);
    await tester.enterText(fields.first, 'm.ivanova@mail.ru');
    await tester.enterText(fields.last, testPassword.value);
    // Снимаем без фокуса и клавиатуры — как в макете.
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
  }

  for (final (String name, Brightness brightness) in <(String, Brightness)>[
    ('light', Brightness.light),
    ('dark', Brightness.dark),
  ]) {
    testWidgets('S1.1 — $name', (tester) async {
      await harness.pumpLogin(tester, brightness: brightness);
      await fill(tester);

      await expectGolden(name);
    });

    testWidgets('S1.1-e — $name', (tester) async {
      when(() => harness.mocks.login(any())).thenAnswer(
        (_) async => const Result.failure(InvalidCredentialsFailure()),
      );
      await harness.pumpLogin(tester, brightness: brightness);
      await fill(tester);
      await tester.tap(find.text('Войти'));
      await tester.pumpAndSettle();

      await expectGolden('error_$name');
    });
  }
}
