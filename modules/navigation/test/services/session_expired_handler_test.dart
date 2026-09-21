import 'package:auto_route/auto_route.dart';
import 'package:common_base/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:navigation/routes/app_router.dart';
import 'package:navigation/services/session_expired_handler.dart';

import '../support/pump_navigation.dart';

class _MockAppRouter extends Mock implements AppRouter {}

class _SpyLocalData implements LocalDataReset {
  bool cleared = false;

  @override
  Future<void> clear() async => cleared = true;
}

class _FailingLocalData implements LocalDataReset {
  @override
  Future<void> clear() async => throw Exception('keychain locked');
}

void main() {
  late _MockAppRouter router;

  setUpAll(() => registerFallbackValue(<PageRouteInfo>[]));

  setUp(() {
    router = _MockAppRouter();
    when(() => router.replaceAll(any())).thenAnswer((_) async {});
  });

  SessionExpiredHandler handler(List<LocalDataReset> localData) =>
      SessionExpiredHandler(
        router: () => router,
        localData: localData,
        logger: MockLogger(),
      );

  test('локальные данные фич стираются до увода на вход', () async {
    final data = _SpyLocalData();

    await handler([data]).onSessionExpired();

    expect(data.cleared, isTrue);
    verify(() => router.replaceAll(any())).called(1);
  });

  test('сбой чистки увод на вход не отменяет', () async {
    final second = _SpyLocalData();

    await handler([_FailingLocalData(), second]).onSessionExpired();

    // Упавший участник не мешает ни остальным, ни переходу.
    expect(second.cleared, isTrue);
    verify(() => router.replaceAll(any())).called(1);
  });
}
