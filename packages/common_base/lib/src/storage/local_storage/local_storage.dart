import 'package:common_base/src/storage/storage_key.dart';

/// Незащищённое key-value хранилище (настройки, флаги).
/// Для токенов и ПД — `SecureStorage`.
abstract interface class LocalStorage {
  bool? getBool(StorageKey key);

  // ignore: avoid_positional_boolean_parameters, зеркалит SharedPreferences.setBool
  Future<void> setBool(StorageKey key, bool value);

  String? getString(StorageKey key);

  Future<void> setString(StorageKey key, String value);

  Future<void> remove(StorageKey key);
}
