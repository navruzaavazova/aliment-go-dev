import 'package:auth/domain/entities/email_sent.dart';
import 'package:auth/domain/failures/auth_failure.dart';
import 'package:auth/domain/usecases/register_use_case.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../support/fixtures.dart';
import '../../support/mocks.dart';

void main() {
  late MockAuthRepository repository;
  late MockRegistrationDraftRepository draftRepository;
  late MockLogger logger;
  late RegisterUseCase useCase;

  setUpAll(() {
    registerFallbackValue(testEmail);
    registerFallbackValue(StackTrace.empty);
  });

  setUp(() {
    repository = MockAuthRepository();
    draftRepository = MockRegistrationDraftRepository();
    logger = MockLogger();
    useCase = RegisterUseCase(
      repository: repository,
      draftRepository: draftRepository,
      logger: logger,
    );
    when(() => draftRepository.saveEmail(any())).thenAnswer((_) async {});
  });

  final params = RegisterParams(email: testEmail, password: testPassword);

  void stubRegister() => when(
    () => repository.register(email: testEmail, password: testPassword.value),
  ).thenAnswer((_) async => testEmailSent);

  group('RegisterUseCase', () {
    test('успех: код ушёл, почта — в черновик, пароль — нет', () async {
      stubRegister();

      final result = await useCase(params);

      expect(
        result,
        const Result<AppFailure, EmailSent>.success(testEmailSent),
      );
      verify(() => draftRepository.saveEmail(testEmail)).called(1);
    });

    test('почта занята: черновик не пишется', () async {
      const failure = EmailTakenFailure();
      when(
        () => repository.register(
          email: any(named: 'email'),
          password: any(named: 'password'),
        ),
      ).thenThrow(failure);

      final result = await useCase(params);

      expect(result, const Result<AppFailure, EmailSent>.failure(failure));
      verifyNever(() => draftRepository.saveEmail(any()));
    });

    test('черновик не сохранился — регистрация всё равно успешна', () async {
      stubRegister();
      when(() => draftRepository.saveEmail(any()))
          .thenThrow(PlatformException(code: 'keychain'));

      final result = await useCase(params);

      expect(
        result,
        const Result<AppFailure, EmailSent>.success(testEmailSent),
      );
      verify(() => logger.error(any(), any(), message: any(named: 'message')))
          .called(1);
    });
  });
}
