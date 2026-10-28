import 'package:network/network.dart';
import 'package:profile/domain/failures/account_failure.dart';

/// `ServerError` с кодом удаления → доменная ошибка. Коды и поля —
/// `docs/api/openapi.yaml`, `POST /me/delete`.
extension AccountFailureMapper on ServerError {
  static const _invalidPassword = 'invalid_password';
  static const _rateLimited = 'rate_limited';
  static const _retryAfterKey = 'retry_after_sec';

  /// `null` — чужой код или `rate_limited` без числа: выдумывать «0 минут»
  /// хуже, чем общая ошибка и замеченный баг контракта.
  AccountFailure? toAccountFailure() {
    final retryAfter = details[_retryAfterKey];

    return switch (code) {
      _invalidPassword => const InvalidPasswordFailure(),
      _rateLimited when retryAfter is num => AccountRateLimitedFailure(
        retryAfter: Duration(seconds: retryAfter.toInt()),
      ),
      _ => null,
    };
  }
}
