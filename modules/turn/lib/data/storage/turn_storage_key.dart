import 'package:common_base/storage.dart';

/// Ключи хранилищ модуля turn. ПДн в них нет — только `LocalStorage`.
enum TurnStorageKey implements StorageKey {
  // `turn_question_bank` — ключ кэша банка вопросов — с AG-0015 у
  // `ReferenceStorageKey` модуля `reference`.

  /// Черновик ответов S7 — один, последнего хода с вопросами.
  answersDraft('turn_answers_draft');

  const TurnStorageKey(this.key);

  @override
  final String key;
}
