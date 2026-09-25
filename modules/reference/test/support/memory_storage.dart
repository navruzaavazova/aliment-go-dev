import 'dart:convert';

import 'package:common_base/storage.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:mocktail/mocktail.dart';

/// `LocalStorage` в памяти: кэш справочника гоняется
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

/// Часы с заданным «сейчас».
class FixedClock implements AppClock {
  FixedClock(this.moment);

  DateTime moment;

  @override
  DateTime now() => moment;
}

/// Кэш справочника в формате `JsonCache`: ответ сервера и время получения.
String cacheEnvelope(
  Map<String, dynamic> value, {
  required DateTime fetchedAt,
}) => jsonEncode({
  'fetched_at': fetchedAt.toUtc().toIso8601String(),
  'value': value,
});
