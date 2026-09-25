import 'package:equatable/equatable.dart';
import 'package:json_annotation/json_annotation.dart';

/// Вопрос банка (`Question` контракта). Формулировки — клиента 🔒,
/// ПДн в банке нет.
///
/// `ask_when` не маппится: это подсказка модели, клиенту она не нужна.
class Question extends Equatable {
  const Question({
    required this.id,
    required this.block,
    required this.text,
    required this.type,
    required this.options,
    required this.field,
  });

  /// `q<блок>_<номер>` по нумерации клиента (D18).
  final String id;

  final String block;
  final String text;
  final QuestionType type;

  /// Варианты `single` и `multi`; у остальных типов — пусто.
  final List<QuestionOption> options;

  /// Путь в `facts`, куда ложится ответ (`debtor_profile.employment`).
  final String field;

  @override
  List<Object?> get props => [id, block, text, type, options, field];
}

/// Вариант ответа: [value] уходит в ответ хода, [label] — на экран.
class QuestionOption extends Equatable {
  const QuestionOption({required this.value, required this.label});

  final String value;
  final String label;

  @override
  List<Object?> get props => [value, label];
}

/// Тип ответа. Клиент рисует поля только для [single] и [multi]; остальные —
/// карточкой с единственным «Не знаю» (AG-0014, docs/followups.md §12).
enum QuestionType {
  @JsonValue('single')
  single,

  @JsonValue('multi')
  multi,

  @JsonValue('text')
  text,

  @JsonValue('number')
  number,

  @JsonValue('date')
  date,

  @JsonValue('period')
  period,

  @JsonValue('region')
  region,

  /// Значение, которого нет в контракте этой версии: разбор не падает (D15),
  /// вопрос показывается как неподдерживаемый.
  unknown;

  /// Есть поле ввода: выбор из вариантов.
  bool get isSupported => this == single || this == multi;
}
