import 'package:auth/data/data_source/auth_remote_data_source.dart';
import 'package:auth/data/dto/email_request.dart';
import 'package:auth/data/dto/login_request.dart';
import 'package:auth/data/dto/register_request.dart';
import 'package:auth/data/dto/verify_email_request.dart';
import 'package:auth/data/mapper/auth_failure_mapper.dart';
import 'package:auth/data/mapper/email_sent_mapper.dart';
import 'package:auth/data/mapper/token_pair_mapper.dart';
import 'package:auth/domain/entities/email.dart';
import 'package:auth/domain/entities/email_sent.dart';
import 'package:auth/domain/repository_interfaces/auth_repository.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:network/network.dart';
import 'package:tokens/tokens.dart';

/// Репозиторий входа: домен ↔ DTO и перевод `ServerFailure<ServerError>`
/// с кодом входа в `AuthFailure`. Всё остальное пробрасывается как пришло.
class AuthRepositoryImpl implements AuthRepository {
  const AuthRepositoryImpl({required this._remoteDataSource});

  final AuthRemoteDataSource _remoteDataSource;

  @override
  Future<EmailSent> register({
    required Email email,
    required String password,
  }) => _mapAuthFailures(() async {
    final response = await _remoteDataSource.register(
      RegisterRequest(email: email.value, password: password),
    );

    return response.toEntity();
  });

  @override
  Future<AuthToken> verifyEmail({required Email email, required String code}) =>
      _mapAuthFailures(() async {
        final response = await _remoteDataSource.verifyEmail(
          VerifyEmailRequest(email: email.value, code: code),
        );

        return response.toEntity();
      });

  @override
  Future<EmailSent> resendCode(Email email) => _mapAuthFailures(() async {
    final response = await _remoteDataSource.resendCode(
      EmailRequest(email: email.value),
    );

    return response.toEntity();
  });

  @override
  Future<AuthToken> login({required Email email, required String password}) =>
      _mapAuthFailures(() async {
        final response = await _remoteDataSource.login(
          LoginRequest(email: email.value, password: password),
        );

        return response.toEntity();
      });

  @override
  Future<EmailSent> requestPasswordReset(Email email) =>
      _mapAuthFailures(() async {
        final response = await _remoteDataSource.requestPasswordReset(
          EmailRequest(email: email.value),
        );

        return response.toEntity();
      });

  /// Ошибка сервера с кодом входа становится доменной; без кода (`422
  /// validation_error`, чужой `detail`) остаётся `ServerFailure` — экран
  /// покажет общий тост.
  Future<T> _mapAuthFailures<T>(Future<T> Function() call) async {
    try {
      return await call();
    } on ServerFailure<ServerError> catch (failure) {
      throw failure.model.toAuthFailure() ?? failure;
    }
  }
}
