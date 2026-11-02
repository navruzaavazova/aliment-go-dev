import 'package:case_data/case_data.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:profile/domain/entities/profile_data.dart';
import 'package:profile/domain/failures/account_failure.dart';
import 'package:profile/domain/usecases/delete_account_use_case.dart';
import 'package:profile/domain/usecases/prepare_logout_use_case.dart';
import 'package:profile/domain/usecases/read_profile_session_use_case.dart';

import '../support/profile_mocks.dart';

void main() {
  const params = EmptyUseCaseParams();

  setUpAll(() => registerFallbackValue(StackTrace.empty));

  group('ReadProfileSessionUseCase', () {
    late MockTokensService tokens;
    late MockSessionAccountService accounts;

    setUp(() {
      tokens = MockTokensService();
      accounts = MockSessionAccountService();
    });

    ReadProfileSessionUseCase useCase() =>
        ReadProfileSessionUseCase(tokensService: tokens, accounts: accounts);

    test('сессии нет — гость, почта не читается', () async {
      when(tokens.hasLiveSession).thenAnswer((_) async => false);

      final result = await useCase()(params);

      expect(
        result.fold(onSuccess: (d) => d, onFailure: (f) => f),
        const GuestProfile(),
      );
      verifyNever(accounts.currentEmail);
    });

    test('сессия — аккаунт с почтой из сессии, без /me', () async {
      when(tokens.hasLiveSession).thenAnswer((_) async => true);
      when(accounts.currentEmail).thenAnswer((_) async => 'a@mail.ru');

      final result = await useCase()(params);

      expect(
        result.fold(onSuccess: (d) => d, onFailure: (f) => f),
        const AccountProfile(email: 'a@mail.ru'),
      );
    });
  });

  group('ReadProfileSessionUseCase — почта не прочиталась', () {
    test('аккаунт без почты, а не пустая строка', () async {
      final tokens = MockTokensService();
      final accounts = MockSessionAccountService();
      when(tokens.hasLiveSession).thenAnswer((_) async => true);
      when(accounts.currentEmail).thenAnswer((_) async => null);

      final result = await ReadProfileSessionUseCase(
        tokensService: tokens,
        accounts: accounts,
      )(params);

      expect(
        result.fold(onSuccess: (d) => d, onFailure: (f) => f),
        const AccountProfile(),
      );
    });
  });

  group('PrepareLogoutUseCase', () {
    late MockLocalIntakeDraftService drafts;

    setUp(() => drafts = MockLocalIntakeDraftService());

    Future<IntakeProgress?> run() async =>
        (await PrepareLogoutUseCase(drafts: drafts, logger: MockLogger())(
          params,
        )).fold(
          onSuccess: (step) => step,
          onFailure: (_) => const IntakeProgress(step: -1, total: -1),
        );

    test('анкета без дела — её шаг: logout-draft', () async {
      when(drafts.status).thenAnswer(
        (_) async =>
            const LocalIntakeDraft(finished: false, step: 3, stepCount: 5),
      );

      expect(await run(), const IntakeProgress(step: 3, total: 5));
    });

    test('анкета дела на сервере и нет анкеты — обычный выход', () async {
      when(drafts.status).thenAnswer(
        (_) async =>
            const LocalIntakeDraft(finished: false, step: 3, caseId: 'c1'),
      );
      expect(await run(), isNull);

      when(drafts.status).thenAnswer((_) async => null);
      expect(await run(), isNull);
    });

    test('черновик не прочитался — обычный выход, а не ошибка', () async {
      when(drafts.status).thenThrow(StateError('keychain'));

      expect(await run(), isNull);
    });
  });

  group('DeleteAccountUseCase', () {
    late MockAccountRepository repository;
    late MockAccountSignOut signOut;

    setUp(() {
      repository = MockAccountRepository();
      signOut = MockAccountSignOut();
      when(signOut.forgetLocally).thenAnswer((_) async {});
    });

    test('204 — аккаунт забыт на устройстве', () async {
      when(() => repository.deleteAccount(any())).thenAnswer((_) async {});

      await DeleteAccountUseCase(repository: repository, signOut: signOut)(
        'Пароль2026',
      );

      verify(() => repository.deleteAccount('Пароль2026')).called(1);
      verify(signOut.forgetLocally).called(1);
    });

    test('неверный пароль — ничего не стёрто', () async {
      when(() => repository.deleteAccount(any()))
          .thenThrow(const InvalidPasswordFailure());

      final result = await DeleteAccountUseCase(
        repository: repository,
        signOut: signOut,
      )('p');

      expect(
        result.fold(onSuccess: (_) => null, onFailure: (f) => f),
        const InvalidPasswordFailure(),
      );
      verifyNever(signOut.forgetLocally);
    });
  });
}
