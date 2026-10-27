import 'package:common_base/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:navigation/services/session_expired_handler.dart';
import 'package:tokens/tokens.dart';

import '../support/pump_navigation.dart';

class _MockAccounts extends Mock implements SessionAccountService {}

class _SpyLocalData implements LocalDataReset {
  bool cleared = false;

  @override
  Future<void> clear() async => cleared = true;
}

class _FailingLocalData implements LocalDataReset {
  @override
  Future<void> clear() async => throw Exception('keychain locked');
}

/// Стек и увод на вход — в `auth_flow_test` на настоящем графе; здесь —
/// что стирается и что запоминается.
void main() {
  late MockTokensService tokensService;
  late _MockAccounts accounts;

  setUp(() async {
    tokensService = MockTokensService();
    await setUpNavigationDi(tokensService);
    stubSession(tokensService, isLive: true);
    accounts = _MockAccounts();
    when(accounts.markExpired).thenAnswer((_) async => 'anna@mail.ru');
  });

  testWidgets('сразу стирается только кэш списка, сессия запомнена', (
    tester,
  ) async {
    final cache = _SpyLocalData();
    final router = await pumpToCases(tester);

    await SessionExpiredHandler(
      router: () => router,
      accounts: accounts,
      immediate: [cache],
      logger: MockLogger(),
    ).onSessionExpired();

    expect(cache.cleared, isTrue);
    verify(accounts.markExpired).called(1);
  });

  testWidgets('сбой чистки увод на вход не отменяет', (tester) async {
    final second = _SpyLocalData();
    final router = await pumpToCases(tester);

    await SessionExpiredHandler(
      router: () => router,
      accounts: accounts,
      immediate: [_FailingLocalData(), second],
      logger: MockLogger(),
    ).onSessionExpired();
    await tester.pumpAndSettle();

    // Упавший участник не мешает ни остальным, ни переходу.
    expect(second.cleared, isTrue);
    expect(router.current.name, 'LoginRoute');
  });
}
