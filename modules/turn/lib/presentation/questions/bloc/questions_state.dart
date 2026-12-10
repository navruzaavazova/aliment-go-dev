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
    this.today,
    this.phase = QuestionsPhase.loading,
    this.round = 1,
    this.questions = const [],
    this.choices = const {},
    this.blockId,
    this.block,
    this.answeredInFacts = const {},
    this.hasSkipped = false,
    this.onDemand = const {},
    this.isSubmitting = false,
    this.showErrors = false,
  });

  /// Раунд хода с `need_info` или вопросы спецблока (D74).
  final QuestionsTarget target;

  /// Год «сегодня» — граница периода раскрытия (D66).
  final int currentYear;

  /// «Сегодня» — граница даты и месяца раскрытия (D74); `null` — конец
  /// [currentYear].
  final DateTime? today;

  final QuestionsPhase phase;

  /// Номер раунда, 1–3.
  final int round;

  /// Вопросы раунда в порядке модели, у блока — в порядке банка; в том
  /// числе скрытые `show_if` — видимые в [visibleQuestions].
  final List<Question> questions;

  /// Выбор по `question_id`; вопроса без ответа в словаре нет.
  final Map<String, AnswerChoice> choices;

  /// Спецблок: ответ — ход блока; `null` — обычный раунд.
  final String? blockId;

  /// Блок [blockId] из банка — шапка «{Блок} · вопросы»; `null` — шапка
  /// раунда.
  final QuestionBlock? block;

  /// Вопросы блока, отвеченные в `facts`, — для `show_if`.
  final Map<String, AnsweredFact> answeredInFacts;

  /// Часть вопросов блока отброшена — плашка «Часть ответов уже есть
  /// в анкете».
  final bool hasSkipped;

  /// Вопросы блока «по кнопке» по id — для исключения `show_if` (D89).
  final Map<String, Question> onDemand;

  /// Ответы уходят: выбор не меняется, «Продолжить» с индикатором.
  final bool isSubmitting;

  /// «Продолжить» уже нажимали: ошибки видны и пересчитываются на каждое
  /// изменение (D66).
  final bool showErrors;

  bool get isLoading => phase == QuestionsPhase.loading;

  /// Вопросы блока открыты из S8, без хода (D74).
  bool get isBlockEntry => target is BlockQuestionsTarget;

  bool get hasError => phase == QuestionsPhase.error;

  /// «Продолжить» активна всегда, пока вопросы на экране и ответы не
  /// уходят: неполные ответы — ошибки по нажатию (D66).
  bool get canSubmit => phase == QuestionsPhase.questions && !isSubmitting;

  /// Вопросы, которые видны при текущем выборе (`show_if`, D74).
  List<Question> get visibleQuestions => BlockQuestionRules.visibleQuestions(
    questions,
    choices.selectedValues,
    answeredInFacts: answeredInFacts,
    onDemand: onDemand,
  );

  /// Вопросы шага-отметки, скрытые `show_if` при текущем выборе, — уходят
  /// `null` и стирают прежний ответ (D89); у остальных входов — пусто.
  List<Question> get clearedQuestions {
    final target = this.target;
    if (target is! BlockQuestionsTarget || !target.isAsk) return const [];

    final visible = visibleQuestions.toSet();

    return [
      for (final question in questions)
        if (!visible.contains(question)) question,
    ];
  }

  /// Ошибки ответов по `question_id` — по видимым вопросам, все, видны
  /// они или нет.
  Map<String, QuestionAnswerError> get errors => {
    for (final question in visibleQuestions)
      question.id: ?AnswerChoiceValidator.validate(
        question,
        choices[question.id],
        currentYear: currentYear,
        today: today,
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
    String? blockId,
    QuestionBlock? block,
    Map<String, AnsweredFact>? answeredInFacts,
    bool? hasSkipped,
    Map<String, Question>? onDemand,
    bool? isSubmitting,
    bool? showErrors,
  }) => QuestionsState(
    target: target,
    currentYear: currentYear,
    today: today,
    phase: phase ?? this.phase,
    round: round ?? this.round,
    questions: questions ?? this.questions,
    choices: choices ?? this.choices,
    blockId: blockId ?? this.blockId,
    block: block ?? this.block,
    answeredInFacts: answeredInFacts ?? this.answeredInFacts,
    hasSkipped: hasSkipped ?? this.hasSkipped,
    onDemand: onDemand ?? this.onDemand,
    isSubmitting: isSubmitting ?? this.isSubmitting,
    showErrors: showErrors ?? this.showErrors,
  );

  @override
  List<Object?> get props => <Object?>[
    target,
    currentYear,
    today,
    phase,
    round,
    questions,
    choices,
    blockId,
    block,
    answeredInFacts,
    hasSkipped,
    onDemand,
    isSubmitting,
    showErrors,
  ];
}
