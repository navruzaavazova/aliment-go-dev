import 'package:common_base/src/storage/local_storage/local_storage.dart';
import 'package:common_base/src/storage/storage_key.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LocalStorageImpl implements LocalStorage {
  const LocalStorageImpl(this._preferences);

  final SharedPreferences _preferences;

  @override
  bool? getBool(StorageKey key) => _preferences.getBool(key.key);

  @override
  Future<void> setBool(StorageKey key, bool value) async {
    await _preferences.setBool(key.key, value);
  }

  @override
  String? getString(StorageKey key) => _preferences.getString(key.key);

  @override
  Future<void> setString(StorageKey key, String value) async {
    await _preferences.setString(key.key, value);
  }

  @override
  Future<void> remove(StorageKey key) async {
    await _preferences.remove(key.key);
  }
}
