import 'package:equatable/equatable.dart';
import 'package:reference/reference.dart';

/// Вопрос блока, отброшенный как отвеченный в `facts` (architecture §7.4,
/// правило 1), и значения его поля — по ним `show_if` зависимых, а его
/// собственный `show_if` — звено цепочки «целевой скрыт — зависимый скрыт».
class AnsweredFact extends Equatable {
  AnsweredFact({required this.question, required Iterable<String> values})
    : values = Set.unmodifiable(values);

  final Question question;
  final Set<String> values;

  @override
  List<Object?> get props => [question, values];
}
