import 'package:auth/auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigation/router_impls/login_router_impl.dart';
import 'package:navigation/routes/navigation_motion.dart';

import '../../support/pump_navigation.dart';

void main() {
  late MockTokensService tokensService;

  setUp(() async {
    tokensService = MockTokensService();
    await setUpNavigationDi(tokensService);
    stubSession(tokensService, isLive: false);
  });

  /// Длительность анимации роута, на котором стоит экран.
  Duration? durationOf<T extends Widget>(WidgetTester tester) =>
      ModalRoute.of(tester.element(find.byType(T)))?.transitionDuration;

  group('Переход со старта', () {
    testWidgets('оба экрана в дереве на середине кроссфейда', (tester) async {
      await pumpNavigation(tester, disableAnimations: false);

      // Старт читает согласие — решение приходит микрозадачей, не кадром.
      await tester.pump();
      await tester.pump();
      await tester.pump(NavigationMotion.rootFade ~/ 2);

      // Уходящий старт держится непрозрачным, входящий проявляется поверх:
      // просвета фона Navigator между ними нет.
      expect(find.byType(StartScreen), findsOneWidget);
      expect(find.byType(DisclaimerScreen), findsOneWidget);

      await tester.pumpAndSettle();

      expect(find.byType(StartScreen), findsNothing);
      expect(find.byType(DisclaimerScreen), findsOneWidget);
    });

    testWidgets('кроссфейд — 240 мс', (tester) async {
      await pumpNavigation(tester, disableAnimations: false);
      await tester.pumpAndSettle();

      expect(durationOf<DisclaimerScreen>(tester), NavigationMotion.rootFade);
    });

    testWidgets('при «уменьшить движение» кроссфейд короче', (tester) async {
      await pumpNavigation(tester);
      await tester.pumpAndSettle();

      expect(
        durationOf<DisclaimerScreen>(tester),
        NavigationMotion.rootFadeReduced,
      );
    });
  });

  group('Экран поверх текущего', () {
    testWidgets('регистрация въезжает снизу — 260 мс', (tester) async {
      await pumpNavigation(tester, disableAnimations: false);
      await tester.pumpAndSettle();
      await acceptDisclaimer(tester);
      await tester.tap(find.text('Заполнить анкету'));
      await tester.pumpAndSettle();

      const LoginRouterImpl().goToRegister(
        tester.element(find.byType(LoginScreen)),
      );
      await tester.pumpAndSettle();

      expect(durationOf<RegisterScreen>(tester), NavigationMotion.slideUp);
    });

    testWidgets('при «уменьшить движение» — короткий фейд без слайда', (
      tester,
    ) async {
      await pumpNavigation(tester);
      await tester.pumpAndSettle();
      await acceptDisclaimer(tester);
      await tester.tap(find.text('Заполнить анкету'));
      await tester.pumpAndSettle();

      const LoginRouterImpl().goToRegister(
        tester.element(find.byType(LoginScreen)),
      );
      await tester.pumpAndSettle();

      expect(
        durationOf<RegisterScreen>(tester),
        NavigationMotion.slideUpReduced,
      );
      expect(find.byType(SlideTransition), findsNothing);
    });
  });
}
