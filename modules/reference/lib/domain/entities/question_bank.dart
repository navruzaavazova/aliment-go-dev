import 'package:equatable/equatable.dart';
import 'package:reference/domain/entities/question.dart';

/// Банк вопросов (`QuestionBank` контракта): модель возвращает только id
/// вопросов (D8), текст и варианты S7 берёт отсюда.
class QuestionBank extends Equatable {
  QuestionBank({required this.version, required List<Question> questions})
    : questions = List.unmodifiable(questions);

  /// Версия банка на сервере — ключ кэша на устройстве.
  final String version;

  final List<Question> questions;

  /// Вопрос по id; `null` — в этой версии банка его нет. Перебор, а не
  /// индекс: вопросов — десятки, раунд спрашивает не больше четырёх.
  Question? operator [](String id) {
    for (final question in questions) {
      if (question.id == id) return question;
    }

    return null;
  }

  @override
  List<Object?> get props => [version, questions];
}
