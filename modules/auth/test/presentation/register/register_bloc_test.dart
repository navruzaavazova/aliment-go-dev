import 'dart:async';

import 'package:auth/domain/entities/email.dart';
import 'package:auth/domain/entities/email_sent.dart';
import 'package:auth/domain/entities/password.dart';
import 'package:auth/domain/failures/auth_failure.dart';
import 'package:auth/domain/usecases/register_use_case.dart';
import 'package:auth/presentation/register/bloc/register_bloc.dart';
import 'package:auth/presentation/shared/auth_notice.dart';
import 'package:auth/presentation/verify_email/verify_email_args.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../support/commands.dart';
import '../../support/fixtures.dart';
import '../../support/mocks.dart';

void main() {
  late MockReadRegistrationDraftUseCase readDraft;
  late MockRegisterUseCase register;
  late List<RegisterCommand> commands;

  const ready = RegisterState(
    email: 'M.Ivanova@mail.ru',
    password: testPassword,
    isPolicyAccepted: true,
  );
  final submitting = ready.copyWith(status: RegisterStatus.submitting);

  setUpAll(() {
    registerFallbackValue(const EmptyUseCaseParams());
    registerFallbackValue(
      RegisterParams(email: testEmail, password: testPassword),
    );
  });

  setUp(() {
    readDraft = MockReadRegistrationDraftUseCase();
    register = MockRegisterUseCase();
    when(
      () => readDraft(any()),
    ).thenAnswer((_) async => const Result<AppFailure, Email?>.success(null));
  });

  RegisterBloc build() =>
      RegisterBloc(readDraft: readDraft, register: register);

  void stubRegister(Result<AppFailure, EmailSent> result) =>
      when(() => register(any())).thenAnswer((_) async => result);

  group('черновик', () {
    blocTest<RegisterBloc, RegisterState>(
      'почта из черновика — в стейт и в поле',
      setUp: () => when(
        () => readDraft(any()),
      ).thenAnswer((_) async => Result<AppFailure, Email?>.success(testEmail)),
      build: build,
      act: (bloc) {
        commands = recordCommands(bloc);
        bloc.add(const RegisterStartedEvent());
      },
      expect: () => const <RegisterState>[
        RegisterState(email: 'm.ivanova@mail.ru'),
      ],
      verify: (_) => expect(commands, <Matcher>[
        isA<RegisterEmailRestoredCommand>().having(
          (c) => c.email,
          'email',
          'm.ivanova@mail.ru',
        ),
      ]),
    );

    blocTest<RegisterBloc, RegisterState>(
      'человек уже печатает — черновик его ввод не затирает',
      setUp: () => when(
        () => readDraft(any()),
      ).thenAnswer((_) async => Result<AppFailure, Email?>.success(testEmail)),
      build: build,
      seed: () => const RegisterState(email: 'a'),
      act: (bloc) => bloc.add(const RegisterStartedEvent()),
      expect: () => const <RegisterState>[],
    );

    blocTest<RegisterBloc, RegisterState>(
      'черновика нет — ничего не меняется',
      build: build,
      act: (bloc) => bloc.add(const RegisterStartedEvent()),
      expect: () => const <RegisterState>[],
    );
  });

  group('правила и кнопка', () {
    test('правила пароля — из PasswordRules', () {
      const state = RegisterState(password: Password('пароль12'));

      expect(state.passwordCheck.hasMinLength, isTrue);
      expect(state.passwordCheck.hasDigit, isTrue);
      expect(state.passwordCheck.hasCapital, isFalse);
    });

    test('кнопка — валидная почта, правила, согласие', () {
      expect(ready.canSubmit, isTrue);
      expect(ready.copyWith(email: 'm.ivanova').canSubmit, isFalse);
      expect(
        ready.copyWith(password: const Password('пароль')).canSubmit,
        isFalse,
      );
      expect(ready.copyWith(isPolicyAccepted: false).canSubmit, isFalse);
      expect(submitting.canSubmit, isFalse);
      // Заглавная желательна, а не обязательна.
      expect(
        ready.copyWith(password: const Password('пароль12')).canSubmit,
        isTrue,
      );
    });

    test('после «почта занята» — только когда адрес изменили', () {
      expect(
        ready.copyWith(emailError: RegisterEmailError.taken).canSubmit,
        isFalse,
      );
    });

    blocTest<RegisterBloc, RegisterState>(
      'ушли из поля с нераспознанным адресом — ошибка формата',
      build: build,
      seed: () => const RegisterState(email: 'm.ivanova'),
      act: (bloc) => bloc.add(const RegisterEmailFocusLostEvent()),
      expect: () => const <RegisterState>[
        RegisterState(
          email: 'm.ivanova',
          emailError: RegisterEmailError.invalid,
        ),
      ],
    );

    blocTest<RegisterBloc, RegisterState>(
      'пустое поле или верный адрес — ошибки нет',
      build: build,
      act: (bloc) => bloc
        ..add(const RegisterEmailFocusLostEvent())
        ..add(const RegisterEmailChangedEvent('m@mail.ru'))
        ..add(const RegisterEmailFocusLostEvent()),
      expect: () => const <RegisterState>[RegisterState(email: 'm@mail.ru')],
    );

    blocTest<RegisterBloc, RegisterState>(
      'правка почты снимает ошибку',
      build: build,
      seed: () => ready.copyWith(emailError: RegisterEmailError.taken),
      act: (bloc) => bloc.add(const RegisterEmailChangedEvent('n@mail.ru')),
      expect: () => <RegisterState>[ready.copyWith(email: 'n@mail.ru')],
    );

    blocTest<RegisterBloc, RegisterState>(
      'согласие переключается',
      build: build,
      act: (bloc) => bloc
        ..add(const RegisterPolicyToggledEvent(isAccepted: true))
        ..add(const RegisterPolicyToggledEvent(isAccepted: false)),
      expect: () => const <RegisterState>[
        RegisterState(isPolicyAccepted: true),
        RegisterState(),
      ],
    );
  });

  group('регистрация', () {
    blocTest<RegisterBloc, RegisterState>(
      'не готово — запроса нет',
      build: build,
      seed: () => ready.copyWith(isPolicyAccepted: false),
      act: (bloc) => bloc.add(const RegisterSubmittedEvent()),
      expect: () => const <RegisterState>[],
      verify: (_) => verifyNever(() => register(any())),
    );

    blocTest<RegisterBloc, RegisterState>(
      'успех: почта нормализована, на S1.3 с окном повтора, статус снят',
      setUp: () => stubRegister(const Result.success(testEmailSent)),
      build: build,
      seed: () => ready,
      act: (bloc) {
        commands = recordCommands(bloc);
        bloc.add(const RegisterSubmittedEvent());
      },
      expect: () => <RegisterState>[submitting, ready],
      verify: (_) {
        verify(
          () => register(
            RegisterParams(email: testEmail, password: testPassword),
          ),
        ).called(1);
        expect(commands, <Matcher>[
          isA<RegisterCodeSentCommand>().having(
            (c) => c.args,
            'args',
            VerifyEmailArgs(
              email: testEmail,
              resendAfter: const Duration(seconds: 60),
            ),
          ),
        ]);
      },
    );

    blocTest<RegisterBloc, RegisterState>(
      'почта занята — ошибка на поле',
      setUp: () => stubRegister(const Result.failure(EmailTakenFailure())),
      build: build,
      seed: () => ready,
      act: (bloc) => bloc.add(const RegisterSubmittedEvent()),
      expect: () => <RegisterState>[
        submitting,
        ready,
        ready.copyWith(emailError: RegisterEmailError.taken),
      ],
    );

    blocTest<RegisterBloc, RegisterState>(
      'письмо не ушло — диалог',
      setUp: () => stubRegister(const Result.failure(MailUnavailableFailure())),
      build: build,
      seed: () => ready,
      act: (bloc) {
        commands = recordCommands(bloc);
        bloc.add(const RegisterSubmittedEvent());
      },
      expect: () => <RegisterState>[submitting, ready],
      verify: (_) =>
          expect(commands, <Matcher>[isA<RegisterMailFailedCommand>()]),
    );

    for (final (AppFailure failure, AuthNotice notice)
        in <(AppFailure, AuthNotice)>[
          (const NoConnectionFailure(), AuthNotice.noConnection),
          (const NetworkInfraFailure(statusCode: 503), AuthNotice.serverError),
        ]) {
      blocTest<RegisterBloc, RegisterState>(
        '${failure.runtimeType} — тост ${notice.name}',
        setUp: () => stubRegister(Result.failure(failure)),
        build: build,
        seed: () => ready,
        act: (bloc) {
          commands = recordCommands(bloc);
          bloc.add(const RegisterSubmittedEvent());
        },
        expect: () => <RegisterState>[submitting, ready],
        verify: (_) => expect(commands, <Matcher>[
          isA<RegisterNoticeCommand>().having(
            (c) => c.notice,
            'notice',
            notice,
          ),
        ]),
      );
    }

    blocTest<RegisterBloc, RegisterState>(
      'двойной тап — один запрос',
      setUp: () {
        final pending = Completer<Result<AppFailure, EmailSent>>();
        when(() => register(any())).thenAnswer((_) => pending.future);
        addTearDown(
          () => pending.complete(const Result.success(testEmailSent)),
        );
      },
      build: build,
      seed: () => ready,
      act: (bloc) async {
        bloc.add(const RegisterSubmittedEvent());
        await Future<void>.delayed(Duration.zero);
        bloc.add(const RegisterSubmittedEvent());
      },
      expect: () => <RegisterState>[submitting],
      verify: (_) => verify(() => register(any())).called(1),
    );
  });
}
