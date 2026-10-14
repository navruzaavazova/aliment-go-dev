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
    required this.currentYear,
    this.phase = QuestionsPhase.loading,
    this.round = 1,
    this.questions = const [],
    this.choices = const {},
    this.isSubmitting = false,
    this.showErrors = false,
  });

  /// Ход с `need_info`, на вопросы которого отвечают.
  final TurnTarget target;

  /// Год «сегодня» — граница периода раскрытия (D66).
  final int currentYear;

  final QuestionsPhase phase;

  /// Номер раунда, 1–3.
  final int round;

  /// Вопросы раунда в порядке модели.
  final List<Question> questions;

  /// Выбор по `question_id`; вопроса без ответа в словаре нет.
  final Map<String, AnswerChoice> choices;

  /// Ответы уходят: выбор не меняется, «Продолжить» с индикатором.
  final bool isSubmitting;

  /// «Продолжить» уже нажимали: ошибки видны и пересчитываются на каждое
  /// изменение (D66).
  final bool showErrors;

  bool get isLoading => phase == QuestionsPhase.loading;

  bool get hasError => phase == QuestionsPhase.error;

  /// «Продолжить» активна всегда, пока вопросы на экране и ответы не
  /// уходят: неполные ответы — ошибки по нажатию (D66).
  bool get canSubmit => phase == QuestionsPhase.questions && !isSubmitting;

  /// Ошибки ответов по `question_id` — все, видны они или нет.
  Map<String, QuestionAnswerError> get errors => {
    for (final question in questions)
      question.id: ?AnswerChoiceValidator.validate(
        question,
        choices[question.id],
        currentYear: currentYear,
      ),
  };

  /// Ошибки, которые видны: после первого «Продолжить».
  Map<String, QuestionAnswerError> get visibleErrors =>
      showErrors ? errors : const {};

  QuestionsState copyWith({
    QuestionsPhase? phase,
    int? round,
    List<Question>? questions,
    Map<String, AnswerChoice>? choices,
    bool? isSubmitting,
    bool? showErrors,
  }) => QuestionsState(
    target: target,
    currentYear: currentYear,
    phase: phase ?? this.phase,
    round: round ?? this.round,
    questions: questions ?? this.questions,
    choices: choices ?? this.choices,
    isSubmitting: isSubmitting ?? this.isSubmitting,
    showErrors: showErrors ?? this.showErrors,
  );

  @override
  List<Object?> get props => <Object?>[
    target,
    currentYear,
    phase,
    round,
    questions,
    choices,
    isSubmitting,
    showErrors,
  ];
}
