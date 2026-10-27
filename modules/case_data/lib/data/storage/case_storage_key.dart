import 'package:common_base/storage.dart';

/// Ключи хранилищ домена дела.
enum CaseStorageKey implements StorageKey {
  /// Отметки «последнее открытое» — `LocalStorage`: id дела и время,
  /// ПДн нет (D68).
  visits('case_visits'),

  /// Дела, перенесённые из гостевого режима и ещё не открытые, —
  /// `LocalStorage`: только id (D69).
  transferred('case_transferred'),

  /// Последний ответ `listCases` — `SecureStorage`: в нём имя должника
  /// и своё название дела, ПДн (Д-104, D70). Дела целиком не кэшируются.
  casesCache('case_list_cache');

  const CaseStorageKey(this.key);

  @override
  final String key;
}
