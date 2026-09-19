import 'package:common_base/storage.dart';

/// `LocalStorage` в памяти: значения видны тесту напрямую по ключу.
class FakeLocalStorage implements LocalStorage {
  final Map<String, Object> values = <String, Object>{};

  @override
  bool? getBool(StorageKey key) => values[key.key] as bool?;

  @override
  Future<void> setBool(StorageKey key, bool value) async =>
      values[key.key] = value;

  @override
  String? getString(StorageKey key) => values[key.key] as String?;

  @override
  Future<void> setString(StorageKey key, String value) async =>
      values[key.key] = value;

  @override
  Future<void> remove(StorageKey key) async => values.remove(key.key);
}

/// `SecureStorage` в памяти.
class FakeSecureStorage implements SecureStorage {
  final Map<String, String> values = <String, String>{};

  @override
  Future<String?> getValue(StorageKey key) async => values[key.key];

  @override
  Future<void> setValue(StorageKey key, String value) async =>
      values[key.key] = value;

  @override
  Future<void> deleteValue(StorageKey key) async => values.remove(key.key);
}
