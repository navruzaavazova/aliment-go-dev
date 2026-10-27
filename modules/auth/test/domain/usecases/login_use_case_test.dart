import 'package:auth/domain/failures/auth_failure.dart';
import 'package:auth/domain/usecases/login_use_case.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:tokens/tokens.dart';

import '../../support/fixtures.dart';
import '../../support/mocks.dart';

void main() {
  late MockAuthRepository repository;
  late MockSessionOpener sessionOpener;
  late LoginUseCase useCase;

  setUpAll(() {
    registerFallbackValue(testToken);
    registerFallbackValue(testEmail);
  });

  setUp(() {
    repository = MockAuthRepository();
    sessionOpener = MockSessionOpener();
    useCase = LoginUseCase(
      repository: repository,
      sessionOpener: sessionOpener,
    );
    when(() => sessionOpener.open(any(), email: any(named: 'email')))
        .thenAnswer((_) async => PreviousSession.resumed);
  });

  final params = LoginParams(email: testEmail, password: testPassword);

  group('LoginUseCase', () {
    test('успех: почта и пароль — в репозиторий, пара — в сессию', () async {
      when(
        () => repository.login(email: testEmail, password: testPassword.value),
      ).thenAnswer((_) async => testToken);

      final result = await useCase(params);

      expect(
        result,
        const Result<AppFailure, PreviousSession>.success(
          PreviousSession.resumed,
        ),
      );
      verify(() => sessionOpener.open(testToken, email: testEmail)).called(1);
    });

    test('неверная пара: сессия не открывается, ошибка в Result', () async {
      const failure = InvalidCredentialsFailure();
      when(
        () => repository.login(
          email: any(named: 'email'),
          password: any(named: 'password'),
        ),
      ).thenThrow(failure);

      final result = await useCase(params);

      expect(
        result,
        const Result<AppFailure, PreviousSession>.failure(failure),
      );
      verifyNever(() => sessionOpener.open(any(), email: any(named: 'email')));
    });

    test('пароль в параметрах не печатается', () {
      expect(params.toString(), isNot(contains(testPassword.value)));
    });
  });
}
