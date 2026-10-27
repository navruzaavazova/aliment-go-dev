import 'package:common_base/storage.dart';

/// Ключи хранилищ списка дел.
enum CasesStorageKey implements StorageKey {
  /// «Завершённые» свёрнуты — `LocalStorage`, ПДн нет (AG-0031).
  archivedCollapsed('cases_archived_collapsed');

  const CasesStorageKey(this.key);

  @override
  final String key;
}
