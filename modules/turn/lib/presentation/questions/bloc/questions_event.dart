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

/// Поле карточки `fields` изменено (D66).
final class QuestionFieldChanged extends QuestionsEvent {
  const QuestionFieldChanged({
    required this.questionId,
    required this.key,
    required this.text,
  });

  final String questionId;

  /// `key` поля из банка.
  final String key;

  /// Текст как введён.
  final String text;
}

/// Период раскрытия изменён — «С года» и «По год» (D66) или «С месяца»
/// и «По месяц» (D74) как введены, «По сегодня» (D67).
final class QuestionPeriodChanged extends QuestionsEvent {
  const QuestionPeriodChanged({
    required this.questionId,
    required this.from,
    required this.to,
    this.toToday = false,
  });

  final String questionId;
  final String from;
  final String to;
  final bool toToday;
}

/// Дата раскрытия `date` изменена — как введена, `дд.мм.гггг` (D74).
final class QuestionDateChanged extends QuestionsEvent {
  const QuestionDateChanged({required this.questionId, required this.text});

  final String questionId;
  final String text;
}

/// Текст раскрытия `text` изменён (D74). ПДн — в лог не пишется.
final class QuestionTextChanged extends QuestionsEvent {
  const QuestionTextChanged({required this.questionId, required this.text});

  final String questionId;
  final String text;
}

/// Вариант вопроса с несколькими ответами — отметить или снять.
/// Исключающий вариант снимает остальные, любой другой — его (D66).
final class QuestionMultiToggled extends QuestionsEvent {
  const QuestionMultiToggled({required this.questionId, required this.value});

  final String questionId;
  final String value;
}

/// «Не знаю». У переключателя (поля, «Ничего из этого») повторное
/// нажатие снимает отметку (D66).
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
/// У вопросов блока из S8 — назад на S8.
final class QuestionsBackTapped extends QuestionsEvent {
  const QuestionsBackTapped();
}
