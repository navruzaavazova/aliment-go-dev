import 'package:auth/data/auth_urls.dart';
import 'package:auth/data/dto/email_request.dart';
import 'package:auth/data/dto/email_sent_response.dart';
import 'package:auth/data/dto/login_request.dart';
import 'package:auth/data/dto/register_request.dart';
import 'package:auth/data/dto/token_pair_response.dart';
import 'package:auth/data/dto/verify_email_request.dart';
import 'package:network/network.dart';

/// Remote-вызовы входа. Ошибки — `AppFailure` из `NetworkErrorHandler`:
/// ответ с `detail.code` — `ServerFailure<ServerError>` при любом статусе,
/// кроме 401 (D42).
abstract interface class AuthRemoteDataSource {
  /// `POST` [AuthUrls.register].
  Future<EmailSentResponse> register(RegisterRequest request);

  /// `POST` [AuthUrls.verifyEmail].
  Future<TokenPairResponse> verifyEmail(VerifyEmailRequest request);

  /// `POST` [AuthUrls.resendCode].
  Future<EmailSentResponse> resendCode(EmailRequest request);

  /// `POST` [AuthUrls.login].
  Future<TokenPairResponse> login(LoginRequest request);

  /// `POST` [AuthUrls.passwordReset].
  Future<EmailSentResponse> requestPasswordReset(EmailRequest request);
}

/// Общий `RestClientService` с `AuthInterceptor`: у эндпоинтов входа
/// `security: []`, до входа токенов нет — заголовок интерцептор не добавит.
class AuthRemoteDataSourceImpl implements AuthRemoteDataSource {
  const AuthRemoteDataSourceImpl({required this._restClient});

  final RestClientService _restClient;

  static const _emailSent = ObjectParser(EmailSentResponse.fromJson);
  static const _tokenPair = ObjectParser(TokenPairResponse.fromJson);

  @override
  Future<EmailSentResponse> register(RegisterRequest request) => _restClient
      .post(AuthUrls.register, body: request.toJson(), parser: _emailSent);

  @override
  Future<TokenPairResponse> verifyEmail(VerifyEmailRequest request) =>
      _restClient.post(
        AuthUrls.verifyEmail,
        body: request.toJson(),
        parser: _tokenPair,
      );

  @override
  Future<EmailSentResponse> resendCode(EmailRequest request) => _restClient
      .post(AuthUrls.resendCode, body: request.toJson(), parser: _emailSent);

  @override
  Future<TokenPairResponse> login(LoginRequest request) => _restClient.post(
    AuthUrls.login,
    body: request.toJson(),
    parser: _tokenPair,
  );

  @override
  Future<EmailSentResponse> requestPasswordReset(EmailRequest request) =>
      _restClient.post(
        AuthUrls.passwordReset,
        body: request.toJson(),
        parser: _emailSent,
      );
}
