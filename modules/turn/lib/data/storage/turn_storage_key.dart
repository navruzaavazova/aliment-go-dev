import 'package:common_base/storage.dart';

/// Ключи хранилищ модуля turn.
enum TurnStorageKey implements StorageKey {
  // `turn_question_bank` — ключ кэша банка вопросов — с AG-0015 у
  // `ReferenceStorageKey` модуля `reference`.

  /// Черновик ответов S7 — один, последнего хода с вопросами. `LocalStorage`:
  /// варианты и период, ПДн нет.
  answersDraft('turn_answers_draft'),

  /// Поля карточек `fields` того же черновика — название и адрес
  /// работодателя, ПДн (D66). `SecureStorage`.
  answerFields('turn_answer_fields');

  const TurnStorageKey(this.key);

  @override
  final String key;
}
