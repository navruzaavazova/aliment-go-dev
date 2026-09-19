import 'package:auth/domain/entities/email_sent.dart';
import 'package:auth/domain/failures/auth_failure.dart';
import 'package:auth/domain/usecases/read_registration_draft_use_case.dart';
import 'package:auth/domain/usecases/request_password_reset_use_case.dart';
import 'package:auth/domain/usecases/resend_code_use_case.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../support/fixtures.dart';
import '../../support/mocks.dart';

void main() {
  late MockAuthRepository repository;

  setUpAll(() => registerFallbackValue(StackTrace.empty));

  setUp(() => repository = MockAuthRepository());

  group('ResendCodeUseCase', () {
    test('отдаёт окно повтора из ответа', () async {
      when(() => repository.resendCode(testEmail))
          .thenAnswer((_) async => testEmailSent);

      final result = await ResendCodeUseCase(repository: repository)(testEmail);

      expect(
        result,
        const Result<AppFailure, EmailSent>.success(testEmailSent),
      );
    });

    test('слишком часто — RateLimitedFailure в Result', () async {
      const failure = RateLimitedFailure(retryAfter: Duration(seconds: 42));
      when(() => repository.resendCode(testEmail)).thenThrow(failure);

      final result = await ResendCodeUseCase(repository: repository)(testEmail);

      expect(result, const Result<AppFailure, EmailSent>.failure(failure));
    });
  });

  group('RequestPasswordResetUseCase', () {
    test('ссылка ушла', () async {
      when(() => repository.requestPasswordReset(testEmail))
          .thenAnswer((_) async => testEmailSent);

      final result = await RequestPasswordResetUseCase(repository: repository)(
        testEmail,
      );

      expect(
        result,
        const Result<AppFailure, EmailSent>.success(testEmailSent),
      );
    });

    test('почта не ответила — MailUnavailableFailure в Result', () async {
      const failure = MailUnavailableFailure();
      when(() => repository.requestPasswordReset(testEmail)).thenThrow(failure);

      final result = await RequestPasswordResetUseCase(repository: repository)(
        testEmail,
      );

      expect(result, const Result<AppFailure, EmailSent>.failure(failure));
    });
  });

  group('ReadRegistrationDraftUseCase', () {
    late MockRegistrationDraftRepository draftRepository;
    late MockLogger logger;

    setUp(() {
      draftRepository = MockRegistrationDraftRepository();
      logger = MockLogger();
    });

    Future<Object?> read() async =>
        (await ReadRegistrationDraftUseCase(
              draftRepository: draftRepository,
              logger: logger,
            )(const EmptyUseCaseParams()))
            .fold(onFailure: (failure) => failure, onSuccess: (email) => email);

    test('почта из черновика', () async {
      when(draftRepository.readEmail).thenAnswer((_) async => testEmail);

      expect(await read(), testEmail);
    });

    test('хранилище упало — null, экран откроется пустым', () async {
      when(draftRepository.readEmail).thenThrow(PlatformException(code: 'x'));

      expect(await read(), isNull);
      verify(() => logger.error(any(), any(), message: any(named: 'message')))
          .called(1);
    });
  });
}
