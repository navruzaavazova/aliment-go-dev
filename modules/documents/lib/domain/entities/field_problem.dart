import 'package:equatable/equatable.dart';

/// Почему поле S9 не годится. Тексты — у экрана.
sealed class FieldProblem extends Equatable {
  const FieldProblem();

  @override
  List<Object?> get props => [];
}

/// Обязательное поле пустое.
final class FieldEmpty extends FieldProblem {
  const FieldEmpty();
}

/// Значение не по виду ввода: не дата, не число.
final class FieldBadFormat extends FieldProblem {
  const FieldBadFormat();
}

/// Бэкенд не принял значение (`422`): [message] — его текст у поля,
/// `null` — текста не прислал.
final class FieldRejected extends FieldProblem {
  const FieldRejected(this.message);

  final String? message;

  @override
  List<Object?> get props => [message];
}
