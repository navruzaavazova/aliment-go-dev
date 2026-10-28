import 'package:cases/data/service/cases_local_reset.dart';
import 'package:cases/data/storage/cases_storage_key.dart';
import 'package:common_base/storage.dart';
import 'package:flutter_test/flutter_test.dart';

class _MemoryLocalStorage implements LocalStorage {
  final Map<String, Object> values = {};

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

void main() {
  test('свёрнутость «Завершённых» стёрта, чужие ключи целы', () async {
    final storage = _MemoryLocalStorage()
      ..values[CasesStorageKey.archivedCollapsed.key] = false
      ..values['auth_consent_version'] = '1';

    await CasesLocalReset(localStorage: storage).clear();

    expect(storage.values, <String, Object>{'auth_consent_version': '1'});
  });
}
