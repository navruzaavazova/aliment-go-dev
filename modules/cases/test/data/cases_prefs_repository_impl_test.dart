import 'package:cases/data/repository/cases_prefs_repository_impl.dart';
import 'package:common_base/storage.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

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

class _MockLogger extends Mock implements Logger {}

void main() {
  test('«Завершённые» свёрнуты по умолчанию, выбор запоминается', () async {
    final prefs = CasesPrefsRepositoryImpl(
      storage: _MemoryLocalStorage(),
      logger: _MockLogger(),
    );

    expect(prefs.isArchivedCollapsed, isTrue);

    await prefs.setArchivedCollapsed(isCollapsed: false);

    expect(prefs.isArchivedCollapsed, isFalse);
  });
}
