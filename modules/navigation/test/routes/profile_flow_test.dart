import 'dart:async';

import 'package:auth/auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigation/router_impls/delete_account_router_impl.dart';
import 'package:navigation/router_impls/login_router_impl.dart';
import 'package:navigation/router_impls/password_reset_router_impl.dart';
import 'package:navigation/router_impls/profile_router_impl.dart';
import 'package:navigation/router_impls/verify_email_router_impl.dart';
import 'package:navigation/routes/app_router.dart';
import 'package:profile/profile.dart';

import '../support/pump_navigation.dart';

/// Профиль S11 в графе (D71): открыт гостю, гвард — на шаге 2 удаления,
/// возврат на S11 после входа, выход и удаление собирают стек заново.
void main() {
  late MockTokensService tokensService;

  setUp(() async {
    tokensService = MockTokensService();
    await setUpNavigationDi(tokensService);
  });

  BuildContext contextOf<T extends Widget>(WidgetTester tester) =>
      tester.element(find.byType(T));

  Future<AppRouter> openProfile(WidgetTester tester) async {
    final router = await pumpToCases(tester);
    // Аватар в шапке S2 — единственный вход в профиль.
    await tester.tap(find.bySemanticsLabel('Профиль'));
    await tester.pumpAndSettle();

    return router;
  }

  testWidgets('гость открывает профиль без входа — S11-guest', (tester) async {
    stubSession(tokensService, isLive: false);

    final router = await openProfile(tester);

    expect(stackOf(router), <String?>[CasesRoute.name, ProfileRoute.name]);
    expect(find.text('Вы вошли как гость'), findsOneWidget);
  });

  testWidgets('шаг 2 удаления без сессии — гвард ведёт на вход', (
    tester,
  ) async {
    stubSession(tokensService, isLive: false);

    final router = await openProfile(tester);
    const ProfileRouterImpl().openDeleteConfirm(
      contextOf<ProfileScreen>(tester),
      email: 'a@mail.ru',
    );
    await tester.pumpAndSettle();

    expect(stackOf(router), <String?>[
      CasesRoute.name,
      ProfileRoute.name,
      LoginRoute.name,
    ]);
  });

  testWidgets('гость вошёл с S11 — снова S11', (tester) async {
    stubSession(tokensService, isLive: false);

    final router = await openProfile(tester);
    const ProfileRouterImpl().openLogin(contextOf<ProfileScreen>(tester));
    await tester.pumpAndSettle();
    expect((router.current.args! as LoginRouteArgs).exit, AuthExit.profile);

    stubSession(tokensService, isLive: true);
    const LoginRouterImpl(exit: AuthExit.profile)
        .goToHome(contextOf<LoginScreen>(tester), resumesSession: false);
    await tester.pumpAndSettle();

    expect(stackOf(router), <String?>[CasesRoute.name, ProfileRoute.name]);
  });

  testWidgets('регистрация с S11 — код верен, S1.4 пропущена, снова S11', (
    tester,
  ) async {
    stubSession(tokensService, isLive: false);

    final router = await openProfile(tester);
    const ProfileRouterImpl().openRegister(contextOf<ProfileScreen>(tester));
    await tester.pumpAndSettle();
    final args = VerifyEmailArgs(
      email: Email.tryParse('user@mail.ru')!,
      resendAfter: const Duration(seconds: 42),
    );
    await tester.pumpAndSettle();
    expect(stackOf(router).last, RegisterRoute.name);
    expect((router.current.args! as RegisterRouteArgs).exit, AuthExit.profile);

    unawaited(
      router.push(VerifyEmailRoute(args: args, exit: AuthExit.profile)),
    );
    await tester.pumpAndSettle();
    stubSession(tokensService, isLive: true);
    const VerifyEmailRouterImpl(exit: AuthExit.profile)
        .goToAccountCreated(contextOf<VerifyEmailScreen>(tester));
    await tester.pumpAndSettle();

    expect(stackOf(router), <String?>[CasesRoute.name, ProfileRoute.name]);
  });

  testWidgets('«Забыли пароль?» на шаге 2 — S1.5, после письма снова шаг 2', (
    tester,
  ) async {
    stubSession(tokensService, isLive: true);

    final router = await openProfile(tester);
    const ProfileRouterImpl().openDeleteConfirm(
      contextOf<ProfileScreen>(tester),
      email: 'a@mail.ru',
    );
    await tester.pumpAndSettle();
    const DeleteAccountRouterImpl().openPasswordReset(
      contextOf<DeleteAccountScreen>(tester),
      email: 'a@mail.ru',
    );
    await tester.pumpAndSettle();
    expect(stackOf(router).last, PasswordResetRoute.name);

    final sent = const PasswordResetRouterImpl().showLinkSent(
      contextOf<PasswordResetScreen>(tester),
      email: 'a@mail.ru',
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Перейти ко входу'));
    await tester.pumpAndSettle();
    await sent;

    expect(stackOf(router), <String?>[
      CasesRoute.name,
      ProfileRoute.name,
      DeleteAccountRoute.name,
    ]);
  });

  Future<AppRouter> openDeleteStep(WidgetTester tester) async {
    stubSession(tokensService, isLive: true);
    final router = await openProfile(tester);
    const ProfileRouterImpl().openDeleteConfirm(
      contextOf<ProfileScreen>(tester),
      email: 'a@mail.ru',
    );
    await tester.pumpAndSettle();
    expect(stackOf(router).last, DeleteAccountRoute.name);

    return router;
  }

  // У шага 2 `PopScope(canPop: false)`: `maybePop` в роутере спросил бы
  // экран снова — «назад» по кругу (ревью AG-0032).
  testWidgets('крестик на шаге 2 — снова S11', (tester) async {
    final router = await openDeleteStep(tester);

    await tester.tap(find.bySemanticsLabel('Закрыть'));
    await tester.pumpAndSettle();

    expect(stackOf(router), <String?>[CasesRoute.name, ProfileRoute.name]);
  });

  testWidgets('системная «назад» на шаге 2 — снова S11', (tester) async {
    final router = await openDeleteStep(tester);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(stackOf(router), <String?>[CasesRoute.name, ProfileRoute.name]);
  });

  testWidgets('выход — гостевой S2 и вход с почтой', (tester) async {
    stubSession(tokensService, isLive: true);

    final router = await openProfile(tester);
    stubSession(tokensService, isLive: false);
    const ProfileRouterImpl().toLoginAfterLogout(
      contextOf<ProfileScreen>(tester),
      email: 'a@mail.ru',
    );
    await tester.pumpAndSettle();

    expect(stackOf(router), <String?>[CasesRoute.name, LoginRoute.name]);
    expect(find.text('a@mail.ru'), findsOneWidget);
  });

  testWidgets('удалено — гостевой S2 без S0 и тост', (tester) async {
    stubSession(tokensService, isLive: true);

    final router = await openProfile(tester);
    const ProfileRouterImpl().openDeleteConfirm(
      contextOf<ProfileScreen>(tester),
      email: 'a@mail.ru',
    );
    await tester.pumpAndSettle();

    stubSession(tokensService, isLive: false);
    const DeleteAccountRouterImpl().toGuestHomeAfterDelete(
      contextOf<DeleteAccountScreen>(tester),
    );
    await tester.pump();
    await tester.pump();

    expect(stackOf(router), <String?>[CasesRoute.name]);
    expect(find.text('Аккаунт и данные удалены'), findsOneWidget);

    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
  });
}
