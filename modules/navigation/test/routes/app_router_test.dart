import 'package:auth/auth.dart';
import 'package:auto_route/auto_route.dart';
import 'package:common_base/localization.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intake/intake.dart';
import 'package:navigation/guards/auth_guard.dart';
import 'package:navigation/routes/app_router.dart';

import '../support/pump_navigation.dart';

void main() {
  late MockTokensService tokensService;
  late AppRouter router;

  setUp(() {
    tokensService = MockTokensService();
    router = AppRouter(authGuard: AuthGuard(tokensService: tokensService));
  });

  group('Граф маршрутов', () {
    test('стартовый роут — невидимый старт, пути на месте', () {
      expect(router.routes.map((route) => route.path), <String>[
        '/',
        '/disclaimer',
        '/auth/login',
        '/auth/register',
        '/auth/verify',
        '/auth/created',
        '/auth/reset',
        '/policy',
        '/profile',
        '/profile/delete',
        '/cases',
        '/intake',
        '/intake/region',
        '/intake/submission/document',
        '/intake/submission',
        '/situation',
        '/turn',
        '/case',
        '/questions',
        '/plan',
        '/plan/block',
        '/case/history',
        '/plan/archive',
        '/document',
        '/submissions',
      ]);
      expect(router.routes.first.initial, isTrue);
      expect(router.routes.first.name, StartRoute.name);
    });

    test('граф плоский: анкета — один роут без детей (D55)', () {
      expect(router.routes.where((route) => route.children != null), isEmpty);
    });

    test('гвард — на ходе и экранах после него: анкета, ситуация и профиль открыты гостю (D51, D71)', () {
      final guarded = <String?, int>{
        for (final route in router.routes) route.name: route.guards.length,
      };
      // Серверные данные: ход и то, что после него, — гостю не показываем.
      const protected = <String>[
        TurnRoute.name,
        CaseHubRoute.name,
        QuestionsRoute.name,
        PlanRoute.name,
        // S7 вопросов блока поверх S8 (AG-0037).
        BlockQuestionsRoute.name,
        // S10 и S8 в архиве (AG-0033).
        CaseHistoryRoute.name,
        PlanArchiveRoute.name,
        DocumentRoute.name,
        MySubmissionsRoute.name,
        // Шаг 2 удаления аккаунта; сам профиль S11 открыт гостю (D71).
        DeleteAccountRoute.name,
      ];

      for (final name in protected) {
        expect(guarded[name], 1, reason: name);
      }
      expect(
        guarded.entries
            .where((entry) => !protected.contains(entry.key))
            .map((entry) => entry.value),
        everyElement(0),
      );
    });

    test('экраны входа лежат под общим корнем /auth', () {
      final authRoutes = <String>[
        LoginRoute.name,
        RegisterRoute.name,
        VerifyEmailRoute.name,
        AccountCreatedRoute.name,
        PasswordResetRoute.name,
      ];

      for (final AutoRoute route in router.routes) {
        if (authRoutes.contains(route.name)) {
          expect(route.path, startsWith('/auth/'));
        }
      }
    });
  });

  group('Старт приложения', () {
    setUp(() async => setUpNavigationDi(tokensService));

    testWidgets('согласия нет — уходим на дисклеймер', (tester) async {
      stubSession(tokensService, isLive: false);

      final router = await pumpNavigation(tester);
      await tester.pumpAndSettle();

      expect(stackOf(router), <String?>[DisclaimerRoute.name]);
    });

    testWidgets('первое согласие — сразу анкета, под ней список дел (D51)', (
      tester,
    ) async {
      stubSession(tokensService, isLive: false);

      final router = await pumpNavigation(tester);
      await tester.pumpAndSettle();
      await acceptDisclaimer(tester);

      expect(stackOf(router), <String?>[CasesRoute.name, IntakeFlowRoute.name]);
      expect(intakeStepOf(tester), IntakeStep.status);
    });

    testWidgets('повторный запуск — список дел, вход не спрашивается', (
      tester,
    ) async {
      stubSession(tokensService, isLive: false);

      final router = await pumpToCases(tester);

      expect(stackOf(router), <String?>[CasesRoute.name]);
    });

    testWidgets('новая версия текста S0 — после согласия список дел', (
      tester,
    ) async {
      stubSession(tokensService, isLive: false);
      await seedConsent(version: 0);

      final router = await pumpNavigation(tester);
      await tester.pumpAndSettle();
      expect(stackOf(router), <String?>[DisclaimerRoute.name]);
      await acceptDisclaimer(tester);

      expect(stackOf(router), <String?>[CasesRoute.name]);
    });

    testWidgets('S0 «У меня уже есть аккаунт» — вход над списком дел', (
      tester,
    ) async {
      stubSession(tokensService, isLive: false);

      final router = await pumpNavigation(tester);
      await tester.pumpAndSettle();
      final locale = AppLocalizations.of(
        tester.element(find.byType(DisclaimerScreen)),
      );
      await tester.tap(find.text(locale.authDisclaimerCheckLawyer));
      await tester.tap(find.text(locale.authDisclaimerCheckAdult));
      await tester.pump();
      await tester.tap(find.text(locale.commonHaveAccount));
      await tester.pumpAndSettle();

      expect(stackOf(router), <String?>[CasesRoute.name, LoginRoute.name]);
      expect((router.current.args! as LoginRouteArgs).exit, AuthExit.home);
    });
  });
}
