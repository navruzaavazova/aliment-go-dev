import 'package:common_base/storage.dart';

/// Ключи хранилищ справочников. ПДн в них нет — только `LocalStorage`.
enum ReferenceStorageKey implements StorageKey {
  /// Кэш банка вопросов — ответ `/question-bank` одной JSON-строкой.
  /// Строка ключа — со времён модуля `turn` (AG-0014): смена потеряла бы
  /// кэш у тех, кто уже ставил приложение.
  questionBank('turn_question_bank'),

  /// Кэш каталога документов — ответ `/catalog` одной JSON-строкой.
  catalog('reference_catalog');

  const ReferenceStorageKey(this.key);

  @override
  final String key;
}
