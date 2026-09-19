import 'package:auth/data/data_source/auth_remote_data_source.dart';
import 'package:auth/data/dto/email_request.dart';
import 'package:auth/data/dto/email_sent_response.dart';
import 'package:auth/data/dto/login_request.dart';
import 'package:auth/data/dto/register_request.dart';
import 'package:auth/data/dto/token_pair_response.dart';
import 'package:auth/data/dto/verify_email_request.dart';
import 'package:auth/data/repository/auth_repository_impl.dart';
import 'package:auth/domain/entities/email_sent.dart';
import 'package:auth/domain/failures/auth_failure.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:network/network.dart';

import '../../support/fixtures.dart';

class _MockRemoteDataSource extends Mock implements AuthRemoteDataSource {}

void main() {
  late _MockRemoteDataSource remote;
  late AuthRepositoryImpl repository;

  const sentResponse = EmailSentResponse(resendAfterSec: 60);
  const tokenResponse = TokenPairResponse(
    accessToken: 'access',
    refreshToken: 'refresh',
  );

  setUpAll(() {
    registerFallbackValue(const RegisterRequest(email: '', password: ''));
    registerFallbackValue(const LoginRequest(email: '', password: ''));
    registerFallbackValue(const VerifyEmailRequest(email: '', code: ''));
    registerFallbackValue(const EmailRequest(email: ''));
  });

  setUp(() {
    remote = _MockRemoteDataSource();
    repository = AuthRepositoryImpl(remoteDataSource: remote);
  });

  ServerFailure<ServerError> serverFailure(
    int statusCode,
    String code, [
    Map<String, dynamic> extra = const {},
  ]) => ServerFailure<ServerError>(
    statusCode: statusCode,
    model: ServerError(
      message: 'm',
      code: code,
      details: <String, dynamic>{'code': code, 'message': 'm', ...extra},
    ),
  );

  group('AuthRepositoryImpl — запросы и ответы', () {
    test('register: почта уже нормализована, пароль как введён', () async {
      when(() => remote.register(any())).thenAnswer((_) async => sentResponse);

      final sent = await repository.register(
        email: testEmail,
        password: testPassword.value,
      );

      expect(sent, const EmailSent(resendAfter: Duration(seconds: 60)));
      final request =
          verify(() => remote.register(captureAny())).captured.single
              as RegisterRequest;
      expect(request.toJson(), <String, dynamic>{
        'email': 'm.ivanova@mail.ru',
        'password': testPassword.value,
      });
    });

    test('verifyEmail: код и почта, в ответ — пара', () async {
      when(() => remote.verifyEmail(any()))
          .thenAnswer((_) async => tokenResponse);

      final token = await repository.verifyEmail(
        email: testEmail,
        code: '491533',
      );

      expect(token, testToken);
      final request =
          verify(() => remote.verifyEmail(captureAny())).captured.single
              as VerifyEmailRequest;
      expect(request.toJson(), <String, dynamic>{
        'email': 'm.ivanova@mail.ru',
        'code': '491533',
      });
    });

    test('login: пара токенов', () async {
      when(() => remote.login(any())).thenAnswer((_) async => tokenResponse);

      expect(
        await repository.login(email: testEmail, password: 'x'),
        testToken,
      );
    });

    test('resendCode и requestPasswordReset: окно повтора', () async {
      when(() => remote.resendCode(any()))
          .thenAnswer((_) async => sentResponse);
      when(() => remote.requestPasswordReset(any()))
          .thenAnswer((_) async => sentResponse);

      expect(
        await repository.resendCode(testEmail),
        const EmailSent(resendAfter: Duration(seconds: 60)),
      );
      expect(
        await repository.requestPasswordReset(testEmail),
        const EmailSent(resendAfter: Duration(seconds: 60)),
      );
    });
  });

  group('AuthRepositoryImpl — перевод ошибок', () {
    test('ошибка с кодом входа → доменная', () async {
      when(() => remote.login(any()))
          .thenThrow(serverFailure(400, 'invalid_credentials'));

      await expectLater(
        repository.login(email: testEmail, password: 'x'),
        throwsA(const InvalidCredentialsFailure()),
      );
    });

    test('403 email_not_verified → с окном повтора', () async {
      when(() => remote.login(any())).thenThrow(
        serverFailure(403, 'email_not_verified', {'resend_after_sec': 60}),
      );

      await expectLater(
        repository.login(email: testEmail, password: 'x'),
        throwsA(
          const EmailNotVerifiedFailure(resendAfter: Duration(seconds: 60)),
        ),
      );
    });

    test('503 mail_unavailable → доменная', () async {
      when(() => remote.requestPasswordReset(any()))
          .thenThrow(serverFailure(503, 'mail_unavailable'));

      await expectLater(
        repository.requestPasswordReset(testEmail),
        throwsA(const MailUnavailableFailure()),
      );
    });

    test('422 validation_error — остаётся ServerFailure', () async {
      final failure = serverFailure(422, 'validation_error');
      when(() => remote.register(any())).thenThrow(failure);

      await expectLater(
        repository.register(email: testEmail, password: 'x'),
        throwsA(failure),
      );
    });

    test('код без обязательного числа — остаётся ServerFailure', () async {
      final failure = serverFailure(400, 'code_invalid');
      when(() => remote.verifyEmail(any())).thenThrow(failure);

      await expectLater(
        repository.verifyEmail(email: testEmail, code: '000000'),
        throwsA(failure),
      );
    });

    test('нет сети — пробрасывается как пришла', () async {
      when(() => remote.resendCode(any()))
          .thenThrow(const NoConnectionFailure());

      await expectLater(
        repository.resendCode(testEmail),
        throwsA(const NoConnectionFailure()),
      );
    });
  });
}
