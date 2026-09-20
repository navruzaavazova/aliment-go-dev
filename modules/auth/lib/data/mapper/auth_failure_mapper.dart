import 'package:auth/domain/failures/auth_failure.dart';
import 'package:network/network.dart';

/// `ServerError` с кодом входа → доменная ошибка. Коды и поля —
/// `docs/api/openapi.yaml`, тег `auth`.
extension AuthFailureMapper on ServerError {
  static const _invalidCredentials = 'invalid_credentials';
  static const _emailNotVerified = 'email_not_verified';
  static const _emailTaken = 'email_taken';
  static const _codeInvalid = 'code_invalid';
  static const _codeExpired = 'code_expired';
  static const _codeLocked = 'code_locked';
  static const _rateLimited = 'rate_limited';
  static const _mailUnavailable = 'mail_unavailable';

  static const _attemptsLeftKey = 'attempts_left';
  static const _retryAfterKey = 'retry_after_sec';
  static const _resendAfterKey = 'resend_after_sec';

  /// `null` — это не ошибка входа (чужой код, `validation_error`) либо у неё
  /// нет обязательного числа: выдумывать «0 попыток» или «0 секунд» хуже,
  /// чем показать общую ошибку и увидеть баг контракта.
  AuthFailure? toAuthFailure() => switch (code) {
    _invalidCredentials => const InvalidCredentialsFailure(),
    _emailNotVerified => _withDuration(
      _resendAfterKey,
      (resendAfter) => EmailNotVerifiedFailure(resendAfter: resendAfter),
    ),
    _emailTaken => const EmailTakenFailure(),
    _codeInvalid => _withInt(
      _attemptsLeftKey,
      (attemptsLeft) => CodeInvalidFailure(attemptsLeft: attemptsLeft),
    ),
    _codeExpired => const CodeExpiredFailure(),
    _codeLocked => _withDuration(
      _retryAfterKey,
      (retryAfter) => CodeLockedFailure(retryAfter: retryAfter),
    ),
    _rateLimited => _withDuration(
      _retryAfterKey,
      (retryAfter) => RateLimitedFailure(retryAfter: retryAfter),
    ),
    _mailUnavailable => const MailUnavailableFailure(),
    _ => null,
  };

  /// Число принимается любым `num`: `900.0` в JSON — то же самое `900`,
  /// и терять из-за формы записи целый экран (счётчик вместо общей ошибки)
  /// незачем. Число строкой не принимаем: `"900"` — уже расхождение
  /// с контрактом, и его лучше увидеть, чем замаскировать.
  AuthFailure? _withInt(String key, AuthFailure Function(int value) build) {
    final value = details[key];

    return value is num ? build(value.toInt()) : null;
  }

  AuthFailure? _withDuration(
    String key,
    AuthFailure Function(Duration value) build,
  ) => _withInt(key, (seconds) => build(Duration(seconds: seconds)));
}
