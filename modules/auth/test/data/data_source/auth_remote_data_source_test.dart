import 'package:auth/data/auth_urls.dart';
import 'package:auth/data/data_source/auth_remote_data_source.dart';
import 'package:auth/data/dto/email_request.dart';
import 'package:auth/data/dto/email_sent_response.dart';
import 'package:auth/data/dto/login_request.dart';
import 'package:auth/data/dto/register_request.dart';
import 'package:auth/data/dto/token_pair_response.dart';
import 'package:auth/data/dto/verify_email_request.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:network/network.dart';

class _MockRestClient extends Mock implements RestClientService {}

void main() {
  late _MockRestClient restClient;
  late AuthRemoteDataSourceImpl dataSource;

  setUp(() {
    restClient = _MockRestClient();
    dataSource = AuthRemoteDataSourceImpl(restClient: restClient);
  });

  /// Заглушка отдаёт тело через парсер вызова: проверяем и адрес, и то,
  /// что парсер собирает нужный DTO.
  void stubPost<T>(Map<String, dynamic> json) =>
      when(
        () => restClient.post<T>(
          any(),
          body: any(named: 'body'),
          parser: any(named: 'parser'),
        ),
      ).thenAnswer((invocation) async {
        final parser = invocation.namedArguments[#parser] as DataParser<T>;

        return parser.parse(json);
      });

  void verifyPost<T>(String url, Map<String, dynamic> body) => verify(
    () => restClient.post<T>(
      url,
      body: body,
      parser: any(named: 'parser'),
    ),
  ).called(1);

  const sent = <String, dynamic>{'resend_after_sec': 60};
  const pair = <String, dynamic>{'access_token': 'a', 'refresh_token': 'r'};

  test('register — POST на register, в ответ окно повтора', () async {
    stubPost<EmailSentResponse>(sent);

    final response = await dataSource.register(
      const RegisterRequest(email: 'm@mail.ru', password: 'Пароль2026'),
    );

    expect(response.resendAfterSec, 60);
    verifyPost<EmailSentResponse>(AuthUrls.register, <String, dynamic>{
      'email': 'm@mail.ru',
      'password': 'Пароль2026',
    });
  });

  test('verifyEmail — POST на email/verify, в ответ пара', () async {
    stubPost<TokenPairResponse>(pair);

    final response = await dataSource.verifyEmail(
      const VerifyEmailRequest(email: 'm@mail.ru', code: '491533'),
    );

    expect(response.accessToken, 'a');
    expect(response.refreshToken, 'r');
    verifyPost<TokenPairResponse>(AuthUrls.verifyEmail, <String, dynamic>{
      'email': 'm@mail.ru',
      'code': '491533',
    });
  });

  test('resendCode — POST на email/resend', () async {
    stubPost<EmailSentResponse>(sent);

    await dataSource.resendCode(const EmailRequest(email: 'm@mail.ru'));

    verifyPost<EmailSentResponse>(AuthUrls.resendCode, <String, dynamic>{
      'email': 'm@mail.ru',
    });
  });

  test('login — POST на login, в ответ пара', () async {
    stubPost<TokenPairResponse>(pair);

    await dataSource.login(
      const LoginRequest(email: 'm@mail.ru', password: 'secret1'),
    );

    verifyPost<TokenPairResponse>(AuthUrls.login, <String, dynamic>{
      'email': 'm@mail.ru',
      'password': 'secret1',
    });
  });

  test('requestPasswordReset — POST на password/reset', () async {
    stubPost<EmailSentResponse>(sent);

    await dataSource.requestPasswordReset(
      const EmailRequest(email: 'm@mail.ru'),
    );

    verifyPost<EmailSentResponse>(AuthUrls.passwordReset, <String, dynamic>{
      'email': 'm@mail.ru',
    });
  });

  test('пути — ровно те, что в openapi.yaml', () {
    expect(AuthUrls.register, '/api/v1/auth/register');
    expect(AuthUrls.verifyEmail, '/api/v1/auth/email/verify');
    expect(AuthUrls.resendCode, '/api/v1/auth/email/resend');
    expect(AuthUrls.login, '/api/v1/auth/login');
    expect(AuthUrls.passwordReset, '/api/v1/auth/password/reset');
  });
}
