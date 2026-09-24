import 'package:equatable/equatable.dart';

/// Ответ на вопрос банка — элемент `answers` хода (`Answer` контракта).
///
/// Значения — `value` вариантов банка, ПДн в них нет (`x-pii: false`).
class QuestionAnswer extends Equatable {
  const QuestionAnswer({required this.questionId, required this.value});

  /// `q<блок>_<номер>` по нумерации клиента.
  final String questionId;

  final AnswerValue value;

  @override
  List<Object?> get props => [questionId, value];
}

/// Значение ответа (`AnswerValue` контракта). Форма зависит от типа вопроса;
/// клиент отвечает только на `single` и `multi` (AG-0014).
///
/// Что значит «Не знаю» — `unknown` из вариантов или `null` — решает слой
/// с банком вопросов: сюда приходит готовое значение.
sealed class AnswerValue extends Equatable {
  const AnswerValue();
}

/// `single` — `value` выбранного варианта, в том числе `unknown`.
class StringAnswerValue extends AnswerValue {
  const StringAnswerValue(this.value);

  final String value;

  @override
  List<Object?> get props => [value];
}

/// `multi` — `value` отмеченных вариантов.
class StringListAnswerValue extends AnswerValue {
  const StringListAnswerValue(this.values);

  final List<String> values;

  @override
  List<Object?> get props => [values];
}

/// «Не знаю» у вопроса без варианта `unknown` — `null` в JSON (D44).
class NullAnswerValue extends AnswerValue {
  const NullAnswerValue();

  @override
  List<Object?> get props => [];
}
