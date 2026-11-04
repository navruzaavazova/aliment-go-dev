import 'package:equatable/equatable.dart';
import 'package:reference/domain/entities/question.dart';
import 'package:reference/domain/entities/question_block.dart';

/// Банк вопросов (`QuestionBank` контракта): модель возвращает только id
/// вопросов (D8), текст и варианты S7 берёт отсюда.
class QuestionBank extends Equatable {
  QuestionBank({
    required this.version,
    required List<Question> questions,
    List<QuestionBlock> blocks = const [],
  }) : questions = List.unmodifiable(questions),
       blocks = List.unmodifiable(
         List<QuestionBlock>.of(blocks)
           ..sort((a, b) => a.order.compareTo(b.order)),
       );

  /// Версия банка на сервере — ключ кэша на устройстве.
  final String version;

  final List<Question> questions;

  /// Справочник спецблоков по `order` (D74); у банка до v2 — пусто.
  final List<QuestionBlock> blocks;

  /// Вопрос по id; `null` — в этой версии банка его нет. Перебор, а не
  /// индекс: вопросов — десятки, раунд спрашивает не больше четырёх.
  Question? operator [](String id) {
    for (final question in questions) {
      if (question.id == id) return question;
    }

    return null;
  }

  /// Блок по id; `null` — в этой версии банка его нет: блок не показывается.
  QuestionBlock? block(String? id) {
    for (final block in blocks) {
      if (block.id == id) return block;
    }

    return null;
  }

  /// Вопросы блока [blockId] в порядке банка.
  List<Question> questionsOf(String blockId) => [
    for (final question in questions)
      if (question.block == blockId) question,
  ];

  @override
  List<Object?> get props => [version, questions, blocks];
}
