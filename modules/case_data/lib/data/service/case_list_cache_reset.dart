import 'package:case_data/data/storage/case_list_cache.dart';
import 'package:common_base/services.dart';
import 'package:common_base/storage.dart';
import 'package:core_contracts/core_contracts.dart';

/// Кэш списка дел (Д-104, D70). Отдельно от [LocalDataReset] остальных
/// данных дела: при 401 он стирается сразу, а черновики ждут сверки
/// аккаунта на входе.
///
/// Собирается в корне приложения из его хранилищ.
class CaseListCacheReset implements LocalDataReset {
  CaseListCacheReset({
    required SecureStorage secureStorage,
    required Logger logger,
  }) : _cache = CaseListCache(storage: secureStorage, logger: logger);

  final CaseListCache _cache;

  @override
  Future<void> clear() => _cache.clear();
}
