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
    this.fields = const [],
    this.followUp,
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

  /// Поля карточки [QuestionType.fields]; у остальных типов — пусто (D66).
  final List<QuestionField> fields;

  /// Раскрытие под вариантом `single` (D66); у остальных — `null`.
  final QuestionFollowUp? followUp;

  /// Ключи, запрещённые у `fields`: они у других форм ответа (D66).
  static const Set<String> _reservedFieldKeys = {
    'status',
    'period',
    'from',
    'to',
  };

  /// Приложение рисует поля ввода: варианты `single` и `multi` или поля
  /// `fields`. Остальное — карточкой с единственным «Не знаю» (AG-0014).
  ///
  /// Раскрытие, которое приложение не умеет показать, — тоже без ввода: поле
  /// `facts` ждёт объект, и строка варианта в него не годится (ревью
  /// AG-0027). `fields` с ключом другой формы ответа — так же.
  bool get isAnswerable => switch (type) {
    QuestionType.single => followUp == null || supportedFollowUp != null,
    QuestionType.multi => true,
    QuestionType.fields =>
      fields.isNotEmpty &&
          !fields.any((field) => _reservedFieldKeys.contains(field.key)),
    _ => false,
  };

  /// Раскрытие, которое приложение умеет показать: у `single`, известного
  /// вида и на значение из вариантов. Иначе `null`, а вопрос с [followUp] —
  /// без ввода ([isAnswerable]).
  QuestionFollowUp? get supportedFollowUp {
    final followUp = this.followUp;
    if (followUp == null ||
        type != QuestionType.single ||
        followUp.kind == QuestionFollowUpKind.unknown ||
        !options.any((option) => option.value == followUp.onValue)) {
      return null;
    }

    return followUp;
  }

  @override
  List<Object?> get props => [
    id,
    block,
    text,
    type,
    options,
    field,
    fields,
    followUp,
  ];
}

/// Вариант ответа: [value] уходит в ответ хода, [label] — на экран.
class QuestionOption extends Equatable {
  const QuestionOption({
    required this.value,
    required this.label,
    this.exclusive = false,
  });

  final String value;
  final String label;

  /// Вариант `multi`, который снимает остальные и снимается любым из них —
  /// «Ничего из этого». В ответ не попадает (D66).
  final bool exclusive;

  @override
  List<Object?> get props => [value, label, exclusive];
}

/// Поле карточки [QuestionType.fields]: [key] — ключ в объекте ответа.
class QuestionField extends Equatable {
  const QuestionField({
    required this.key,
    required this.label,
    required this.required,
  });

  final String key;
  final String label;
  final bool required;

  @override
  List<Object?> get props => [key, label, required];
}

/// Раскрытие под вариантом [onValue]: поле вида [kind] (D66).
class QuestionFollowUp extends Equatable {
  const QuestionFollowUp({required this.onValue, required this.kind});

  final String onValue;
  final QuestionFollowUpKind kind;

  @override
  List<Object?> get props => [onValue, kind];
}

/// Вид раскрытия.
enum QuestionFollowUpKind {
  /// Период годами — `YearPeriod`.
  @JsonValue('year_period')
  yearPeriod,

  /// Вид, которого нет в контракте этой версии: вопрос — обычный `single`.
  unknown,
}

/// Тип ответа. Клиент рисует поля только для [single], [multi] и [fields];
/// остальные — карточкой с единственным «Не знаю» (AG-0014,
/// docs/followups.md §12), см. [Question.isAnswerable].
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

  /// Несколько текстовых полей в одной карточке (D66).
  @JsonValue('fields')
  fields,

  /// Значение, которого нет в контракте этой версии: разбор не падает (D15),
  /// вопрос показывается как неподдерживаемый.
  unknown,
}
