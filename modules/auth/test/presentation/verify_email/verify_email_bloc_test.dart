import 'dart:async';

import 'package:auth/domain/entities/email_sent.dart';
import 'package:auth/domain/failures/auth_failure.dart';
import 'package:auth/domain/usecases/verify_email_use_case.dart';
import 'package:auth/presentation/shared/auth_notice.dart';
import 'package:auth/presentation/verify_email/bloc/verify_email_bloc.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:common_base/bloc.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../support/commands.dart';
import '../../support/fake_clock.dart';
import '../../support/fixtures.dart';
import '../../support/mocks.dart';

void main() {
  late MockVerifyEmailUseCase verifyEmail;
  late MockResendCodeUseCase resendCode;
  late FakeClock clock;
  late DateTime start;
  late List<VerifyEmailCommand> commands;

  setUpAll(() {
    registerFallbackValue(testEmail);
    registerFallbackValue(VerifyEmailParams(email: testEmail, code: ''));
  });

  setUp(() {
    verifyEmail = MockVerifyEmailUseCase();
    resendCode = MockResendCodeUseCase();
    clock = FakeClock();
    start = clock.now();
  });

  tearDown(() => clock.dispose());

  VerifyEmailBloc build() => VerifyEmailBloc(
    args: testVerifyArgs,
    verifyEmail: verifyEmail,
    resendCode: resendCode,
    clock: clock,
  );

  /// Начальное состояние S1.3 по аргументам: отсчёт 42 с от старта.
  VerifyEmailState initial() =>
      VerifyEmailState.initial(testVerifyArgs, now: start);

  /// Код набран целиком, ошибки нет, отсчёт идёт.
  VerifyEmailState typed() => initial().copyWith(code: '491533');

  void stubVerify(Result<AppFailure, void> result) =>
      when(() => verifyEmail(any())).thenAnswer((_) async => result);

  void stubResend(Result<AppFailure, EmailSent> result) =>
      when(() => resendCode(any())).thenAnswer((_) async => result);

  Future<void> settle() => Future<void>.delayed(Duration.zero);

  group('начало', () {
    test('отсчёт повтора — от окна из аргументов', () {
      final state = initial();

      expect(state.resendAt, start.add(const Duration(seconds: 42)));
      expect(state.resendLeft, const Duration(seconds: 42));
      expect(state.canResend, isFalse);
      expect(state.canSubmit, isFalse);
    });

    test('отсчёт идёт от дедлайна и останавливается на нуле', () async {
      final bloc = build()..add(const VerifyEmailStartedEvent());
      await settle();
      expect(clock.listeners, 1);

      clock.elapse(const Duration(seconds: 10));
      await settle();
      expect(bloc.state.resendLeft, const Duration(seconds: 32));

      // Свёрнутое приложение: тиков не было, время ушло — остаток честный.
      clock.elapse(const Duration(seconds: 40));
      await settle();
      expect(bloc.state.resendLeft, Duration.zero);
      expect(bloc.state.canResend, isTrue);
      expect(clock.listeners, 0);

      await bloc.close();
    });

    test('закрытие снимает таймер', () async {
      final bloc = build()..add(const VerifyEmailStartedEvent());
      await settle();

      await bloc.close();

      expect(clock.listeners, 0);
    });
  });

  group('ввод и проверка', () {
    blocTest<VerifyEmailBloc, VerifyEmailState>(
      'правка кода копится, повтор той же строки — без эмита',
      build: build,
      act: (bloc) => bloc
        ..add(const VerifyCodeChangedEvent('4'))
        ..add(const VerifyCodeChangedEvent('4')),
      expect: () => <VerifyEmailState>[initial().copyWith(code: '4')],
    );

    blocTest<VerifyEmailBloc, VerifyEmailState>(
      'неполный код не проверяется',
      build: build,
      seed: () => initial().copyWith(code: '4915'),
      act: (bloc) => bloc.add(const VerifyCodeCompletedEvent()),
      expect: () => const <VerifyEmailState>[],
      verify: (_) => verifyNever(() => verifyEmail(any())),
    );

    blocTest<VerifyEmailBloc, VerifyEmailState>(
      'шестая цифра — проверка; успех — на S1.4, фаза остаётся',
      setUp: () => stubVerify(const Result.success(null)),
      build: build,
      seed: typed,
      act: (bloc) {
        commands = recordCommands(bloc);
        bloc.add(const VerifyCodeCompletedEvent());
      },
      expect: () => <VerifyEmailState>[
        typed().copyWith(phase: VerifyEmailPhase.verifying),
      ],
      verify: (_) {
        verify(
          () =>
              verifyEmail(VerifyEmailParams(email: testEmail, code: '491533')),
        ).called(1);
        expect(commands, <Matcher>[isA<EmailVerifiedCommand>()]);
      },
    );

    blocTest<VerifyEmailBloc, VerifyEmailState>(
      'код не подошёл — S1.3-e: ошибка и попытки, код в ячейках',
      setUp: () =>
          stubVerify(const Result.failure(CodeInvalidFailure(attemptsLeft: 3))),
      build: build,
      seed: typed,
      act: (bloc) => bloc.add(const VerifyCodeCompletedEvent()),
      expect: () => <VerifyEmailState>[
        typed().copyWith(phase: VerifyEmailPhase.verifying),
        typed().copyWith(
          codeError: CodeError.invalid,
          attemptsLeft: const ValueWrapper(3),
        ),
      ],
      verify: (bloc) => expect(bloc.state.canSubmit, isFalse),
    );

    blocTest<VerifyEmailBloc, VerifyEmailState>(
      'после ошибки правка кода снимает её — «Подтвердить» снова доступна',
      build: build,
      seed: () => typed().copyWith(
        codeError: CodeError.invalid,
        attemptsLeft: const ValueWrapper(3),
      ),
      act: (bloc) => bloc.add(const VerifyCodeChangedEvent('4')),
      expect: () => <VerifyEmailState>[initial().copyWith(code: '4')],
    );

    blocTest<VerifyEmailBloc, VerifyEmailState>(
      'код устарел — своя ошибка',
      setUp: () => stubVerify(const Result.failure(CodeExpiredFailure())),
      build: build,
      seed: typed,
      act: (bloc) => bloc.add(const VerifyCodeCompletedEvent()),
      expect: () => <VerifyEmailState>[
        typed().copyWith(phase: VerifyEmailPhase.verifying),
        typed().copyWith(codeError: CodeError.expired),
      ],
    );

    blocTest<VerifyEmailBloc, VerifyEmailState>(
      'нет сети — тост, код на месте, «Подтвердить» снова доступна',
      setUp: () => stubVerify(const Result.failure(NoConnectionFailure())),
      build: build,
      seed: typed,
      act: (bloc) {
        commands = recordCommands(bloc);
        bloc.add(const VerifyCodeCompletedEvent());
      },
      expect: () => <VerifyEmailState>[
        typed().copyWith(phase: VerifyEmailPhase.verifying),
        typed(),
      ],
      verify: (bloc) {
        expect(bloc.state.canSubmit, isTrue);
        expect(commands, <Matcher>[
          isA<VerifyNoticeCommand>().having(
            (c) => c.notice,
            'notice',
            AuthNotice.noConnection,
          ),
        ]);
      },
    );

    blocTest<VerifyEmailBloc, VerifyEmailState>(
      '«Подтвердить» вручную — та же проверка',
      setUp: () => stubVerify(const Result.success(null)),
      build: build,
      seed: typed,
      act: (bloc) => bloc.add(const VerifySubmittedEvent()),
      expect: () => <VerifyEmailState>[
        typed().copyWith(phase: VerifyEmailPhase.verifying),
      ],
    );

    blocTest<VerifyEmailBloc, VerifyEmailState>(
      'гонка автопроверки и кнопки — одна проверка',
      setUp: () {
        final pending = Completer<Result<AppFailure, void>>();
        when(() => verifyEmail(any())).thenAnswer((_) => pending.future);
        addTearDown(() => pending.complete(const Result.success(null)));
      },
      build: build,
      seed: typed,
      act: (bloc) async {
        bloc.add(const VerifyCodeCompletedEvent());
        await settle();
        bloc.add(const VerifySubmittedEvent());
      },
      expect: () => <VerifyEmailState>[
        typed().copyWith(phase: VerifyEmailPhase.verifying),
      ],
      verify: (_) => verify(() => verifyEmail(any())).called(1),
    );
  });

  group('блокировка', () {
    blocTest<VerifyEmailBloc, VerifyEmailState>(
      '5 неверных — поле гаснет и пустеет, повтор ждёт конца паузы',
      setUp: () => stubVerify(
        const Result.failure(
          CodeLockedFailure(retryAfter: Duration(minutes: 15)),
        ),
      ),
      build: build,
      seed: typed,
      act: (bloc) {
        commands = recordCommands(bloc);
        bloc.add(const VerifyCodeCompletedEvent());
      },
      expect: () => <VerifyEmailState>[
        typed().copyWith(phase: VerifyEmailPhase.verifying),
        initial().copyWith(
          phase: VerifyEmailPhase.locked,
          unlockAt: ValueWrapper(start.add(const Duration(minutes: 15))),
          unlockLeft: const Duration(minutes: 15),
        ),
      ],
      verify: (bloc) {
        expect(bloc.state.lockMinutesLeft, 15);
        expect(bloc.state.canResend, isFalse);
        expect(bloc.state.canSubmit, isFalse);
        expect(commands, <Matcher>[
          isA<CodeResetCommand>().having((c) => c.focus, 'focus', isFalse),
        ]);
      },
    );

    test('пауза кончилась — повтор доступен, поле ждёт нового кода', () async {
      stubVerify(
        const Result.failure(
          CodeLockedFailure(retryAfter: Duration(minutes: 15)),
        ),
      );
      final bloc = build()
        ..add(const VerifyEmailStartedEvent())
        ..add(const VerifyCodeChangedEvent('491533'))
        ..add(const VerifyCodeCompletedEvent());
      await settle();
      await settle();
      expect(bloc.state.isLocked, isTrue);

      clock.elapse(const Duration(minutes: 14, seconds: 1));
      await settle();
      expect(bloc.state.lockMinutesLeft, 1);

      clock.elapse(const Duration(minutes: 1));
      await settle();

      expect(bloc.state.isLocked, isTrue);
      expect(bloc.state.isLockCountingDown, isFalse);
      expect(bloc.state.canResend, isTrue);
      expect(clock.listeners, 0);

      await bloc.close();
    });
  });

  group('повтор кода', () {
    /// Отсчёт кончился — повтор доступен.
    VerifyEmailState ready() => initial().copyWith(
      resendAt: const ValueWrapper<DateTime>(null),
      resendLeft: Duration.zero,
    );

    blocTest<VerifyEmailBloc, VerifyEmailState>(
      'пока идёт отсчёт — ничего не делает',
      build: build,
      act: (bloc) => bloc.add(const VerifyResendRequestedEvent()),
      expect: () => const <VerifyEmailState>[],
      verify: (_) => verifyNever(() => resendCode(any())),
    );

    blocTest<VerifyEmailBloc, VerifyEmailState>(
      'успех — ячейки пустеют, ошибка уходит, отсчёт заново от ответа',
      setUp: () => stubResend(const Result.success(testEmailSent)),
      build: build,
      seed: () => ready().copyWith(
        code: '491533',
        codeError: CodeError.invalid,
        attemptsLeft: const ValueWrapper(2),
      ),
      act: (bloc) {
        commands = recordCommands(bloc);
        bloc.add(const VerifyResendRequestedEvent());
      },
      expect: () => <VerifyEmailState>[
        ready().copyWith(
          code: '491533',
          codeError: CodeError.invalid,
          attemptsLeft: const ValueWrapper(2),
          isResending: true,
        ),
        ready().copyWith(
          resendAt: ValueWrapper(start.add(const Duration(seconds: 60))),
          resendLeft: const Duration(seconds: 60),
        ),
      ],
      verify: (_) {
        verify(() => resendCode(testEmail)).called(1);
        expect(commands, <Matcher>[
          isA<CodeResetCommand>().having((c) => c.focus, 'focus', isTrue),
        ]);
      },
    );

    blocTest<VerifyEmailBloc, VerifyEmailState>(
      'после блокировки — новый код снимает её',
      setUp: () => stubResend(const Result.success(testEmailSent)),
      build: build,
      seed: () => ready().copyWith(phase: VerifyEmailPhase.locked),
      act: (bloc) => bloc.add(const VerifyResendRequestedEvent()),
      skip: 1,
      expect: () => <VerifyEmailState>[
        ready().copyWith(
          resendAt: ValueWrapper(start.add(const Duration(seconds: 60))),
          resendLeft: const Duration(seconds: 60),
        ),
      ],
    );

    blocTest<VerifyEmailBloc, VerifyEmailState>(
      'слишком часто — отсчёт от паузы сервера, без тоста',
      setUp: () => stubResend(
        const Result.failure(
          RateLimitedFailure(retryAfter: Duration(seconds: 37)),
        ),
      ),
      build: build,
      seed: ready,
      act: (bloc) {
        commands = recordCommands(bloc);
        bloc.add(const VerifyResendRequestedEvent());
      },
      skip: 1,
      expect: () => <VerifyEmailState>[
        ready().copyWith(
          resendAt: ValueWrapper(start.add(const Duration(seconds: 37))),
          resendLeft: const Duration(seconds: 37),
        ),
      ],
      verify: (_) => expect(commands, isEmpty),
    );

    blocTest<VerifyEmailBloc, VerifyEmailState>(
      'блокировка в ответ на повтор — блокировка',
      setUp: () => stubResend(
        const Result.failure(
          CodeLockedFailure(retryAfter: Duration(minutes: 15)),
        ),
      ),
      build: build,
      seed: ready,
      act: (bloc) => bloc.add(const VerifyResendRequestedEvent()),
      skip: 1,
      expect: () => <VerifyEmailState>[
        ready().copyWith(
          phase: VerifyEmailPhase.locked,
          unlockAt: ValueWrapper(start.add(const Duration(minutes: 15))),
          unlockLeft: const Duration(minutes: 15),
        ),
      ],
    );

    blocTest<VerifyEmailBloc, VerifyEmailState>(
      'письмо не ушло — диалог',
      setUp: () => stubResend(const Result.failure(MailUnavailableFailure())),
      build: build,
      seed: ready,
      act: (bloc) {
        commands = recordCommands(bloc);
        bloc.add(const VerifyResendRequestedEvent());
      },
      expect: () => <VerifyEmailState>[
        ready().copyWith(isResending: true),
        ready(),
      ],
      verify: (_) => expect(commands, <Matcher>[isA<CodeMailFailedCommand>()]),
    );

    blocTest<VerifyEmailBloc, VerifyEmailState>(
      'сервер не ответил — тост повтора',
      setUp: () => stubResend(
        const Result.failure(NetworkInfraFailure(statusCode: 500)),
      ),
      build: build,
      seed: ready,
      act: (bloc) {
        commands = recordCommands(bloc);
        bloc.add(const VerifyResendRequestedEvent());
      },
      expect: () => <VerifyEmailState>[
        ready().copyWith(isResending: true),
        ready(),
      ],
      verify: (_) => expect(commands, <Matcher>[
        isA<ResendNoticeCommand>().having(
          (c) => c.notice,
          'notice',
          AuthNotice.serverError,
        ),
      ]),
    );
  });
}
