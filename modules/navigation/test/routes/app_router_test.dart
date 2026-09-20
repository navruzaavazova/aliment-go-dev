import 'package:auto_route/auto_route.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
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
      ]);
      expect(router.routes.first.initial, isTrue);
      expect(router.routes.first.name, StartRoute.name);
    });

    test('граф плоский: вложенных флоу и вкладок нет', () {
      // Дип-линки не проектируются, но корни путей заложены: появится флоу —
      // он объявится здесь, а не соберётся из вложенности задним числом.
      expect(
        router.routes.map((route) => route.children),
        everyElement(isNull),
      );
    });

    test('гвард висит только на анкете', () {
      final guarded = <String?, int>{
        for (final route in router.routes) route.name: route.guards.length,
      };

      expect(guarded[IntakeStubRoute.name], 1);
      expect(
        guarded.entries
            .where((entry) => entry.key != IntakeStubRoute.name)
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

    testWidgets('согласие принято — список дел, и вход не спрашивается', (
      tester,
    ) async {
      // D43: гость и вошедший идут одним путём, сессию старт не читает.
      stubSession(tokensService, isLive: false);

      final router = await pumpNavigation(tester);
      await tester.pumpAndSettle();
      await acceptDisclaimer(tester);

      expect(stackOf(router), <String?>[CasesStubRoute.name]);
      verifyNever(tokensService.hasLiveSession);
    });
  });
}
