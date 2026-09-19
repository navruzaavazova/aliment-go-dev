import 'package:common_base/storage.dart';
import 'package:tokens/data/storage/tokens_storage_key.dart';
import 'package:tokens/domain/entities/auth_token.dart';

/// Пара токенов в [SecureStorage] с кэшем в памяти: Keychain/Keystore
/// асинхронный, без кэша каждый запрос ходил бы в него из интерцептора.
/// Читаем один раз, write/clear обновляют кэш вместе с хранилищем.
///
/// Регистрируется lazySingleton — кэш живёт, пока жив скоуп.
class TokenPairStorage {
  TokenPairStorage(this._secureStorage);

  final SecureStorage _secureStorage;

  AuthToken? _cache;

  Future<AuthToken> read() async {
    final cached = _cache;
    if (cached != null) return cached;

    final access = await _secureStorage.getValue(TokensStorageKey.accessToken);
    final refresh = await _secureStorage.getValue(
      TokensStorageKey.refreshToken,
    );

    return _cache = AuthToken(
      accessToken: access ?? '',
      refreshToken: refresh ?? '',
    );
  }

  Future<void> write(AuthToken token) async {
    // Кэш — только после успешной записи обоих значений: при падении
    // storage посередине следующий read перечитает реальное состояние.
    _cache = null;
    await _secureStorage.setValue(
      TokensStorageKey.accessToken,
      token.accessToken,
    );
    await _secureStorage.setValue(
      TokensStorageKey.refreshToken,
      token.refreshToken,
    );
    _cache = token;
  }

  Future<void> clear() async {
    _cache = null;
    await _secureStorage.deleteValue(TokensStorageKey.accessToken);
    await _secureStorage.deleteValue(TokensStorageKey.refreshToken);
    _cache = AuthToken.empty;
  }
}
