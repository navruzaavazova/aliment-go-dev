import 'package:auto_route/auto_route.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:navigation/guards/auth_guard.dart';
import 'package:navigation/routes/app_router.dart';

import '../support/pump_navigation.dart';

class _MockResolver extends Mock implements NavigationResolver {}

class _MockStackRouter extends Mock implements StackRouter {}

class _FakeRouteData extends Fake implements RouteData<Object?> {
  _FakeRouteData(this.name);

  @override
  final String name;
}

void main() {
  late MockTokensService tokensService;
  late _MockResolver resolver;
  late _MockStackRouter router;
  late AuthGuard guard;

  setUpAll(() => registerFallbackValue(const LoginRoute()));

  setUp(() {
    tokensService = MockTokensService();
    resolver = _MockResolver();
    router = _MockStackRouter();
    guard = AuthGuard(tokensService: tokensService);

    when(() => router.push(any())).thenAnswer((_) async => null);
    when(() => router.stackData).thenReturn(const <RouteData<Object?>>[]);
  });

  group('AuthGuard', () {
    test('живая сессия — пропускает дальше', () async {
      stubSession(tokensService, isLive: true);

      await guard.onNavigation(resolver, router);

      verify(resolver.next).called(1);
      verifyNever(() => router.push(any()));
    });

    test('сессии нет — поверх встаёт вход, переход отменён', () async {
      stubSession(tokensService, isLive: false);

      await guard.onNavigation(resolver, router);

      final pushed = verify(() => router.push(captureAny())).captured.single;
      expect(pushed, isA<LoginRoute>());
      // `next(false)`: защищённый роут в стек не встаёт, «назад» с входа
      // возвращает туда, откуда пришли.
      verify(() => resolver.next(false)).called(1);
    });

    test('вход уже в стеке — второй не кладём', () async {
      // Кнопки кита дебаунса не имеют: два быстрых тапа доходят до гварда
      // дважды, и без этой проверки «назад» пришлось бы жать два раза.
      stubSession(tokensService, isLive: false);
      when(() => router.stackData)
          .thenReturn(<RouteData<Object?>>[_FakeRouteData(LoginRoute.name)]);

      await guard.onNavigation(resolver, router);

      verifyNever(() => router.push(any()));
      verify(() => resolver.next(false)).called(1);
    });

    test(
      'проверку не дублирует: спрашивает сервис, а не читает пару сам',
      () async {
        stubSession(tokensService, isLive: true);

        await guard.onNavigation(resolver, router);

        // Таймаут, обработка сбоя хранилища и лог живут в `TokensService`:
        // у старта и гварда политика одна.
        verify(tokensService.hasLiveSession).called(1);
        verifyNever(tokensService.getAuthToken);
      },
    );
  });
}
