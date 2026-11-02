import 'dart:async';

import 'package:auth/auth.dart';
import 'package:auto_route/auto_route.dart';
import 'package:common_base/di.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intake/intake.dart';
import 'package:navigation/router_impls/account_created_router_impl.dart';
import 'package:navigation/router_impls/login_router_impl.dart';
import 'package:navigation/router_impls/password_reset_router_impl.dart';
import 'package:navigation/router_impls/privacy_policy_router_impl.dart';
import 'package:navigation/router_impls/register_router_impl.dart';
import 'package:navigation/router_impls/verify_email_router_impl.dart';
import 'package:navigation/routes/app_router.dart';
import 'package:navigation/services/session_expired_handler.dart';
import 'package:situation/situation.dart';
import 'package:tokens/tokens.dart';
import 'package:ui_kit/ui_kit.dart';

import '../support/pump_navigation.dart';

void main() {
  late MockTokensService tokensService;

  setUp(() async {
    tokensService = MockTokensService();
    await setUpNavigationDi(tokensService);
  });

  /// Контекст смонтированного экрана: роутер-имплы ходят через него,
  /// как из настоящего экрана.
  BuildContext contextOf<T extends Widget>(WidgetTester tester) =>
      tester.element(find.byType(T));

  SessionExpiredHandler handler(AppRouter router) => SessionExpiredHandler(
    router: () => router,
    accounts: GetIt.instance<SessionAccountService>(),
    immediate: const [],
    logger: MockLogger(),
  );

  group('Гость и гвард (D51)', () {
    testWidgets('гость открывает анкету без входа', (tester) async {
      stubSession(tokensService, isLive: false);

      final router = await pumpToCases(tester);
      await tester.tap(find.text('Завести первое дело'));
      await tester.pumpAndSettle();

      expect(stackOf(router), <String?>[CasesRoute.name, IntakeFlowRoute.name]);
      expect(intakeStepOf(tester), IntakeStep.status);
    });

    testWidgets('ход без сессии — гвард разворачивает на вход', (tester) async {
      stubSession(tokensService, isLive: false);

      final router = await pumpToCases(tester);
      unawaited(router.push(TurnRoute(caseId: 'case-1', turnId: 't-1')));
      await tester.pumpAndSettle();

      // Ход в стек не встал: гвард отменил переход и поднял вход.
      expect(find.byType(LoginScreen), findsOneWidget);
      expect(stackOf(router), <String?>[CasesRoute.name, LoginRoute.name]);
    });

    testWidgets('S2 гостю — «У меня уже есть аккаунт» ведёт на вход', (
      tester,
    ) async {
      stubSession(tokensService, isLive: false);

      final router = await pumpToCases(tester);
      await openLoginFromCases(tester);

      expect(stackOf(router), <String?>[CasesRoute.name, LoginRoute.name]);
      expect((router.current.args! as LoginRouteArgs).exit, AuthExit.home);
    });

    testWidgets('S2 вошедшему — без «У меня уже есть аккаунт»', (tester) async {
      stubSession(tokensService, isLive: true);

      await pumpToCases(tester);

      expect(find.text('Завести первое дело'), findsOneWidget);
      expect(find.text('У меня уже есть аккаунт'), findsNothing);
    });

    testWidgets('«назад» с входа возвращает гостя на список дел', (
      tester,
    ) async {
      stubSession(tokensService, isLive: false);

      final router = await pumpToCases(tester);
      await openLoginFromCases(tester);

      final context = contextOf<LoginScreen>(tester);
      expect(const LoginRouterImpl().canGoBack(context), isTrue);

      const LoginRouterImpl().goBack(context);
      await tester.pumpAndSettle();

      expect(stackOf(router), <String?>[CasesRoute.name]);
    });

    testWidgets('вход удался — стек гостя схлопывается', (tester) async {
      stubSession(tokensService, isLive: false);

      final router = await pumpToCases(tester);
      await openLoginFromCases(tester);

      const LoginRouterImpl().goToHome(
        contextOf<LoginScreen>(tester),
        resumesSession: false,
      );
      await tester.pumpAndSettle();

      expect(stackOf(router), <String?>[CasesRoute.name]);
    });
  });

  group('Возврат со стены аккаунта (D51)', () {
    /// S5 после анкеты поверх списка дел и вход/регистрация поверх неё —
    /// так их открывает стена.
    Future<AppRouter> pumpWall(WidgetTester tester, PageRouteInfo auth) async {
      stubSession(tokensService, isLive: false);
      final router = await pumpToCases(tester);
      unawaited(
        router.push(SituationRoute(args: const SituationArgs.pending())),
      );
      await tester.pumpAndSettle();
      unawaited(router.push(auth));
      await tester.pumpAndSettle();

      return router;
    }

    const back = AuthExit.back;
    const wallStack = <String?>[CasesRoute.name, SituationRoute.name];

    final VerifyEmailArgs args = VerifyEmailArgs(
      email: Email.tryParse('user@mail.ru')!,
      resendAfter: const Duration(seconds: 42),
    );

    testWidgets('вход — снова S5', (tester) async {
      final router = await pumpWall(tester, LoginRoute(exit: back));

      const LoginRouterImpl(exit: back)
          .goToHome(contextOf<LoginScreen>(tester), resumesSession: false);
      await tester.pumpAndSettle();

      expect(stackOf(router), wallStack);
    });

    testWidgets('S1.2 → S1.3 → код — S5, S1.4 пропущена', (tester) async {
      final router = await pumpWall(tester, RegisterRoute(exit: back));

      const RegisterRouterImpl(exit: back)
          .goToVerifyEmail(contextOf<RegisterScreen>(tester), args);
      await tester.pumpAndSettle();
      expect(
        (router.current.args! as VerifyEmailRouteArgs).exit,
        AuthExit.back,
      );

      const VerifyEmailRouterImpl(exit: back)
          .goToAccountCreated(contextOf<VerifyEmailScreen>(tester));
      await tester.pumpAndSettle();

      expect(stackOf(router), wallStack);
      expect(find.byType(AccountCreatedScreen), findsNothing);
    });

    testWidgets('S1.1 → «Создать аккаунт» — регистрация с той же целью', (
      tester,
    ) async {
      final router = await pumpWall(tester, LoginRoute(exit: back));

      const LoginRouterImpl(exit: back)
          .goToRegister(contextOf<LoginScreen>(tester));
      await tester.pumpAndSettle();

      expect((router.current.args! as RegisterRouteArgs).exit, AuthExit.back);
    });

    testWidgets('S1.2 со стены — «Войти» открывает вход с той же целью', (
      tester,
    ) async {
      final router = await pumpWall(tester, RegisterRoute(exit: back));

      const RegisterRouterImpl(exit: back)
          .goToLogin(contextOf<RegisterScreen>(tester));
      await tester.pumpAndSettle();

      expect(stackOf(router), <String?>[...wallStack, LoginRoute.name]);
      expect((router.current.args! as LoginRouteArgs).exit, AuthExit.back);
    });

    testWidgets('S1.2 со стены — «назад» на S5', (tester) async {
      final router = await pumpWall(tester, RegisterRoute(exit: back));

      const RegisterRouterImpl(exit: back)
          .close(contextOf<RegisterScreen>(tester));
      await tester.pumpAndSettle();

      expect(stackOf(router), wallStack);
    });

    testWidgets('S1.1 → S1.2 → «Войти» — обратно на тот же вход', (
      tester,
    ) async {
      final router = await pumpWall(tester, LoginRoute(exit: back));
      const LoginRouterImpl(exit: back)
          .goToRegister(contextOf<LoginScreen>(tester));
      await tester.pumpAndSettle();

      const RegisterRouterImpl(exit: back)
          .goToLogin(contextOf<RegisterScreen>(tester));
      await tester.pumpAndSettle();

      expect(stackOf(router), <String?>[...wallStack, LoginRoute.name]);
    });

    testWidgets('S5 в стеке нет — после входа список дел', (tester) async {
      stubSession(tokensService, isLive: false);
      final router = await pumpToCases(tester);
      unawaited(router.push(LoginRoute(exit: back)));
      await tester.pumpAndSettle();

      const LoginRouterImpl(exit: back)
          .goToHome(contextOf<LoginScreen>(tester), resumesSession: false);
      await tester.pumpAndSettle();

      expect(stackOf(router), <String?>[CasesRoute.name]);
    });
  });

  group('Регистрация', () {
    final VerifyEmailArgs args = VerifyEmailArgs(
      email: Email.tryParse('user@mail.ru')!,
      resendAfter: const Duration(seconds: 42),
    );

    testWidgets('S1.1 → S1.2 → S1.3 → S1.4 → анкета с шага статуса', (
      tester,
    ) async {
      // Гость пошёл во вход с S2 — дальше регистрация.
      stubSession(tokensService, isLive: false);

      final router = await pumpToCases(tester);
      await openLoginFromCases(tester);

      const LoginRouterImpl().goToRegister(contextOf<LoginScreen>(tester));
      await tester.pumpAndSettle();
      expect(stackOf(router), <String?>[
        CasesRoute.name,
        LoginRoute.name,
        RegisterRoute.name,
      ]);

      const RegisterRouterImpl().goToVerifyEmail(
        contextOf<RegisterScreen>(tester),
        args,
      );
      await tester.pumpAndSettle();
      // «Назад» с кода возвращает на регистрацию с полями (SPEC §2).
      expect(stackOf(router), <String?>[
        CasesRoute.name,
        LoginRoute.name,
        RegisterRoute.name,
        VerifyEmailRoute.name,
      ]);

      const VerifyEmailRouterImpl().goToAccountCreated(
        contextOf<VerifyEmailScreen>(tester),
      );
      await tester.pumpAndSettle();
      // Точка невозврата: ни регистрации, ни кода под S1.4 не осталось.
      expect(stackOf(router), <String?>[
        LoginRoute.name,
        AccountCreatedRoute.name,
      ]);

      stubSession(tokensService, isLive: true);
      const AccountCreatedRouterImpl().goToIntake(
        contextOf<AccountCreatedScreen>(tester),
      );
      await tester.pumpAndSettle();
      expect(stackOf(router), <String?>[CasesRoute.name, IntakeFlowRoute.name]);
      // Черновика нет — анкета открылась на первом шаге.
      expect(intakeStepOf(tester), IntakeStep.status);
    });

    testWidgets('«Назад» с S1.3 возвращает на регистрацию', (tester) async {
      stubSession(tokensService, isLive: false);

      final router = await pumpToCases(tester);
      await openLoginFromCases(tester);

      const LoginRouterImpl().goToRegister(contextOf<LoginScreen>(tester));
      await tester.pumpAndSettle();
      const RegisterRouterImpl().goToVerifyEmail(
        contextOf<RegisterScreen>(tester),
        args,
      );
      await tester.pumpAndSettle();

      const VerifyEmailRouterImpl().close(contextOf<VerifyEmailScreen>(tester));
      await tester.pumpAndSettle();

      expect(find.byType(RegisterScreen), findsOneWidget);
      expect(stackOf(router), <String?>[
        CasesRoute.name,
        LoginRoute.name,
        RegisterRoute.name,
      ]);
    });
  });

  group('Политика (D71)', () {
    testWidgets('S1.2 → политика → «назад»: отметка согласия цела', (
      tester,
    ) async {
      stubSession(tokensService, isLive: false);

      final router = await pumpToCases(tester);
      await openLoginFromCases(tester);
      const LoginRouterImpl().goToRegister(contextOf<LoginScreen>(tester));
      await tester.pumpAndSettle();

      await tester.tap(find.byType(AppCheckbox));
      await tester.pumpAndSettle();
      const RegisterRouterImpl().openPrivacyPolicy(
        contextOf<RegisterScreen>(tester),
      );
      await tester.pumpAndSettle();
      expect(stackOf(router).last, PrivacyPolicyRoute.name);

      const PrivacyPolicyRouterImpl().back(
        contextOf<PrivacyPolicyScreen>(tester),
      );
      await tester.pumpAndSettle();

      expect(stackOf(router).last, RegisterRoute.name);
      expect(
        tester.widget<ChecklistRow>(find.byType(ChecklistRow)).checked,
        isTrue,
      );
    });
  });

  group('Восстановление пароля', () {
    testWidgets('S1.5 открывается поверх входа и закрывается на вход', (
      tester,
    ) async {
      stubSession(tokensService, isLive: false);

      final router = await pumpToCases(tester);
      await openLoginFromCases(tester);

      const LoginRouterImpl().goToPasswordReset(
        contextOf<LoginScreen>(tester),
        email: 'user@mail.ru',
      );
      await tester.pumpAndSettle();
      expect(stackOf(router), <String?>[
        CasesRoute.name,
        LoginRoute.name,
        PasswordResetRoute.name,
      ]);

      // Диалог ждёт нажатия, поэтому не `await` на вызове: сначала
      // поднимаем его, жмём единственную кнопку, потом забираем результат.
      final sent = const PasswordResetRouterImpl().showLinkSent(
        contextOf<PasswordResetScreen>(tester),
        email: 'user@mail.ru',
      );
      await tester.pumpAndSettle();
      expect(find.text('Перейти ко входу'), findsOneWidget);

      await tester.tap(find.text('Перейти ко входу'));
      await tester.pumpAndSettle();
      await sent;

      // Диалог закрыт, S1.5 снят: выход у «Ссылка отправлена» один.
      expect(stackOf(router), <String?>[CasesRoute.name, LoginRoute.name]);
    });
  });

  group('Истёкшая сессия (D70)', () {
    /// Человек вошёл как Анна и открыл анкету, затем refresh умер.
    Future<AppRouter> expireOnIntake(WidgetTester tester) async {
      stubSession(tokensService, isLive: true);
      await GetIt.instance<SessionAccountService>().settle('anna@mail.ru');

      final router = await pumpToCases(tester);
      await tester.tap(find.text('Завести первое дело'));
      await tester.pumpAndSettle();

      await handler(router).onSessionExpired();
      await tester.pumpAndSettle();

      return router;
    }

    LoginRouter loginRouterOf(WidgetTester tester) =>
        tester.widget<LoginScreen>(find.byType(LoginScreen)).router;

    testWidgets('где бы ни был — вход с почтой и тостом, стек — один вход', (
      tester,
    ) async {
      final router = await expireOnIntake(tester);

      expect(stackOf(router), <String?>[LoginRoute.name]);
      expect(find.text('anna@mail.ru'), findsOneWidget);
      expect(find.text('Сеанс закончился. Войдите ещё раз'), findsOneWidget);
      // Назад в закрытую сессию — нельзя.
      expect(router.canPop(), isFalse);
    });

    testWidgets('тот же человек — обратно на экран, где был', (tester) async {
      final router = await expireOnIntake(tester);

      loginRouterOf(tester)
          .goToHome(contextOf<LoginScreen>(tester), resumesSession: true);
      await tester.pumpAndSettle();

      expect(stackOf(router), <String?>[CasesRoute.name, IntakeFlowRoute.name]);
    });

    testWidgets('другой аккаунт или сутки — на список дел', (tester) async {
      final router = await expireOnIntake(tester);

      loginRouterOf(tester)
          .goToHome(contextOf<LoginScreen>(tester), resumesSession: false);
      await tester.pumpAndSettle();

      expect(stackOf(router), <String?>[CasesRoute.name]);
    });

    testWidgets('второй 401 подряд запомненный стек не затирает', (
      tester,
    ) async {
      final router = await expireOnIntake(tester);

      await handler(router).onSessionExpired();
      await tester.pumpAndSettle();
      loginRouterOf(tester)
          .goToHome(contextOf<LoginScreen>(tester), resumesSession: true);
      await tester.pumpAndSettle();

      expect(stackOf(router), <String?>[CasesRoute.name, IntakeFlowRoute.name]);
    });

    testWidgets('процесс перезапустился — старт ведёт на вход, не гостем', (
      tester,
    ) async {
      stubSession(tokensService, isLive: false);
      final accounts = GetIt.instance<SessionAccountService>();
      await accounts.settle('anna@mail.ru');
      await accounts.markExpired();

      final router = await pumpToCases(tester);

      expect(stackOf(router), <String?>[LoginRoute.name]);
      expect(find.text('anna@mail.ru'), findsOneWidget);
    });
  });
}
