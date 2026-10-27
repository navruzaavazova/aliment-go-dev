import 'package:common_base/storage.dart';

/// Ключи secure storage модуля tokens.
enum TokensStorageKey implements StorageKey {
  accessToken('auth_access_token'),
  refreshToken('auth_refresh_token'),

  /// Почта аккаунта текущей сессии — ПДн: с ней сверяют вход после 401 (D70).
  accountEmail('auth_account_email'),

  /// Сессия истекла, вход ещё не случился: чья и когда (D70). ПДн — почта.
  expiredSession('auth_expired_session');

  const TokensStorageKey(this.key);

  @override
  final String key;
}
