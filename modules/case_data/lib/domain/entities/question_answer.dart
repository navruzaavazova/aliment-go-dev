import 'package:alimony_core/alimony_core.dart';
import 'package:equatable/equatable.dart';

/// Ответ на вопрос банка — элемент `answers` хода (`Answer` контракта).
///
/// Значения — `value` вариантов банка, ПДн в них нет (`x-pii: false`), кроме
/// [FieldsAnswerValue]: название и адрес работодателя — ПДн (D66).
/// В логи ответы не пишутся.
class QuestionAnswer extends Equatable {
  const QuestionAnswer({required this.questionId, required this.value});

  /// `q<блок>_<номер>` по нумерации клиента.
  final String questionId;

  final AnswerValue value;

  @override
  List<Object?> get props => [questionId, value];
}

/// Значение ответа (`AnswerValue` контракта). Форма зависит от типа вопроса;
/// клиент отвечает на `single`, `multi` (AG-0014), `fields` и `single`
/// с раскрытием (D66).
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

/// `fields` — значения по `Question.fields[].key`; пустое поле — `null`.
/// **ПДн** (`x-pii: true`, работодатель).
class FieldsAnswerValue extends AnswerValue {
  const FieldsAnswerValue(this.values);

  final Map<String, String?> values;

  @override
  List<Object?> get props => [values];
}

/// `single` с раскрытием — `FollowUpAnswer` контракта: [status] — `yes`,
/// `no` или `unknown`, [period] есть только при `yes` (D66).
class FollowUpAnswerValue extends AnswerValue {
  const FollowUpAnswerValue({required this.status, this.period});

  final String status;
  final YearPeriod? period;

  @override
  List<Object?> get props => [status, period];
}

/// «Не знаю» у вопроса без варианта `unknown` — `null` в JSON (D44).
class NullAnswerValue extends AnswerValue {
  const NullAnswerValue();

  @override
  List<Object?> get props => [];
}
