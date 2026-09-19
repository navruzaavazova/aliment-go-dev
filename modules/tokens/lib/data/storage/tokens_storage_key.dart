import 'package:common_base/storage.dart';

/// Ключи secure storage модуля tokens.
enum TokensStorageKey implements StorageKey {
  accessToken('auth_access_token'),
  refreshToken('auth_refresh_token');

  const TokensStorageKey(this.key);

  @override
  final String key;
}
