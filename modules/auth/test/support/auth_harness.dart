import 'package:auth/auth.dart';
import 'package:common_base/di.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'auth_mocks.dart';
import 'auth_test_module.dart';
import 'fake_routers.dart';
import 'pump_auth.dart';

/// Всё, что нужно виджет-тесту экрана входа: моки, роутеры, DI-модуль
/// и готовые пампы экранов.
///
/// Один экземпляр на тест: `setUp(() async => harness = await AuthHarness.setUp())`.
class AuthHarness {
  AuthHarness._() {
    when(mocks.links.openPrivacyPolicy).thenAnswer((_) async {});
  }

  /// Сброс DI — асинхронный: не дождаться его значит получить сброс
  /// посреди теста, когда скоуп экрана уже поднят.
  static Future<AuthHarness> setUp() async {
    await GetIt.instance.reset();
    BaseDiModule.resetLaunchedScopes();

    return AuthHarness._();
  }

  final AuthMocks mocks = AuthMocks();

  final FakeStartRouter startRouter = FakeStartRouter();
  final FakeDisclaimerRouter disclaimerRouter = FakeDisclaimerRouter();
  final FakeLoginRouter loginRouter = FakeLoginRouter();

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
  }) => pumpAuth(
    tester,
    LoginScreen(router: loginRouter, module: module),
    brightness: brightness,
    textScale: textScale,
    surfaceSize: surfaceSize,
  );
}
