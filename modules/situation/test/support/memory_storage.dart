import 'package:common_base/services.dart';
import 'package:common_base/storage.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:mocktail/mocktail.dart';

/// `SecureStorage` в памяти: репозиторий черновиков гоняется по-настоящему,
/// с конвертом и очередью записей, а не против моков.
class MemorySecureStorage implements SecureStorage {
  final Map<String, String> values = {};

  @override
  Future<String?> getValue(StorageKey key) async => values[key.key];

  @override
  Future<void> setValue(StorageKey key, String value) async =>
      values[key.key] = value;

  @override
  Future<void> deleteValue(StorageKey key) async => values.remove(key.key);
}

class MemoryLocalStorage implements LocalStorage {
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

/// Предсказуемые id: `uuid-1`, `uuid-2`, …
class SequentialUuid implements UuidGenerator {
  int _next = 0;

  @override
  String v4() => 'uuid-${++_next}';
}

class MockLogger extends Mock implements Logger {}
