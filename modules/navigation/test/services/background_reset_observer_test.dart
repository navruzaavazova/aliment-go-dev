import 'package:auto_route/auto_route.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:navigation/routes/app_router.dart';
import 'package:navigation/services/background_reset_observer.dart';

class _MockRouter extends Mock implements AppRouter {}

class _Clock implements AppClock {
  DateTime moment = DateTime(2026, 10, 20, 12);

  @override
  DateTime now() => moment;
}

void main() {
  late _MockRouter router;
  late _Clock clock;
  late BackgroundResetObserver observer;

  setUpAll(() => registerFallbackValue(<PageRouteInfo>[]));

  setUp(() {
    router = _MockRouter();
    clock = _Clock();
    when(() => router.replaceAll(any())).thenAnswer((_) async {});
    observer = BackgroundResetObserver(router: () => router, clock: clock);
  });

  void background(Duration duration) {
    observer.didChangeAppLifecycleState(AppLifecycleState.paused);
    clock.moment = clock.moment.add(duration);
    observer.didChangeAppLifecycleState(AppLifecycleState.resumed);
  }

  test('меньше 24 ч — тот же экран', () {
    background(const Duration(hours: 23, minutes: 59));

    verifyNever(() => router.replaceAll(any()));
  });

  test('24 ч и больше — старт заново', () {
    background(const Duration(hours: 24));

    final stack =
        verify(() => router.replaceAll(captureAny())).captured.single
            as List<PageRouteInfo>;
    expect(stack.single.routeName, StartRoute.name);
  });

  test('без ухода в фон resumed ничего не делает', () {
    observer.didChangeAppLifecycleState(AppLifecycleState.resumed);

    verifyNever(() => router.replaceAll(any()));
  });

  test('отсчёт — от первого paused, повторный не сдвигает', () {
    observer.didChangeAppLifecycleState(AppLifecycleState.paused);
    clock.moment = clock.moment.add(const Duration(hours: 20));
    observer.didChangeAppLifecycleState(AppLifecycleState.paused);
    clock.moment = clock.moment.add(const Duration(hours: 5));
    observer.didChangeAppLifecycleState(AppLifecycleState.resumed);

    verify(() => router.replaceAll(any())).called(1);
  });

  test('после сброса счёт с нуля', () {
    background(const Duration(hours: 25));
    background(const Duration(hours: 1));

    verify(() => router.replaceAll(any())).called(1);
  });
}
