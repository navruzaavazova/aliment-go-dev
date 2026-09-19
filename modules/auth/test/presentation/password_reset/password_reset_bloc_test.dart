import 'package:auth/domain/entities/email_sent.dart';
import 'package:auth/domain/failures/auth_failure.dart';
import 'package:auth/presentation/password_reset/bloc/password_reset_bloc.dart';
import 'package:auth/presentation/shared/auth_notice.dart';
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
  late MockRequestPasswordResetUseCase requestReset;
  late FakeClock clock;
  late DateTime start;
  late List<PasswordResetCommand> commands;

  const ready = PasswordResetState(email: ' M.Ivanova@mail.ru ');
  const sending = PasswordResetState(
    email: ' M.Ivanova@mail.ru ',
    status: PasswordResetStatus.sending,
  );

  setUpAll(() => registerFallbackValue(testEmail));

  setUp(() {
    requestReset = MockRequestPasswordResetUseCase();
    clock = FakeClock();
    start = clock.now();
  });

  tearDown(() => clock.dispose());

  PasswordResetBloc build({String email = ' M.Ivanova@mail.ru '}) =>
      PasswordResetBloc(email: email, requestReset: requestReset, clock: clock);

  void stubReset(Result<AppFailure, EmailSent> result) =>
      when(() => requestReset(any())).thenAnswer((_) async => result);

  test('почта с входа — начальное значение', () {
    expect(build().state, ready);
  });

  test('кнопка активна при непустом поле, не в полёте и без паузы', () {
    expect(ready.canSubmit, isTrue);
    expect(const PasswordResetState(email: '  ').canSubmit, isFalse);
    expect(sending.canSubmit, isFalse);
    expect(
      ready.copyWith(retryLeft: const Duration(seconds: 3)).canSubmit,
      isFalse,
    );
  });

  blocTest<PasswordResetBloc, PasswordResetState>(
    'правка снимает ошибку формата',
    build: build,
    seed: () => ready.copyWith(isEmailInvalid: true),
    act: (bloc) => bloc.add(const PasswordResetEmailChangedEvent('a@b.ru')),
    expect: () => const <PasswordResetState>[
      PasswordResetState(email: 'a@b.ru'),
    ],
  );

  blocTest<PasswordResetBloc, PasswordResetState>(
    'адрес не распознан — ошибка по нажатию, запроса нет',
    build: () => build(email: 'm.ivanova'),
    act: (bloc) => bloc.add(const PasswordResetSubmittedEvent()),
    expect: () => const <PasswordResetState>[
      PasswordResetState(email: 'm.ivanova', isEmailInvalid: true),
    ],
    verify: (_) => verifyNever(() => requestReset(any())),
  );

  blocTest<PasswordResetBloc, PasswordResetState>(
    'ссылка ушла — диалог с нормализованной почтой',
    setUp: () => stubReset(const Result.success(testEmailSent)),
    build: build,
    act: (bloc) {
      commands = recordCommands(bloc);
      bloc.add(const PasswordResetSubmittedEvent());
    },
    expect: () => const <PasswordResetState>[sending, ready],
    verify: (_) {
      verify(() => requestReset(testEmail)).called(1);
      expect(commands, <Matcher>[
        isA<LinkSentCommand>().having(
          (c) => c.email,
          'email',
          'm.ivanova@mail.ru',
        ),
      ]);
    },
  );

  blocTest<PasswordResetBloc, PasswordResetState>(
    'слишком часто — кнопка гаснет на паузу с сервера, без тоста',
    setUp: () => stubReset(
      const Result.failure(
        RateLimitedFailure(retryAfter: Duration(seconds: 37)),
      ),
    ),
    build: build,
    act: (bloc) {
      commands = recordCommands(bloc);
      bloc.add(const PasswordResetSubmittedEvent());
    },
    expect: () => <PasswordResetState>[
      sending,
      ready,
      ready.copyWith(
        retryAt: ValueWrapper(start.add(const Duration(seconds: 37))),
        retryLeft: const Duration(seconds: 37),
      ),
    ],
    verify: (bloc) {
      expect(bloc.state.canSubmit, isFalse);
      expect(commands, isEmpty);
    },
  );

  test('пауза тикает от дедлайна и снимается на нуле', () async {
    stubReset(
      const Result.failure(
        RateLimitedFailure(retryAfter: Duration(seconds: 37)),
      ),
    );
    final bloc = build()..add(const PasswordResetSubmittedEvent());
    await Future<void>.delayed(Duration.zero);
    await Future<void>.delayed(Duration.zero);
    expect(clock.listeners, 1);

    clock.elapse(const Duration(seconds: 36, milliseconds: 500));
    await Future<void>.delayed(Duration.zero);
    expect(bloc.state.retryLeft, const Duration(seconds: 1));

    clock.elapse(const Duration(seconds: 1));
    await Future<void>.delayed(Duration.zero);
    expect(bloc.state.retryLeft, Duration.zero);
    expect(bloc.state.retryAt, isNull);
    expect(bloc.state.canSubmit, isTrue);
    expect(clock.listeners, 0);

    await bloc.close();
  });

  blocTest<PasswordResetBloc, PasswordResetState>(
    'почта не приняла письмо — S1.5-err',
    setUp: () => stubReset(const Result.failure(MailUnavailableFailure())),
    build: build,
    act: (bloc) {
      commands = recordCommands(bloc);
      bloc.add(const PasswordResetSubmittedEvent());
    },
    expect: () => const <PasswordResetState>[sending, ready],
    verify: (_) => expect(commands, <Matcher>[isA<ResetMailFailedCommand>()]),
  );

  for (final (AppFailure failure, AuthNotice notice)
      in <(AppFailure, AuthNotice)>[
        (const NoConnectionFailure(), AuthNotice.noConnection),
        (const NetworkInfraFailure(statusCode: 500), AuthNotice.serverError),
      ]) {
    blocTest<PasswordResetBloc, PasswordResetState>(
      '${failure.runtimeType} — тост ${notice.name}, не диалог (⏳ №34)',
      setUp: () => stubReset(Result.failure(failure)),
      build: build,
      act: (bloc) {
        commands = recordCommands(bloc);
        bloc.add(const PasswordResetSubmittedEvent());
      },
      expect: () => const <PasswordResetState>[sending, ready],
      verify: (_) => expect(commands, <Matcher>[
        isA<ResetNoticeCommand>().having((c) => c.notice, 'notice', notice),
      ]),
    );
  }
}
