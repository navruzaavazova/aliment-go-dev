import 'package:core_contracts/core_contracts.dart';

/// Ошибки удаления аккаунта по `code` из `detail` ответа
/// (`docs/api/openapi.yaml`, `POST /me/delete`). Сеть, 5xx и прочее —
/// общие `AppFailure`.
sealed class AccountFailure extends AppFailure {
  const AccountFailure({required super.message});
}

/// `400 invalid_password` — пароль не подошёл. Не 401: тот запускает
/// refresh.
final class InvalidPasswordFailure extends AccountFailure {
  const InvalidPasswordFailure({super.message = 'Invalid password'});
}

/// `429 rate_limited` — слишком много неверных паролей; [retryAfter] — через
/// сколько можно снова.
final class AccountRateLimitedFailure extends AccountFailure {
  const AccountRateLimitedFailure({
    required this.retryAfter,
    super.message = 'Rate limited',
  });

  final Duration retryAfter;

  @override
  List<Object?> get props => <Object?>[message, retryAfter];
}
