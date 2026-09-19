import 'package:auth/domain/entities/email_sent.dart';
import 'package:auth/domain/failures/auth_failure.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:ui_kit/ui_kit.dart';

import '../../support/auth_harness.dart';
import '../../support/fixtures.dart';

/// S1.5, S1.5-ok и S1.5-err в обеих темах на эталоне 402 × 874.
void main() {
  late AuthHarness harness;

  setUpAll(() => registerFallbackValue(testEmail));

  setUp(() async => harness = await AuthHarness.setUp());
  tearDown(() => harness.dispose());

  Future<void> expectGolden(String name) => expectLater(
    find.byType(MaterialApp),
    matchesGoldenFile('goldens/reset_$name.png'),
  );

  Future<void> send(
    WidgetTester tester,
    Result<AppFailure, EmailSent> result,
  ) async {
    when(() => harness.mocks.requestReset(any()))
        .thenAnswer((_) async => result);
    await tester.tap(
      find.descendant(
        of: find.byType(StickyActionBar),
        matching: find.byType(AppButton),
      ),
    );
    await tester.pumpAndSettle();
  }

  for (final (String name, Brightness brightness) in <(String, Brightness)>[
    ('light', Brightness.light),
    ('dark', Brightness.dark),
  ]) {
    testWidgets('S1.5 — $name', (tester) async {
      await harness.pumpPasswordReset(tester, brightness: brightness);
      await tester.pumpAndSettle();

      await expectGolden(name);
    });

    testWidgets('S1.5-ok — $name', (tester) async {
      await harness.pumpPasswordReset(tester, brightness: brightness);
      await send(tester, const Result.success(testEmailSent));

      await expectGolden('sent_$name');
    });

    testWidgets('S1.5-err — $name', (tester) async {
      await harness.pumpPasswordReset(tester, brightness: brightness);
      await send(tester, const Result.failure(MailUnavailableFailure()));

      await expectGolden('failed_$name');
    });
  }
}
