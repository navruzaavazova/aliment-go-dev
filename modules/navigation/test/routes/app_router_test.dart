import 'package:auth/auth.dart';
import 'package:auto_route/auto_route.dart';
import 'package:common_base/localization.dart';
import 'package:flutter_test/flutter_test.dart';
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
        '/cases',
        '/intake',
        '/situation',
        '/turn',
        '/case',
        '/questions',
        '/plan',
      ]);
      expect(router.routes.first.initial, isTrue);
      expect(router.routes.first.name, StartRoute.name);
    });

    test('вложенный флоу один — анкета, остальной граф плоский', () {
      final nested = router.routes.where((route) => route.children != null);

      expect(nested.map((route) => route.name), <String?>[
        IntakeFlowRoute.name,
      ]);
    });

    test('шаги анкеты — дети /intake по порядку, без начального', () {
      final intake = router.routes.singleWhere(
        (route) => route.name == IntakeFlowRoute.name,
      );
      final steps = intake.children ?? const <AutoRoute>[];

      expect(steps.map((route) => route.name), <String>[
        IntakePartiesRoute.name,
        IntakeChildrenRoute.name,
        IntakeWritRoute.name,
        IntakeEnforcementRoute.name,
        IntakeSubmissionsRoute.name,
      ]);
      expect(steps.map((route) => route.path), <String>[
        'parties',
        'children',
        'writ',
        'enforcement',
        'submissions',
      ]);
      // Какой шаг открыть, решает корень анкеты по черновику.
      expect(steps.where((route) => route.initial), isEmpty);
    });

    test('гвард — на ходе и экранах после него: анкета и ситуация открыты гостю (D51)', () {
      final guarded = <String?, int>{
        for (final route in router.routes) route.name: route.guards.length,
      };
      // Серверные данные: ход и то, что после него, — гостю не показываем.
      const protected = <String>[
        TurnRoute.name,
        CaseHubStubRoute.name,
        QuestionsStubRoute.name,
        PlanStubRoute.name,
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

      expect(stackOf(router), <String?>[
        CasesStubRoute.name,
        IntakeFlowRoute.name,
      ]);
      expect(intakeStackOf(router), <String?>[IntakePartiesRoute.name]);
    });

    testWidgets('повторный запуск — список дел, вход не спрашивается', (
      tester,
    ) async {
      stubSession(tokensService, isLive: false);

      final router = await pumpToCases(tester);

      expect(stackOf(router), <String?>[CasesStubRoute.name]);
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

      expect(stackOf(router), <String?>[CasesStubRoute.name]);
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

      expect(stackOf(router), <String?>[CasesStubRoute.name, LoginRoute.name]);
      expect((router.current.args! as LoginRouteArgs).exit, AuthExit.home);
    });
  });
}
