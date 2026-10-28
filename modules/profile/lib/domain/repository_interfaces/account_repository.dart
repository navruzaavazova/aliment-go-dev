import 'package:profile/domain/entities/account.dart';

/// Аккаунт на сервере (D71). Ошибки — `AppFailure`; коды удаления —
/// `AccountFailure`.
abstract interface class AccountRepository {
  /// `GET /me`.
  Future<Account> getAccount();

  /// `POST /me/delete` с паролем.
  Future<void> deleteAccount(String password);

  /// `POST /auth/logout` — погасить [refreshToken]. Без Authorization.
  Future<void> logout(String refreshToken);
}
