import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:profile/data/service/account_sign_out_impl.dart';
import 'package:tokens/tokens.dart';

import '../support/profile_mocks.dart';

void main() {
  late MockTokensService tokens;
  late MockSessionAccountService accounts;
  late MockAccountRepository repository;
  late MockLogger logger;
  late List<String> log;

  setUpAll(() => registerFallbackValue(StackTrace.empty));

  setUp(() {
    tokens = MockTokensService();
    accounts = MockSessionAccountService();
    repository = MockAccountRepository();
    logger = MockLogger();
    log = <String>[];

    when(() => accounts.currentEmail()).thenAnswer((_) async => 'a@mail.ru');
    when(() => accounts.forget()).thenAnswer((_) async => log.add('forget'));
    when(tokens.getAuthToken).thenAnswer(
      (_) async =>
          const AuthToken(accessToken: 'access', refreshToken: 'refresh'),
    );
    when(tokens.clear).thenAnswer((_) async => log.add('tokens'));
    when(() => repository.logout(any())).thenAnswer((_) async {
      log.add('logout');
    });
  });

  AccountSignOutImpl service({List<SpyReset>? resets}) => AccountSignOutImpl(
    tokensService: tokens,
    localData: resets ?? [SpyReset(log, 'intake'), SpyReset(log, 'cases')],
    accounts: accounts,
    repository: repository,
    logger: logger,
  );

  test('выход: токены → данные фич → почта, затем отзыв токена', () async {
    final email = await service().signOut();
    await pumpEventQueue();

    expect(email, 'a@mail.ru');
    expect(log, <String>['tokens', 'intake', 'cases', 'forget', 'logout']);
    verify(() => repository.logout('refresh')).called(1);
  });

  test('отзыв не ждём: висящий запрос выход не держит', () async {
    final never = Completer<void>();
    when(() => repository.logout(any())).thenAnswer((_) => never.future);

    await service().signOut();

    expect(log, <String>['tokens', 'intake', 'cases', 'forget']);
  });

  test('сбой отзыва и одной чистки — остальное стёрто, не бросает', () async {
    when(() => repository.logout(any())).thenThrow(StateError('offline'));

    await service(
      resets: [SpyReset(log, 'intake', fails: true), SpyReset(log, 'cases')],
    ).signOut();
    await pumpEventQueue();

    expect(log, <String>['tokens', 'intake', 'cases', 'forget']);
  });

  test('refresh-токена нет — запроса нет', () async {
    when(tokens.getAuthToken).thenAnswer((_) async => AuthToken.empty);

    await service().signOut();
    await pumpEventQueue();

    verifyNever(() => repository.logout(any()));
  });

  test('после удаления — только забыть, без отзыва', () async {
    await service().forgetLocally();

    expect(log, <String>['tokens', 'intake', 'cases', 'forget']);
    verifyNever(() => repository.logout(any()));
  });

  test('в лог — тип ошибки, а не её текст', () async {
    when(tokens.clear).thenThrow(StateError('a@mail.ru'));

    await service().forgetLocally();

    final logged = verify(
      () => logger.error(captureAny(), any(), message: any(named: 'message')),
    ).captured.single;
    expect(logged, StateError);
  });
}
