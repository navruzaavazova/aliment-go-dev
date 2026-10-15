import 'package:common_base/storage.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:mocktail/mocktail.dart';

/// `LocalStorage` в памяти: кэш банка и черновик ответов гоняются
/// по-настоящему, а не против моков.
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

class MockLogger extends Mock implements Logger {}

/// `SecureStorage` в памяти: поля черновика ответов (D66) гоняются
/// по-настоящему, с очередью записей.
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

/// Часы с фиксированным «сейчас»: граница года периода не плывёт.
class FixedClock implements AppClock {
  const FixedClock(this.moment);

  final DateTime moment;

  @override
  DateTime now() => moment;
}
