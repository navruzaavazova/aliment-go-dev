import 'package:auth/auth.dart';
import 'package:common_base/di.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'auth_mocks.dart';
import 'auth_test_module.dart';
import 'fake_routers.dart';
import 'fixtures.dart';
import 'pump_auth.dart';

/// Всё, что нужно виджет-тесту экрана входа: моки, роутеры, DI-модуль
/// и готовые пампы экранов.
///
/// Один экземпляр на тест: `setUp(() async => harness = await AuthHarness.setUp())`.
class AuthHarness {
  AuthHarness._() {
    when(mocks.links.openPrivacyPolicy).thenAnswer((_) async {});
    // Черновика нет, пока тест не скажет обратное.
    when(
      () => mocks.readDraft(any()),
    ).thenAnswer((_) async => const Result<AppFailure, Email?>.success(null));
  }

  /// Сброс DI — асинхронный: не дождаться его значит получить сброс
  /// посреди теста, когда скоуп экрана уже поднят.
  static Future<AuthHarness> setUp() async {
    await GetIt.instance.reset();
    BaseDiModule.resetLaunchedScopes();
    registerFallbackValue(const EmptyUseCaseParams());

    return AuthHarness._();
  }

  final AuthMocks mocks = AuthMocks();

  final FakeStartRouter startRouter = FakeStartRouter();
  final FakeDisclaimerRouter disclaimerRouter = FakeDisclaimerRouter();
  final FakeLoginRouter loginRouter = FakeLoginRouter();
  final FakeRegisterRouter registerRouter = FakeRegisterRouter();
  final FakeVerifyEmailRouter verifyRouter = FakeVerifyEmailRouter();
  final FakeAccountCreatedRouter createdRouter = FakeAccountCreatedRouter();
  final FakePasswordResetRouter resetRouter = FakePasswordResetRouter();

  late final AuthTestDiModule module = AuthTestDiModule(mocks);

  Future<void> dispose() => mocks.dispose();

  Future<void> pumpStart(WidgetTester tester) =>
      pumpAuth(tester, StartScreen(router: startRouter, module: module));

  Future<void> pumpDisclaimer(
    WidgetTester tester, {
    Brightness brightness = Brightness.light,
    double textScale = 1,
    Size surfaceSize = authSurfaceSize,
  }) => pumpAuth(
    tester,
    DisclaimerScreen(router: disclaimerRouter, module: module),
    brightness: brightness,
    textScale: textScale,
    surfaceSize: surfaceSize,
  );

  Future<void> pumpLogin(
    WidgetTester tester, {
    Brightness brightness = Brightness.light,
    double textScale = 1,
    Size surfaceSize = authSurfaceSize,
    String? initialEmail,
    bool isSessionExpired = false,
  }) => pumpAuth(
    tester,
    LoginScreen(
      router: loginRouter,
      initialEmail: initialEmail,
      isSessionExpired: isSessionExpired,
      module: module,
    ),
    brightness: brightness,
    textScale: textScale,
    surfaceSize: surfaceSize,
  );

  Future<void> pumpRegister(
    WidgetTester tester, {
    Brightness brightness = Brightness.light,
    double textScale = 1,
    Size surfaceSize = authSurfaceSize,
  }) => pumpAuth(
    tester,
    RegisterScreen(router: registerRouter, module: module),
    brightness: brightness,
    textScale: textScale,
    surfaceSize: surfaceSize,
  );

  Future<void> pumpVerifyEmail(
    WidgetTester tester, {
    VerifyEmailArgs? args,
    Brightness brightness = Brightness.light,
    double textScale = 1,
    Size surfaceSize = authSurfaceSize,
  }) => pumpAuth(
    tester,
    VerifyEmailScreen(
      args: args ?? testVerifyArgs,
      router: verifyRouter,
      module: module,
    ),
    brightness: brightness,
    textScale: textScale,
    surfaceSize: surfaceSize,
  );

  Future<void> pumpAccountCreated(
    WidgetTester tester, {
    Brightness brightness = Brightness.light,
    double textScale = 1,
    Size surfaceSize = authSurfaceSize,
  }) => pumpAuth(
    tester,
    AccountCreatedScreen(router: createdRouter),
    brightness: brightness,
    textScale: textScale,
    surfaceSize: surfaceSize,
  );

  Future<void> pumpPasswordReset(
    WidgetTester tester, {
    String email = 'm.ivanova@mail.ru',
    Brightness brightness = Brightness.light,
    double textScale = 1,
    Size surfaceSize = authSurfaceSize,
  }) => pumpAuth(
    tester,
    PasswordResetScreen(email: email, router: resetRouter, module: module),
    brightness: brightness,
    textScale: textScale,
    surfaceSize: surfaceSize,
  );
}
