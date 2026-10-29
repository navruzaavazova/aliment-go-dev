import 'package:core_contracts/core_contracts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:network/network.dart';
import 'package:profile/data/dto/account_response.dart';
import 'package:profile/data/dto/delete_account_request.dart';
import 'package:profile/data/dto/logout_request.dart';
import 'package:profile/data/repository/account_repository_impl.dart';
import 'package:profile/domain/failures/account_failure.dart';

import '../support/profile_mocks.dart';

void main() {
  late MockAccountRemoteDataSource remote;
  late AccountRepositoryImpl repository;

  setUpAll(() {
    registerFallbackValue(const DeleteAccountRequest(password: ''));
    registerFallbackValue(const LogoutRequest(refreshToken: ''));
  });

  setUp(() {
    remote = MockAccountRemoteDataSource();
    repository = AccountRepositoryImpl(remoteDataSource: remote);
  });

  test('GET /me — аккаунт из JSON контракта', () async {
    when(remote.getAccount).thenAnswer(
      (_) async => AccountResponse.fromJson(<String, dynamic>{
        'email': 'm.ivanova@mail.ru',
        'created_at': '2026-09-18T10:00:00Z',
        'counts': <String, dynamic>{
          'cases_active': 2,
          'cases_total': 3,
          'documents': 23,
          'submissions': 9,
        },
      }),
    );

    final account = await repository.getAccount();

    expect(account.email, 'm.ivanova@mail.ru');
    expect(account.createdAt, DateTime.utc(2026, 9, 18, 10));
    expect(account.counts.casesActive, 2);
    expect(account.counts.casesTotal, 3);
    expect(account.counts.documents, 23);
    expect(account.counts.submissions, 9);
  });

  test('удаление: пароль уходит в теле, invalid_password — доменная', () async {
    when(() => remote.deleteAccount(any())).thenThrow(
      const ServerFailure<ServerError>(
        model: ServerError(message: 'x', code: 'invalid_password'),
        statusCode: 400,
      ),
    );

    await expectLater(
      repository.deleteAccount('Пароль2026'),
      throwsA(isA<InvalidPasswordFailure>()),
    );
    final request =
        verify(() => remote.deleteAccount(captureAny())).captured.single
            as DeleteAccountRequest;
    expect(request.toJson(), <String, dynamic>{'password': 'Пароль2026'});
  });

  test('удаление: чужой код и сеть — как пришли', () async {
    const server = ServerFailure<ServerError>(
      model: ServerError(message: 'x', code: 'boom'),
      statusCode: 400,
    );
    when(() => remote.deleteAccount(any())).thenThrow(server);
    await expectLater(repository.deleteAccount('p'), throwsA(server));

    when(() => remote.deleteAccount(any()))
        .thenThrow(const NoConnectionFailure());
    await expectLater(
      repository.deleteAccount('p'),
      throwsA(isA<NoConnectionFailure>()),
    );
  });

  test('logout: refresh-токен в теле snake_case', () async {
    when(() => remote.logout(any())).thenAnswer((_) async {});

    await repository.logout('refresh');

    final request =
        verify(() => remote.logout(captureAny())).captured.single
            as LogoutRequest;
    expect(request.toJson(), <String, dynamic>{'refresh_token': 'refresh'});
  });
}
