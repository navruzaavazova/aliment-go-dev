import 'package:common_base/src/storage/secure_storage/secure_storage.dart';
import 'package:common_base/src/storage/storage_key.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class SecureStorageImpl implements SecureStorage {
  const SecureStorageImpl(this._storage);

  final FlutterSecureStorage _storage;

  @override
  Future<String?> getValue(StorageKey key) => _storage.read(key: key.key);

  @override
  Future<void> setValue(StorageKey key, String value) =>
      _storage.write(key: key.key, value: value);

  @override
  Future<void> deleteValue(StorageKey key) => _storage.delete(key: key.key);
}
