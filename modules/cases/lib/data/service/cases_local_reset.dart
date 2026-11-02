import 'package:cases/data/storage/cases_storage_key.dart';
import 'package:common_base/services.dart';
import 'package:common_base/storage.dart';

/// Свёрнутость «Завершённых» стирается вместе с сессией (D71): после выхода
/// устройство — как у нового гостя.
///
/// Собирается в корне приложения из его хранилищ. Образец — `CaseLocalReset`.
class CasesLocalReset implements LocalDataReset {
  const CasesLocalReset({required this._localStorage});

  final LocalStorage _localStorage;

  @override
  Future<void> clear() =>
      _localStorage.remove(CasesStorageKey.archivedCollapsed);
}
