import 'package:common_base/storage.dart';

/// Ключи хранилищ домена дела.
enum CaseStorageKey implements StorageKey {
  /// Отметки «последнее открытое» — `LocalStorage`: id дела и время,
  /// ПДн нет (D68).
  visits('case_visits');

  const CaseStorageKey(this.key);

  @override
  final String key;
}
