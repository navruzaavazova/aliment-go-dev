part of 'questions_bloc.dart';

/// Состояния S7.
enum QuestionsPhase {
  /// Ход и банк вопросов грузятся.
  loading,

  /// Карточки вопросов.
  questions,

  /// Вопросы не показать: нет сети, банк не загрузился, ни одного вопроса
  /// раунда нет в банке — «Повторить» и «Вернуться к делу».
  error,
}

/// Состояние S7.
class QuestionsState extends Equatable {
  const QuestionsState({
    required this.target,
    this.phase = QuestionsPhase.loading,
    this.round = 1,
    this.questions = const [],
    this.choices = const {},
    this.isSubmitting = false,
  });

  /// Ход с `need_info`, на вопросы которого отвечают.
  final TurnTarget target;

  final QuestionsPhase phase;

  /// Номер раунда, 1–3.
  final int round;

  /// Вопросы раунда в порядке модели.
  final List<Question> questions;

  /// Выбор по `question_id`; вопроса без ответа в словаре нет.
  final Map<String, AnswerChoice> choices;

  /// Ответы уходят: выбор не меняется, «Продолжить» с индикатором.
  final bool isSubmitting;

  bool get isLoading => phase == QuestionsPhase.loading;

  bool get hasError => phase == QuestionsPhase.error;

  /// «Продолжить» активна: у каждого вопроса есть ответ или «Не знаю».
  bool get canSubmit =>
      phase == QuestionsPhase.questions &&
      !isSubmitting &&
      questions.every((question) => choices[question.id]?.isAnswered ?? false);

  QuestionsState copyWith({
    QuestionsPhase? phase,
    int? round,
    List<Question>? questions,
    Map<String, AnswerChoice>? choices,
    bool? isSubmitting,
  }) => QuestionsState(
    target: target,
    phase: phase ?? this.phase,
    round: round ?? this.round,
    questions: questions ?? this.questions,
    choices: choices ?? this.choices,
    isSubmitting: isSubmitting ?? this.isSubmitting,
  );

  @override
  List<Object?> get props => <Object?>[
    target,
    phase,
    round,
    questions,
    choices,
    isSubmitting,
  ];
}
