import 'package:case_data/case_data.dart';
import 'package:equatable/equatable.dart';
import 'package:reference/reference.dart';
import 'package:turn/domain/entities/answer_choice.dart';
import 'package:turn/domain/entities/answered_fact.dart';

/// Что показать на S7 по ходу.
sealed class QuestionRoundOutcome extends Equatable {
  const QuestionRoundOutcome();
}

/// Раунд вопросов: вопросы банка в порядке модели и выбор из черновика.
///
/// Вопросы спецблока (D74) — с [block]: шапка «{Блок} · вопросы», ответ —
/// ход блока. Вход из S8 — без хода: вопросы блока из банка без отвеченных
/// в `facts` ([hasSkipped] — плашка «Часть ответов уже есть в анкете»).
class QuestionRound extends QuestionRoundOutcome {
  const QuestionRound({
    required this.round,
    required this.questions,
    this.choices = const {},
    this.blockId,
    this.block,
    this.answeredInFacts = const {},
    this.hasSkipped = false,
    this.onDemand = const {},
  });

  /// Номер раунда, 1–3; у вопросов блока без хода — 1, на экран не идёт.
  final int round;

  /// Все вопросы, в том числе скрытые `show_if`: что видно, решает выбор.
  final List<Question> questions;

  /// Выбор из черновика по `question_id` — только по вопросам раунда
  /// и только существующие в банке варианты. У «Пройти заново» без
  /// черновика — прежние ответы из `facts`.
  final Map<String, AnswerChoice> choices;

  /// Спецблок вопросов — ответ уходит ходом блока; `null` — обычный раунд.
  final String? blockId;

  /// Блок [blockId] из банка — название в шапке; `null` — обычный раунд
  /// или блока нет в банке этой версии (шапка раунда, ход — всё равно
  /// блока).
  final QuestionBlock? block;

  /// Вопросы блока, отвеченные в `facts` и не заданные в этом раунде, —
  /// для `show_if` зависимых (architecture §7.4, правило 2). У раунда
  /// модели с `block_id` — тоже: модель спрашивает только неотвеченное.
  final Map<String, AnsweredFact> answeredInFacts;

  /// Часть вопросов блока отброшена: ответ есть в `facts`.
  final bool hasSkipped;

  /// Вопросы блока «по кнопке» (`on_demand`, D89) по id — для исключения
  /// `show_if` (`BlockQuestionRules.visibleQuestions`).
  final Map<String, Question> onDemand;

  @override
  List<Object?> get props => [
    round,
    questions,
    choices,
    blockId,
    block,
    answeredInFacts,
    hasSkipped,
    onDemand,
  ];
}

/// На вопросы блока [blockId] уже ответили в `facts` — S7 пропускается,
/// сразу ход блока без ответов и S6 (D74).
class BlockAllAnswered extends QuestionRoundOutcome {
  const BlockAllAnswered(this.blockId);

  final String blockId;

  @override
  List<Object?> get props => [blockId];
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
