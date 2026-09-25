import 'package:equatable/equatable.dart';
import 'package:json_annotation/json_annotation.dart';

part 'answer_choice.g.dart';

/// Выбор на карточке вопроса S7: отмеченные варианты или «Не знаю».
///
/// Не ответ хода: во что превращается «Не знаю» — `unknown` или `null`, —
/// решается при отправке по банку вопросов (AG-0014).
@JsonSerializable()
class AnswerChoice extends Equatable {
  /// Для генератора: разбор черновика.
  const AnswerChoice({required this.values, required this.isUnknown});

  /// Отмеченные варианты: у `single` — один, у `multi` — сколько угодно.
  const AnswerChoice.values(this.values) : isUnknown = false;

  /// «Не знаю».
  const AnswerChoice.unknown() : values = const {}, isUnknown = true;

  factory AnswerChoice.fromJson(Map<String, dynamic> json) =>
      _$AnswerChoiceFromJson(json);

  /// `value` отмеченных вариантов.
  final Set<String> values;

  final bool isUnknown;

  /// Карточка отвечена: есть вариант или «Не знаю».
  bool get isAnswered => isUnknown || values.isNotEmpty;

  Map<String, dynamic> toJson() => _$AnswerChoiceToJson(this);

  @override
  List<Object?> get props => [values, isUnknown];
}
