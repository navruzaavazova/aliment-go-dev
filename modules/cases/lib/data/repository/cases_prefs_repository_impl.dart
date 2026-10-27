import 'package:cases/data/storage/cases_storage_key.dart';
import 'package:cases/domain/repository_interfaces/cases_prefs_repository.dart';
import 'package:common_base/storage.dart';
import 'package:core_contracts/core_contracts.dart';

/// Настройки S2 в [LocalStorage]. Сбой записи — в лог: это удобство,
/// а не данные.
class CasesPrefsRepositoryImpl implements CasesPrefsRepository {
  const CasesPrefsRepositoryImpl({
    required this._storage,
    required this._logger,
  });

  final LocalStorage _storage;
  final Logger _logger;

  @override
  bool get isArchivedCollapsed =>
      _storage.getBool(CasesStorageKey.archivedCollapsed) ?? true;

  @override
  Future<void> setArchivedCollapsed({required bool isCollapsed}) async {
    try {
      await _storage.setBool(CasesStorageKey.archivedCollapsed, isCollapsed);
    } on Object catch (error, stackTrace) {
      _logger.error(
        error,
        stackTrace,
        message: 'Свёрнутость «Завершённых» не записана',
      );
    }
  }
}
