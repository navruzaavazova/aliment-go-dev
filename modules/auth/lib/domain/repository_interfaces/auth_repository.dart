import 'package:auth/domain/entities/email.dart';
import 'package:auth/domain/entities/email_sent.dart';
import 'package:tokens/tokens.dart';

/// Вход по почте и паролю. Ошибки — `AppFailure`: доменные `AuthFailure`
/// по кодам сервера, остальное — как пришло из сети.
abstract interface class AuthRepository {
  /// Создать неподтверждённый аккаунт и выслать код. Повторная регистрация
  /// неподтверждённой почты — не ошибка. Бросает `EmailTakenFailure`,
  /// `MailUnavailableFailure`.
  Future<EmailSent> register({required Email email, required String password});

  /// Проверить код из письма. Успех — первая пара токенов. Бросает
  /// `CodeInvalidFailure`, `CodeExpiredFailure`, `CodeLockedFailure`.
  Future<AuthToken> verifyEmail({required Email email, required String code});

  /// Выслать код повторно. Бросает `RateLimitedFailure`, `CodeLockedFailure`,
  /// `MailUnavailableFailure`.
  Future<EmailSent> resendCode(Email email);

  /// Войти. Бросает `InvalidCredentialsFailure`, `EmailNotVerifiedFailure`,
  /// `MailUnavailableFailure`.
  Future<AuthToken> login({required Email email, required String password});

  /// Выслать ссылку для нового пароля — ответ один для любой валидной почты.
  /// Бросает `RateLimitedFailure`, `MailUnavailableFailure`.
  Future<EmailSent> requestPasswordReset(Email email);
}
