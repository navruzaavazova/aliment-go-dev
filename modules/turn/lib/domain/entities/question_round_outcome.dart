import 'package:case_data/case_data.dart';
import 'package:equatable/equatable.dart';
import 'package:turn/domain/entities/answer_choice.dart';
import 'package:turn/domain/entities/question.dart';

/// Что показать на S7 по ходу.
sealed class QuestionRoundOutcome extends Equatable {
  const QuestionRoundOutcome();
}

/// Раунд вопросов: вопросы банка в порядке модели и выбор из черновика.
class QuestionRound extends QuestionRoundOutcome {
  const QuestionRound({
    required this.round,
    required this.questions,
    this.choices = const {},
  });

  /// Номер раунда, 1–3.
  final int round;

  final List<Question> questions;

  /// Выбор из черновика по `question_id` — только по вопросам раунда
  /// и только существующие в банке варианты.
  final Map<String, AnswerChoice> choices;

  @override
  List<Object?> get props => [round, questions, choices];
}

/// Ход больше не ждёт ответов — отменён, упал или уже с другим итогом
/// (ответили с другого устройства). S7 ведёт к делу.
class QuestionRoundGone extends QuestionRoundOutcome {
  const QuestionRoundGone(this.status);

  /// Текущий статус хода — для лога и будущей маршрутизации.
  final TurnStatus status;

  @override
  List<Object?> get props => [status];
}
