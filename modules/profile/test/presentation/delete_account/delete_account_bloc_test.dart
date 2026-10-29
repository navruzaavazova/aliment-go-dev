import 'package:bloc_test/bloc_test.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:profile/domain/failures/account_failure.dart';
import 'package:profile/presentation/delete_account/bloc/delete_account_bloc.dart';

import '../../support/commands.dart';
import '../../support/profile_mocks.dart';

void main() {
  late MockDeleteAccount delete;
  late List<DeleteAccountCommand> commands;

  setUp(() => delete = MockDeleteAccount());

  DeleteAccountBloc build() {
    final bloc = DeleteAccountBloc(email: 'a@mail.ru', delete: delete);
    commands = recordCommands(bloc);

    return bloc;
  }

  void answer(AppFailure? failure) => when(() => delete(any())).thenAnswer(
    (_) async => failure == null
        ? const Result<AppFailure, void>.success(null)
        : Result<AppFailure, void>.failure(failure),
  );

  const typed = DeleteAccountState(password: 'Пароль2026');

  blocTest<DeleteAccountBloc, DeleteAccountState>(
    'пустое поле — отправки нет',
    build: build,
    act: (bloc) => bloc.add(const DeleteAccountSubmitted()),
    expect: () => <DeleteAccountState>[],
    verify: (_) => verifyNever(() => delete(any())),
  );

  blocTest<DeleteAccountBloc, DeleteAccountState>(
    '204 — загрузка, затем на гостевой S2',
    build: build,
    seed: () => typed,
    setUp: () => answer(null),
    act: (bloc) => bloc.add(const DeleteAccountSubmitted()),
    expect: () => <DeleteAccountState>[typed.copyWith(isSubmitting: true)],
    verify: (_) {
      verify(() => delete('Пароль2026')).called(1);
      expect(commands.single, isA<DeleteAccountDoneCommand>());
    },
  );

  blocTest<DeleteAccountBloc, DeleteAccountState>(
    'неверный пароль — ошибка под полем, введённое остаётся',
    build: build,
    seed: () => typed,
    setUp: () => answer(const InvalidPasswordFailure()),
    act: (bloc) => bloc.add(const DeleteAccountSubmitted()),
    expect: () => <DeleteAccountState>[
      typed.copyWith(isSubmitting: true),
      typed,
      typed.copyWith(error: DeleteAccountError.invalidPassword),
    ],
  );

  blocTest<DeleteAccountBloc, DeleteAccountState>(
    '429 — минуты вверх до целой',
    build: build,
    seed: () => typed,
    setUp: () => answer(
      const AccountRateLimitedFailure(retryAfter: Duration(seconds: 61)),
    ),
    act: (bloc) => bloc.add(const DeleteAccountSubmitted()),
    expect: () => <DeleteAccountState>[
      typed.copyWith(isSubmitting: true),
      typed,
      typed.copyWith(error: DeleteAccountError.rateLimited, retryMinutes: 2),
    ],
  );

  blocTest<DeleteAccountBloc, DeleteAccountState>(
    'нет сети — тост «Нет сети», экран остаётся',
    build: build,
    seed: () => typed,
    setUp: () => answer(const NoConnectionFailure()),
    act: (bloc) => bloc.add(const DeleteAccountSubmitted()),
    skip: 2,
    verify: (_) => expect(commands.single, isA<DeleteAccountOfflineCommand>()),
  );

  blocTest<DeleteAccountBloc, DeleteAccountState>(
    '5xx — тост с «Повторить»',
    build: build,
    seed: () => typed,
    setUp: () => answer(const NetworkInfraFailure(statusCode: 500)),
    act: (bloc) => bloc.add(const DeleteAccountSubmitted()),
    skip: 2,
    verify: (_) => expect(commands.single, isA<DeleteAccountFailedCommand>()),
  );

  blocTest<DeleteAccountBloc, DeleteAccountState>(
    '401 — молча: на вход уводит интерцептор',
    build: build,
    seed: () => typed,
    setUp: () => answer(const UnauthorizedFailure(statusCode: 401)),
    act: (bloc) => bloc.add(const DeleteAccountSubmitted()),
    skip: 2,
    verify: (_) => expect(commands, isEmpty),
  );

  blocTest<DeleteAccountBloc, DeleteAccountState>(
    'правка пароля снимает ошибку',
    build: build,
    seed: () => typed.copyWith(error: DeleteAccountError.invalidPassword),
    act: (bloc) => bloc.add(const DeleteAccountPasswordChanged('Пароль')),
    expect: () => <DeleteAccountState>[
      const DeleteAccountState(password: 'Пароль'),
    ],
  );

  blocTest<DeleteAccountBloc, DeleteAccountState>(
    'во время отправки крестик и «Забыли пароль?» не работают',
    build: build,
    seed: () => typed.copyWith(isSubmitting: true),
    act: (bloc) => bloc
      ..add(const DeleteAccountCloseTapped())
      ..add(const DeleteAccountForgotTapped()),
    verify: (_) => expect(commands, isEmpty),
  );

  blocTest<DeleteAccountBloc, DeleteAccountState>(
    '«Забыли пароль?» — S1.5 с почтой аккаунта',
    build: build,
    act: (bloc) => bloc.add(const DeleteAccountForgotTapped()),
    verify: (_) => expect(
      commands.single,
      isA<DeleteAccountOpenResetCommand>().having(
        (c) => c.email,
        'email',
        'a@mail.ru',
      ),
    ),
  );
}
