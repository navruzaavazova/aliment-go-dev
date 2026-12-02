import 'package:equatable/equatable.dart';
import 'package:json_annotation/json_annotation.dart';

/// Вопрос банка (`Question` контракта). Формулировки — клиента 🔒,
/// ПДн в банке нет.
///
/// `ask_when` — подсказка модели; клиенту из него нужны только [onReply]
/// (AG-0043, D75) и [onDemand] (D89).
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
    this.showIf,
    this.onReply = false,
    this.onDemand = false,
  });

  /// `q<блок>_<номер>` по нумерации клиента (D18).
  final String id;

  /// Группа вопроса; у вопросов спецблока — id блока
  /// (`QuestionBank.blocks`, D74).
  final String block;
  final String text;
  final QuestionType type;

  /// Варианты `single` и `multi`; у остальных типов — пусто.
  final List<QuestionOption> options;

  /// Путь в `facts`, куда ложится ответ (`debtor_profile.employment`).
  final String field;

  /// Поля карточки [QuestionType.fields]; у остальных типов — пусто (D66).
  final List<QuestionField> fields;

  /// Раскрытие под вариантом `single` (D66) или `text` под вариантом `multi`
  /// (D74); у остальных — `null`.
  final QuestionFollowUp? followUp;

  /// Условие показа внутри блока (D74); `null` — показывается всегда.
  final QuestionShowIf? showIf;

  /// `ask_when: on_reply` — вопрос по ответу пристава или ведомства: при
  /// входе в блок не задаётся, его задаёт модель `need_info` с `block_id`
  /// (AG-0043, D75).
  final bool onReply;

  /// `ask_when: on_demand` — вопрос «по кнопке шага» (D89): при входе в блок,
  /// в «Пройти заново» и в раунде модели его нет, его задаёт шаг-отметка
  /// (`PlanStep.ask`) вместе с зависимыми по `show_if`.
  final bool onDemand;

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
    QuestionType.single ||
    QuestionType.multi => followUp == null || supportedFollowUp != null,
    QuestionType.fields =>
      fields.isNotEmpty &&
          !fields.any((field) => _reservedFieldKeys.contains(field.key)),
    _ => false,
  };

  /// Раскрытие, которое приложение умеет показать: у `single` — любого
  /// известного вида, у `multi` — только `text` (D74); на значение
  /// из вариантов. Иначе `null`, а вопрос с [followUp] — без ввода
  /// ([isAnswerable]).
  QuestionFollowUp? get supportedFollowUp {
    final followUp = this.followUp;
    if (followUp == null ||
        !options.any((option) => option.value == followUp.onValue)) {
      return null;
    }

    final supported = switch ((type, followUp.kind)) {
      (_, QuestionFollowUpKind.unknown) => false,
      (QuestionType.single, _) => true,
      (QuestionType.multi, QuestionFollowUpKind.text) => true,
      _ => false,
    };

    return supported ? followUp : null;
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
    showIf,
    onReply,
    onDemand,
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

/// Раскрытие под вариантом [onValue]: поле вида [kind] (D66, D74).
class QuestionFollowUp extends Equatable {
  const QuestionFollowUp({
    required this.onValue,
    required this.kind,
    this.label,
    this.maxLength,
  });

  /// Длина `text` по умолчанию — `max_length: null` контракта.
  static const int defaultMaxLength = 300;

  final String onValue;
  final QuestionFollowUpKind kind;

  /// Подпись поля — «Дата постановления» (⏳ Q72); `null` — подпись
  /// приложения по виду.
  final String? label;

  /// Только у [QuestionFollowUpKind.text]; `null` — [defaultMaxLength].
  final int? maxLength;

  /// Предел длины текста раскрытия.
  int get textMaxLength => maxLength ?? defaultMaxLength;

  @override
  List<Object?> get props => [onValue, kind, label, maxLength];
}

/// Вид раскрытия.
enum QuestionFollowUpKind {
  /// Период годами — `YearPeriod`.
  @JsonValue('year_period')
  yearPeriod,

  /// Период «месяц и год» — `MonthPeriod` (D74).
  @JsonValue('month_period')
  monthPeriod,

  /// Одна дата — «Да (укажите дату)» (D74).
  @JsonValue('date')
  date,

  /// Свободный текст до [QuestionFollowUp.textMaxLength] — «Другое» (D74).
  @JsonValue('text')
  text,

  /// Вид, которого нет в контракте этой версии: вопрос — обычный `single`.
  unknown,
}

/// Условие показа: вопрос виден, когда ответ на [questionId] — один из
/// [values] (у `multi` — среди отмеченных), D74.
class QuestionShowIf extends Equatable {
  QuestionShowIf({required this.questionId, required Iterable<String> values})
    : values = Set.unmodifiable(values);

  final String questionId;
  final Set<String> values;

  @override
  List<Object?> get props => [questionId, values];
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
