import 'dart:async';

import 'package:app_update/app_update.dart';
import 'package:common_base/services.dart';
import 'package:common_base/storage.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:mocktail/mocktail.dart';

class MemoryLocalStorage implements LocalStorage {
  final Map<String, Object> values = {};

  /// Ошибка на запись — проверка, что сбой хранилища блок не ломает.
  Error? writeError;

  @override
  bool? getBool(StorageKey key) => values[key.key] as bool?;

  @override
  Future<void> setBool(StorageKey key, bool value) async =>
      values[key.key] = value;

  @override
  String? getString(StorageKey key) => values[key.key] as String?;

  @override
  Future<void> setString(StorageKey key, String value) async {
    final error = writeError;
    if (error != null) throw error;

    values[key.key] = value;
  }

  @override
  Future<void> remove(StorageKey key) async => values.remove(key.key);
}

/// Вердикт, которым тест управляет руками.
class FakeUpgradeRequirement implements UpgradeRequirement {
  FakeUpgradeRequirement({this.isRequired = false});

  final StreamController<bool> _changes = StreamController<bool>.broadcast(
    sync: true,
  );

  @override
  bool isRequired;

  @override
  Stream<bool> get changes => _changes.stream;

  /// Сервер ответил `426`.
  void raise() => _set(isRequired: true);

  /// Сервер принял версию.
  void accept() => _set(isRequired: false);

  void _set({required bool isRequired}) {
    this.isRequired = isRequired;
    _changes.add(isRequired);
  }
}

class MockLogger extends Mock implements Logger {}

class MockAppUrlLauncher extends Mock implements AppUrlLauncher {}
