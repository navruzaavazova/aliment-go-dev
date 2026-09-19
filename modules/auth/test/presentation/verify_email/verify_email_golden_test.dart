import 'package:auth/domain/failures/auth_failure.dart';
import 'package:auth/domain/usecases/verify_email_use_case.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:ui_kit/ui_kit.dart';

import '../../support/auth_harness.dart';
import '../../support/fixtures.dart';
import '../../support/pump_auth.dart';

/// S1.3 во всех состояниях кода в обеих темах на эталоне 402 × 874:
/// отсчёт (как в макете — 00:42 и четыре цифры), код не подошёл (S1.3-e,
/// отсчёт уже истёк), код устарел, блокировка. На пределе — 360 × 640
/// и `textScale 1.3`.
void main() {
  late AuthHarness harness;

  setUpAll(
    () => registerFallbackValue(VerifyEmailParams(email: testEmail, code: '')),
  );

  setUp(() async => harness = await AuthHarness.setUp());
  tearDown(() => harness.dispose());

  final otp = find.descendant(
    of: find.byType(OtpField),
    matching: find.byType(TextField),
  );

  Future<void> expectGolden(String name) => expectLater(
    find.byType(MaterialApp),
    matchesGoldenFile('goldens/verify_$name.png'),
  );

  /// Ввод и проверка кода с ответом [failure]; отсчёт перед этим истёк,
  /// если [afterCountdown].
  Future<void> enterCode(
    WidgetTester tester,
    AppFailure failure, {
    bool afterCountdown = true,
  }) async {
    when(() => harness.mocks.verifyEmail(any()))
        .thenAnswer((_) async => Result.failure(failure));
    if (afterCountdown) {
      harness.mocks.clock.elapse(const Duration(seconds: 42));
      await tester.pump();
    }
    await tester.enterText(otp, '491533');
    await tester.pumpAndSettle();
  }

  for (final (String name, Brightness brightness) in <(String, Brightness)>[
    ('light', Brightness.light),
    ('dark', Brightness.dark),
  ]) {
    testWidgets('S1.3 — отсчёт — $name', (tester) async {
      await harness.pumpVerifyEmail(tester, brightness: brightness);
      await tester.enterText(otp, '4915');
      await tester.pumpAndSettle();

      await expectGolden(name);
    });

    testWidgets('S1.3-e — $name', (tester) async {
      await harness.pumpVerifyEmail(tester, brightness: brightness);
      await enterCode(tester, const CodeInvalidFailure(attemptsLeft: 3));

      await expectGolden('error_$name');
    });

    testWidgets('код устарел — $name', (tester) async {
      await harness.pumpVerifyEmail(tester, brightness: brightness);
      await enterCode(tester, const CodeExpiredFailure());

      await expectGolden('expired_$name');
    });

    testWidgets('блокировка — $name', (tester) async {
      await harness.pumpVerifyEmail(tester, brightness: brightness);
      await enterCode(
        tester,
        const CodeLockedFailure(retryAfter: Duration(minutes: 15)),
        afterCountdown: false,
      );

      await expectGolden('locked_$name');
    });
  }

  testWidgets('S1.3-e — 360 × 640', (tester) async {
    await harness.pumpVerifyEmail(tester, surfaceSize: authNarrowSize);
    await enterCode(tester, const CodeInvalidFailure(attemptsLeft: 3));

    await expectGolden('error_narrow_light');
  });

  testWidgets('S1.3-e — textScale 1.3', (tester) async {
    await harness.pumpVerifyEmail(tester, textScale: 1.3);
    await enterCode(tester, const CodeInvalidFailure(attemptsLeft: 3));

    await expectGolden('error_scaled_light');
  });
}
