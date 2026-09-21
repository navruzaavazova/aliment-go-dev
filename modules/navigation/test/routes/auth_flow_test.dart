import 'package:auth/auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigation/router_impls/account_created_router_impl.dart';
import 'package:navigation/router_impls/login_router_impl.dart';
import 'package:navigation/router_impls/password_reset_router_impl.dart';
import 'package:navigation/router_impls/register_router_impl.dart';
import 'package:navigation/router_impls/verify_email_router_impl.dart';
import 'package:navigation/routes/app_router.dart';
import 'package:navigation/services/session_expired_handler.dart';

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

  /// Путь до списка дел: старт → S0 → согласие → S2.
  Future<AppRouter> pumpToCases(WidgetTester tester) async {
    final router = await pumpNavigation(tester);
    // Старт дочитал согласие и ушёл на S0.
    await tester.pumpAndSettle();
    await acceptDisclaimer(tester);

    return router;
  }

  group('Гость и гвард', () {
    testWidgets('«Заполнить анкету» без сессии разворачивает на вход', (
      tester,
    ) async {
      stubSession(tokensService, isLive: false);

      final router = await pumpToCases(tester);

      await tester.tap(find.text('Заполнить анкету'));
      await tester.pumpAndSettle();

      // Анкета в стек не встала: гвард отменил переход и поднял вход.
      expect(find.byType(LoginScreen), findsOneWidget);
      expect(stackOf(router), <String?>[CasesStubRoute.name, LoginRoute.name]);
    });

    testWidgets('два быстрых тапа кладут один вход, а не два', (tester) async {
      stubSession(tokensService, isLive: false);

      final router = await pumpToCases(tester);

      // Без `pumpAndSettle` между тапами: кнопка кита дебаунса не имеет,
      // и оба нажатия доходят до гварда.
      await tester.tap(find.text('Заполнить анкету'));
      await tester.tap(find.text('Заполнить анкету'));
      await tester.pumpAndSettle();

      expect(stackOf(router), <String?>[CasesStubRoute.name, LoginRoute.name]);
    });

    testWidgets('с живой сессией гвард пропускает на анкету, на S4.1', (
      tester,
    ) async {
      stubSession(tokensService, isLive: true);

      final router = await pumpToCases(tester);

      await tester.tap(find.text('Заполнить анкету'));
      await tester.pumpAndSettle();

      expect(stackOf(router), <String?>[
        CasesStubRoute.name,
        IntakeFlowRoute.name,
      ]);
      // Черновика нет — анкета открылась на первом шаге.
      expect(intakeStackOf(router), <String?>[IntakePartiesRoute.name]);
    });

    testWidgets('«назад» с входа возвращает гостя на список дел', (
      tester,
    ) async {
      stubSession(tokensService, isLive: false);

      final router = await pumpToCases(tester);
      await tester.tap(find.text('Заполнить анкету'));
      await tester.pumpAndSettle();

      final context = contextOf<LoginScreen>(tester);
      expect(const LoginRouterImpl().canGoBack(context), isTrue);

      const LoginRouterImpl().goBack(context);
      await tester.pumpAndSettle();

      expect(stackOf(router), <String?>[CasesStubRoute.name]);
    });

    testWidgets('вход удался — стек гостя схлопывается', (tester) async {
      stubSession(tokensService, isLive: false);

      final router = await pumpToCases(tester);
      await tester.tap(find.text('Заполнить анкету'));
      await tester.pumpAndSettle();

      const LoginRouterImpl().goToHome(contextOf<LoginScreen>(tester));
      await tester.pumpAndSettle();

      expect(stackOf(router), <String?>[CasesStubRoute.name]);
    });
  });

  group('Регистрация', () {
    final VerifyEmailArgs args = VerifyEmailArgs(
      email: Email.tryParse('user@mail.ru')!,
      resendAfter: const Duration(seconds: 42),
    );

    testWidgets('S1.1 → S1.2 → S1.3 → S1.4 → S4.1', (tester) async {
      // Гость упёрся в анкету и оказался на входе — дальше регистрация.
      stubSession(tokensService, isLive: false);

      final router = await pumpToCases(tester);
      await tester.tap(find.text('Заполнить анкету'));
      await tester.pumpAndSettle();

      const LoginRouterImpl().goToRegister(contextOf<LoginScreen>(tester));
      await tester.pumpAndSettle();
      expect(stackOf(router), <String?>[
        CasesStubRoute.name,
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
        CasesStubRoute.name,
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

      // После подтверждения почты сессия жива — гвард пропускает.
      stubSession(tokensService, isLive: true);
      const AccountCreatedRouterImpl().goToIntake(
        contextOf<AccountCreatedScreen>(tester),
      );
      await tester.pumpAndSettle();
      expect(stackOf(router), <String?>[
        CasesStubRoute.name,
        IntakeFlowRoute.name,
      ]);
      // Черновика нет — анкета открылась на первом шаге.
      expect(intakeStackOf(router), <String?>[IntakePartiesRoute.name]);
    });

    testWidgets('«Назад» с S1.3 возвращает на регистрацию', (tester) async {
      stubSession(tokensService, isLive: false);

      final router = await pumpToCases(tester);
      await tester.tap(find.text('Заполнить анкету'));
      await tester.pumpAndSettle();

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
        CasesStubRoute.name,
        LoginRoute.name,
        RegisterRoute.name,
      ]);
    });
  });

  group('Восстановление пароля', () {
    testWidgets('S1.5 открывается поверх входа и закрывается на вход', (
      tester,
    ) async {
      stubSession(tokensService, isLive: false);

      final router = await pumpToCases(tester);
      await tester.tap(find.text('Заполнить анкету'));
      await tester.pumpAndSettle();

      const LoginRouterImpl().goToPasswordReset(
        contextOf<LoginScreen>(tester),
        email: 'user@mail.ru',
      );
      await tester.pumpAndSettle();
      expect(stackOf(router), <String?>[
        CasesStubRoute.name,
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
      expect(stackOf(router), <String?>[CasesStubRoute.name, LoginRoute.name]);
    });
  });

  group('Истёкшая сессия', () {
    testWidgets('где бы ни был — стек собирается заново со входа', (
      tester,
    ) async {
      stubSession(tokensService, isLive: true);

      final router = await pumpToCases(tester);
      await tester.tap(find.text('Заполнить анкету'));
      await tester.pumpAndSettle();

      await SessionExpiredHandler(
        router: () => router,
        localData: const [],
        logger: MockLogger(),
      ).onSessionExpired();
      await tester.pumpAndSettle();

      expect(find.byType(LoginScreen), findsOneWidget);
      expect(stackOf(router), <String?>[LoginRoute.name]);
    });
  });
}
