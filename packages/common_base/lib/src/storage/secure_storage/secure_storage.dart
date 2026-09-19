import 'package:common_base/src/storage/storage_key.dart';

/// Защищённое хранилище (Keychain / Keystore) — токены, чувствительные данные.
abstract interface class SecureStorage {
  Future<String?> getValue(StorageKey key);

  Future<void> setValue(StorageKey key, String value);

  Future<void> deleteValue(StorageKey key);
}
