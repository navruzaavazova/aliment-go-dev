import 'package:bloc_test/bloc_test.dart';
import 'package:case_data/case_data.dart';
import 'package:common_base/services.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:profile/domain/entities/profile_data.dart';
import 'package:profile/presentation/profile/bloc/profile_bloc.dart';

import '../../support/commands.dart';
import '../../support/profile_mocks.dart';

void main() {
  late MockReadSession readSession;
  late MockLoadAccount loadAccount;
  late MockPrepareLogout prepareLogout;
  late MockLogout logout;
  late MockAppInfoService appInfo;
  late List<ProfileCommand> commands;

  const info = AppInfo(version: '1.0.0', build: '42');
  const session = AccountProfile(email: 'm.ivanova@mail.ru');

  setUpAll(() => registerFallbackValue(const EmptyUseCaseParams()));

  setUp(() {
    readSession = MockReadSession();
    loadAccount = MockLoadAccount();
    prepareLogout = MockPrepareLogout();
    logout = MockLogout();
    appInfo = MockAppInfoService();
    when(appInfo.read).thenAnswer((_) async => info);
    when(() => readSession(any())).thenAnswer(
      (_) async => const Result<AppFailure, ProfileData>.success(session),
    );
    when(() => loadAccount(any()))
        .thenAnswer((_) async => Result.success(testAccount));
  });

  ProfileBloc build() {
    final bloc = ProfileBloc(
      readSession: readSession,
      loadAccount: loadAccount,
      prepareLogout: prepareLogout,
      logout: logout,
      appInfo: appInfo,
    );
    commands = recordCommands(bloc);

    return bloc;
  }

  final full = AccountProfile(email: testAccount.email, account: testAccount);

  group('загрузка', () {
    blocTest<ProfileBloc, ProfileState>(
      'сразу почта из сессии, следом числа /me',
      build: build,
      act: (bloc) => bloc.add(const ProfileRequested()),
      expect: () => <ProfileState>[
        const ProfileState(data: session, appInfo: info),
        ProfileState(data: full, appInfo: info),
      ],
    );

    blocTest<ProfileBloc, ProfileState>(
      '/me не ответил — карточка из сессии, без ошибки',
      build: build,
      setUp: () => when(() => loadAccount(any()))
          .thenAnswer((_) async => const Result.failure(NoConnectionFailure())),
      act: (bloc) => bloc.add(const ProfileRequested()),
      expect: () => <ProfileState>[
        const ProfileState(data: session, appInfo: info),
      ],
    );

    blocTest<ProfileBloc, ProfileState>(
      'гость — /me не запрашивается',
      build: build,
      setUp: () => when(() => readSession(any())).thenAnswer(
        (_) async =>
            const Result<AppFailure, ProfileData>.success(GuestProfile()),
      ),
      act: (bloc) => bloc.add(const ProfileRequested()),
      expect: () => <ProfileState>[
        const ProfileState(data: GuestProfile(), appInfo: info),
      ],
      verify: (_) => verifyNever(() => loadAccount(any())),
    );

    blocTest<ProfileBloc, ProfileState>(
      'вернулись тем же аккаунтом — числа не пропадают до ответа',
      build: build,
      seed: () => ProfileState(data: full, appInfo: info),
      act: (bloc) => bloc.add(const ProfileRefreshed()),
      // Тот же аккаунт и те же числа — экран не мигает.
      expect: () => <ProfileState>[],
      verify: (_) => verify(() => loadAccount(any())).called(1),
    );
  });

  group('загрузка — другой аккаунт и почта не прочиталась', () {
    blocTest<ProfileBloc, ProfileState>(
      'в сессии другая почта — числа прошлого аккаунта сброшены',
      build: build,
      seed: () => ProfileState(data: full, appInfo: info),
      setUp: () {
        when(() => readSession(any())).thenAnswer(
          (_) async => const Result<AppFailure, ProfileData>.success(
            AccountProfile(email: 'other@mail.ru'),
          ),
        );
        when(
          () => loadAccount(any()),
        ).thenAnswer((_) async => const Result.failure(NoConnectionFailure()));
      },
      act: (bloc) => bloc.add(const ProfileRefreshed()),
      expect: () => <ProfileState>[
        const ProfileState(
          data: AccountProfile(email: 'other@mail.ru'),
          appInfo: info,
        ),
      ],
    );

    blocTest<ProfileBloc, ProfileState>(
      'та же почта в другом регистре — числа остаются',
      build: build,
      seed: () => ProfileState(data: full, appInfo: info),
      setUp: () => when(() => readSession(any())).thenAnswer(
        (_) async => const Result<AppFailure, ProfileData>.success(
          AccountProfile(email: ' M.Ivanova@mail.ru'),
        ),
      ),
      act: (bloc) => bloc.add(const ProfileRefreshed()),
      expect: () => <ProfileState>[
        ProfileState(
          data: AccountProfile(
            email: ' M.Ivanova@mail.ru',
            account: testAccount,
          ),
          appInfo: info,
        ),
        ProfileState(data: full, appInfo: info),
      ],
    );

    blocTest<ProfileBloc, ProfileState>(
      'почта сессии не прочиталась — показанное остаётся',
      build: build,
      seed: () => ProfileState(data: full, appInfo: info),
      setUp: () {
        when(() => readSession(any())).thenAnswer(
          (_) async =>
              const Result<AppFailure, ProfileData>.success(AccountProfile()),
        );
        when(
          () => loadAccount(any()),
        ).thenAnswer((_) async => const Result.failure(NoConnectionFailure()));
      },
      act: (bloc) => bloc.add(const ProfileRefreshed()),
      expect: () => <ProfileState>[],
    );

    blocTest<ProfileBloc, ProfileState>(
      'выход без почты — диалог без неё',
      build: build,
      seed: () => const ProfileState(data: AccountProfile()),
      setUp: () => when(() => prepareLogout(any())).thenAnswer(
        (_) async => const Result<AppFailure, IntakeProgress?>.success(null),
      ),
      act: (bloc) => bloc.add(const ProfileLogoutTapped()),
      verify: (_) => expect(
        commands.single,
        isA<ProfileConfirmLogoutCommand>().having(
          (c) => c.email,
          'email',
          null,
        ),
      ),
    );
  });

  group('выход', () {
    blocTest<ProfileBloc, ProfileState>(
      'анкета без дела — диалог logout-draft с её шагом',
      build: build,
      seed: () => const ProfileState(data: session),
      setUp: () => when(() => prepareLogout(any())).thenAnswer(
        (_) async => const Result<AppFailure, IntakeProgress?>.success(
          IntakeProgress(step: 3, total: 7),
        ),
      ),
      act: (bloc) => bloc.add(const ProfileLogoutTapped()),
      verify: (_) => expect(
        commands.single,
        isA<ProfileConfirmLogoutCommand>()
            .having(
              (c) => c.draftStep,
              'draftStep',
              const IntakeProgress(step: 3, total: 7),
            )
            .having((c) => c.email, 'email', 'm.ivanova@mail.ru'),
      ),
    );

    blocTest<ProfileBloc, ProfileState>(
      'подтвердили — забыть аккаунт и на вход с почтой',
      build: build,
      seed: () => const ProfileState(data: session),
      setUp: () => when(() => logout(any())).thenAnswer(
        (_) async => const Result<AppFailure, String?>.success('a@mail.ru'),
      ),
      act: (bloc) => bloc.add(const ProfileLogoutConfirmed()),
      expect: () => <ProfileState>[
        const ProfileState(data: session, isLeaving: true),
      ],
      verify: (_) => expect(
        commands.single,
        isA<ProfileLoggedOutCommand>().having(
          (c) => c.email,
          'email',
          'a@mail.ru',
        ),
      ),
    );
  });

  group('удаление, шаг 1', () {
    blocTest<ProfileBloc, ProfileState>(
      'числа есть — диалог сразу',
      build: build,
      seed: () => ProfileState(data: full),
      act: (bloc) => bloc.add(const ProfileDeleteTapped()),
      verify: (_) {
        expect(commands.single, isA<ProfileConfirmDeleteCommand>());
        verifyNever(() => loadAccount(any()));
      },
    );

    blocTest<ProfileBloc, ProfileState>(
      'чисел нет — /me ещё раз, затем диалог',
      build: build,
      seed: () => const ProfileState(data: session),
      act: (bloc) => bloc.add(const ProfileDeleteTapped()),
      expect: () => <ProfileState>[ProfileState(data: full)],
      verify: (_) =>
          expect(commands.single, isA<ProfileConfirmDeleteCommand>()),
    );

    blocTest<ProfileBloc, ProfileState>(
      '/me снова не вышел — тост «Нет сети», шаг 1 не открывается',
      build: build,
      seed: () => const ProfileState(data: session),
      setUp: () => when(() => loadAccount(any())).thenAnswer(
        (_) async => const Result.failure(NetworkInfraFailure(statusCode: 503)),
      ),
      act: (bloc) => bloc.add(const ProfileDeleteTapped()),
      verify: (_) => expect(commands.single, isA<ProfileOfflineCommand>()),
    );

    blocTest<ProfileBloc, ProfileState>(
      '«Продолжить» — шаг 2 с почтой',
      build: build,
      seed: () => ProfileState(data: full),
      act: (bloc) => bloc.add(const ProfileDeleteContinued()),
      verify: (_) => expect(
        commands.single,
        isA<ProfileOpenDeleteConfirmCommand>().having(
          (c) => c.email,
          'email',
          'm.ivanova@mail.ru',
        ),
      ),
    );
  });
}
