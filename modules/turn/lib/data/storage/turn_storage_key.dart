import 'package:common_base/storage.dart';

/// Ключи хранилищ модуля turn. ПДн в них нет — только `LocalStorage`.
enum TurnStorageKey implements StorageKey {
  /// Кэш банка вопросов — ответ `/question-bank` одной JSON-строкой.
  questionBank('turn_question_bank'),

  /// Черновик ответов S7 — один, последнего хода с вопросами.
  answersDraft('turn_answers_draft');

  const TurnStorageKey(this.key);

  @override
  final String key;
}
