import 'package:auth/domain/failures/auth_failure.dart';
import 'package:auth/domain/usecases/verify_email_use_case.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../support/fixtures.dart';
import '../../support/mocks.dart';

void main() {
  late MockAuthRepository repository;
  late MockSessionOpener sessionOpener;
  late VerifyEmailUseCase useCase;

  setUpAll(() {
    registerFallbackValue(testToken);
    registerFallbackValue(testEmail);
  });

  setUp(() {
    repository = MockAuthRepository();
    sessionOpener = MockSessionOpener();
    useCase = VerifyEmailUseCase(
      repository: repository,
      sessionOpener: sessionOpener,
    );
    when(() => sessionOpener.open(any())).thenAnswer((_) async {});
  });

  final params = VerifyEmailParams(email: testEmail, code: '491533');

  group('VerifyEmailUseCase', () {
    test('верный код: сессия открыта', () async {
      when(() => repository.verifyEmail(email: testEmail, code: '491533'))
          .thenAnswer((_) async => testToken);

      final result = await useCase(params);

      expect(result, const Result<AppFailure, void>.success(null));
      verify(() => sessionOpener.open(testToken)).called(1);
    });

    test('неверный код: сессия не открывается', () async {
      const failure = CodeInvalidFailure(attemptsLeft: 3);
      when(
        () => repository.verifyEmail(
          email: any(named: 'email'),
          code: any(named: 'code'),
        ),
      ).thenThrow(failure);

      final result = await useCase(params);

      expect(result, const Result<AppFailure, void>.failure(failure));
      verifyNever(() => sessionOpener.open(any()));
    });

    test('сессия не сохранилась — ошибка уходит в Result', () async {
      when(
        () => repository.verifyEmail(
          email: any(named: 'email'),
          code: any(named: 'code'),
        ),
      ).thenAnswer((_) async => testToken);
      final failure = UnhandledFailure(Exception('keychain'), StackTrace.empty);
      when(() => sessionOpener.open(any())).thenThrow(failure);

      final result = await useCase(params);

      expect(result, Result<AppFailure, void>.failure(failure));
    });
  });
}
