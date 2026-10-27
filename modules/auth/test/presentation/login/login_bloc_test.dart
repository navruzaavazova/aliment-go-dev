import 'dart:async';

import 'package:auth/domain/entities/password.dart';
import 'package:auth/domain/failures/auth_failure.dart';
import 'package:auth/domain/usecases/login_use_case.dart';
import 'package:auth/presentation/login/bloc/login_bloc.dart';
import 'package:auth/presentation/shared/auth_notice.dart';
import 'package:auth/presentation/verify_email/verify_email_args.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:tokens/tokens.dart';

import '../../support/commands.dart';
import '../../support/fixtures.dart';
import '../../support/mocks.dart';

void main() {
  late MockLoginUseCase login;
  late List<LoginCommand> commands;

  const ready = LoginState(
    email: ' M.Ivanova@mail.ru ',
    password: testPassword,
  );
  const submitting = LoginState(
    email: ' M.Ivanova@mail.ru ',
    password: testPassword,
    status: LoginStatus.submitting,
  );

  setUpAll(
    () => registerFallbackValue(
      LoginParams(email: testEmail, password: testPassword),
    ),
  );

  setUp(() => login = MockLoginUseCase());

  LoginBloc build() => LoginBloc(login: login);

  void stubLogin(Result<AppFailure, PreviousSession> result) =>
      when(() => login(any())).thenAnswer((_) async => result);

  group('ввод', () {
    blocTest<LoginBloc, LoginState>(
      'почта и пароль копятся как введены',
      build: build,
      act: (bloc) => bloc
        ..add(const LoginEmailChangedEvent(' M.Ivanova@mail.ru '))
        ..add(const LoginPasswordChangedEvent(testPassword)),
      expect: () => const <LoginState>[
        LoginState(email: ' M.Ivanova@mail.ru '),
        ready,
      ],
    );

    test('«Войти» активна при непустых полях и не в полёте', () {
      expect(const LoginState().canSubmit, isFalse);
      expect(
        const LoginState(email: '  ', password: testPassword).canSubmit,
        isFalse,
      );
      expect(const LoginState(email: 'm').canSubmit, isFalse);
      expect(ready.canSubmit, isTrue);
      expect(submitting.canSubmit, isFalse);
    });

    blocTest<LoginBloc, LoginState>(
      'правка почты выводит из S1.1-e и снимает ошибку формата',
      build: build,
      seed: () =>
          ready.copyWith(hasCredentialsError: true, isEmailInvalid: true),
      act: (bloc) => bloc.add(const LoginEmailChangedEvent('m@mail.ru')),
      expect: () => const <LoginState>[
        LoginState(email: 'm@mail.ru', password: testPassword),
      ],
    );

    blocTest<LoginBloc, LoginState>(
      'правка пароля выводит из S1.1-e',
      build: build,
      seed: () => ready.copyWith(hasCredentialsError: true),
      act: (bloc) =>
          bloc.add(const LoginPasswordChangedEvent(Password('другой1'))),
      expect: () => const <LoginState>[
        LoginState(email: ' M.Ivanova@mail.ru ', password: Password('другой1')),
      ],
    );

    test('пароль в стейте не печатается', () {
      expect(ready.toString(), isNot(contains(testPassword.value)));
    });
  });

  group('вход', () {
    blocTest<LoginBloc, LoginState>(
      'без заполненных полей ничего не делает',
      build: build,
      act: (bloc) => bloc.add(const LoginSubmittedEvent()),
      expect: () => const <LoginState>[],
      verify: (_) => verifyNever(() => login(any())),
    );

    blocTest<LoginBloc, LoginState>(
      'адрес не распознан — ошибка формата по нажатию, запроса нет',
      build: build,
      seed: () => const LoginState(email: 'm.ivanova', password: testPassword),
      act: (bloc) => bloc.add(const LoginSubmittedEvent()),
      expect: () => const <LoginState>[
        LoginState(
          email: 'm.ivanova',
          password: testPassword,
          isEmailInvalid: true,
        ),
      ],
      verify: (_) => verifyNever(() => login(any())),
    );

    blocTest<LoginBloc, LoginState>(
      'успех: почта нормализована, команда на список дел',
      setUp: () => stubLogin(const Result.success(PreviousSession.none)),
      build: build,
      seed: () => ready,
      act: (bloc) {
        commands = recordCommands(bloc);
        bloc.add(const LoginSubmittedEvent());
      },
      expect: () => const <LoginState>[submitting],
      verify: (_) {
        verify(
          () => login(LoginParams(email: testEmail, password: testPassword)),
        ).called(1);
        expect(commands, <Matcher>[
          isA<LoginSucceededCommand>().having(
            (c) => c.resumesSession,
            'resumesSession',
            isFalse,
          ),
        ]);
      },
    );

    blocTest<LoginBloc, LoginState>(
      'тот же человек после 401 — команда вернуться, где был (D70)',
      setUp: () => stubLogin(const Result.success(PreviousSession.resumed)),
      build: build,
      seed: () => ready,
      act: (bloc) {
        commands = recordCommands(bloc);
        bloc.add(const LoginSubmittedEvent());
      },
      verify: (_) => expect(commands, <Matcher>[
        isA<LoginSucceededCommand>().having(
          (c) => c.resumesSession,
          'resumesSession',
          isTrue,
        ),
      ]),
    );

    blocTest<LoginBloc, LoginState>(
      'другой аккаунт после 401 — на список дел',
      setUp: () => stubLogin(const Result.success(PreviousSession.reset)),
      build: build,
      seed: () => ready,
      act: (bloc) {
        commands = recordCommands(bloc);
        bloc.add(const LoginSubmittedEvent());
      },
      verify: (_) => expect(commands, <Matcher>[
        isA<LoginSucceededCommand>().having(
          (c) => c.resumesSession,
          'resumesSession',
          isFalse,
        ),
      ]),
    );

    blocTest<LoginBloc, LoginState>(
      'неверная пара — S1.1-e, поля не сброшены',
      setUp: () => stubLogin(const Result.failure(InvalidCredentialsFailure())),
      build: build,
      seed: () => ready,
      act: (bloc) => bloc.add(const LoginSubmittedEvent()),
      expect: () => <LoginState>[
        submitting,
        ready.copyWith(hasCredentialsError: true),
      ],
    );

    blocTest<LoginBloc, LoginState>(
      'почта не подтверждена — на S1.3 с окном повтора, без ошибки',
      setUp: () => stubLogin(
        const Result.failure(
          EmailNotVerifiedFailure(resendAfter: Duration(seconds: 60)),
        ),
      ),
      build: build,
      seed: () => ready,
      act: (bloc) {
        commands = recordCommands(bloc);
        bloc.add(const LoginSubmittedEvent());
      },
      expect: () => const <LoginState>[submitting, ready],
      verify: (_) => expect(commands, <Matcher>[
        isA<LoginEmailNotVerifiedCommand>().having(
          (c) => c.args,
          'args',
          VerifyEmailArgs(
            email: testEmail,
            resendAfter: const Duration(seconds: 60),
          ),
        ),
      ]),
    );

    blocTest<LoginBloc, LoginState>(
      'письмо с кодом не ушло — диалог',
      setUp: () => stubLogin(const Result.failure(MailUnavailableFailure())),
      build: build,
      seed: () => ready,
      act: (bloc) {
        commands = recordCommands(bloc);
        bloc.add(const LoginSubmittedEvent());
      },
      expect: () => const <LoginState>[submitting, ready],
      verify: (_) => expect(commands, <Matcher>[isA<LoginMailFailedCommand>()]),
    );

    for (final (AppFailure failure, AuthNotice notice)
        in <(AppFailure, AuthNotice)>[
          (const NoConnectionFailure(), AuthNotice.noConnection),
          (const NetworkInfraFailure(statusCode: 500), AuthNotice.serverError),
        ]) {
      blocTest<LoginBloc, LoginState>(
        '${failure.runtimeType} — тост ${notice.name}, поля на месте',
        setUp: () => stubLogin(Result.failure(failure)),
        build: build,
        seed: () => ready,
        act: (bloc) {
          commands = recordCommands(bloc);
          bloc.add(const LoginSubmittedEvent());
        },
        expect: () => const <LoginState>[submitting, ready],
        verify: (_) => expect(commands, <Matcher>[
          isA<LoginNoticeCommand>().having((c) => c.notice, 'notice', notice),
        ]),
      );
    }

    blocTest<LoginBloc, LoginState>(
      'двойной тап, пока вход в полёте, — один запрос',
      setUp: () {
        final pending = Completer<Result<AppFailure, PreviousSession>>();
        when(() => login(any())).thenAnswer((_) => pending.future);
        addTearDown(
          () => pending.complete(const Result.success(PreviousSession.none)),
        );
      },
      build: build,
      seed: () => ready,
      act: (bloc) async {
        bloc.add(const LoginSubmittedEvent());
        await Future<void>.delayed(Duration.zero);
        bloc.add(const LoginSubmittedEvent());
      },
      expect: () => const <LoginState>[submitting],
      verify: (_) => verify(() => login(any())).called(1),
    );
  });
}
