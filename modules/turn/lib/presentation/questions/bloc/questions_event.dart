part of 'questions_bloc.dart';

sealed class QuestionsEvent extends BaseEvent {
  const QuestionsEvent();
}

/// Загрузить раунд: экран открыт или «Повторить» на ошибке.
final class QuestionsRequested extends QuestionsEvent {
  const QuestionsRequested();
}

/// Вариант вопроса с одним ответом.
final class QuestionSingleSelected extends QuestionsEvent {
  const QuestionSingleSelected({required this.questionId, required this.value});

  final String questionId;

  /// `value` варианта из банка.
  final String value;
}

/// Вариант вопроса с несколькими ответами — отметить или снять.
final class QuestionMultiToggled extends QuestionsEvent {
  const QuestionMultiToggled({required this.questionId, required this.value});

  final String questionId;
  final String value;
}

/// «Не знаю».
final class QuestionUnknownTapped extends QuestionsEvent {
  const QuestionUnknownTapped(this.questionId);

  final String questionId;
}

/// «Выбрать» — снять «Не знаю», вопрос снова без ответа.
final class QuestionChooseTapped extends QuestionsEvent {
  const QuestionChooseTapped(this.questionId);

  final String questionId;
}

/// «Продолжить».
final class QuestionsSubmitTapped extends QuestionsEvent {
  const QuestionsSubmitTapped();
}

/// «Назад» в шапке, системная «назад», «Вернуться к делу» на ошибке.
final class QuestionsBackTapped extends QuestionsEvent {
  const QuestionsBackTapped();
}
