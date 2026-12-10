import 'package:equatable/equatable.dart';
import 'package:json_annotation/json_annotation.dart';

part 'answer_choice.g.dart';

/// Выбор на карточке вопроса S7: отмеченные варианты, введённые поля,
/// раскрытие — период, дата или текст (D66, D74) — или «Не знаю».
///
/// Не ответ хода: во что превращается «Не знаю» — `unknown` или `null`, —
/// решается при отправке по банку вопросов (AG-0014, D66).
///
/// [fieldValues] — ПДн (работодатель, D66): в JSON черновика их нет,
/// их хранит `SecureStorage` отдельно (`AnswersDraftRepositoryImpl`).
/// Свободный текст раскрытия ([text], ПДн, D74) лежит там же — под ключом
/// [textKey]: у вопроса с раскрытием полей `fields` нет.
// Имена ключей — как в черновике D53 (`isUnknown`): старый черновик читается
// без миграции.
@JsonSerializable(explicitToJson: true)
class AnswerChoice extends Equatable {
  /// Для генератора: разбор черновика. Черновик до D66 — без [period].
  const AnswerChoice({
    required this.values,
    required this.isUnknown,
    this.period,
    this.date,
    this.fieldValues = const {},
  });

  /// Отмеченные варианты: у `single` — один, у `multi` — сколько угодно;
  /// раскрытие под `on_value` — [period] или [date].
  const AnswerChoice.values(this.values, {this.period, this.date})
    : isUnknown = false,
      fieldValues = const {};

  /// Варианты с текстом раскрытия `text` (D74); пустой текст — без него.
  AnswerChoice.withText(this.values, String text)
    : isUnknown = false,
      period = null,
      date = null,
      fieldValues = text.isEmpty ? const {} : Map.unmodifiable({textKey: text});

  /// Поля карточки `fields` — как введены, по `key` банка.
  const AnswerChoice.fields(this.fieldValues)
    : values = const {},
      isUnknown = false,
      period = null,
      date = null;

  /// «Не знаю».
  const AnswerChoice.unknown()
    : values = const {},
      isUnknown = true,
      period = null,
      date = null,
      fieldValues = const {};

  factory AnswerChoice.fromJson(Map<String, dynamic> json) =>
      _$AnswerChoiceFromJson(json);

  /// Ключ [text] в [fieldValues] — свободный текст раскрытия.
  static const String textKey = 'text';

  /// `value` отмеченных вариантов.
  final Set<String> values;

  final bool isUnknown;

  /// Период раскрытия под вариантом `follow_up.on_value`: годами (D66)
  /// или «месяц и год» — `мм.гггг` (D74); какой — решает вид раскрытия.
  final AnswerPeriodDraft? period;

  /// Дата раскрытия `date` как введена — `дд.мм.гггг` (D74).
  final String? date;

  /// Поля карточки `fields` по `key`. ПДн — мимо JSON.
  @JsonKey(includeFromJson: false, includeToJson: false)
  final Map<String, String> fieldValues;

  /// Свободный текст раскрытия `text` (D74); ПДн — мимо JSON.
  String? get text => fieldValues[textKey];

  /// Карточка тронута: есть вариант, непустое поле или «Не знаю». Полный
  /// ли это ответ, решает `AnswerChoiceValidator`.
  bool get isAnswered =>
      isUnknown ||
      values.isNotEmpty ||
      fieldValues.values.any((value) => value.trim().isNotEmpty);

  /// Тот же выбор с полями из `SecureStorage`.
  AnswerChoice withFieldValues(Map<String, String> fieldValues) => AnswerChoice(
    values: values,
    isUnknown: isUnknown,
    period: period,
    date: date,
    fieldValues: fieldValues,
  );

  Map<String, dynamic> toJson() => _$AnswerChoiceToJson(this);

  @override
  List<Object?> get props => [values, isUnknown, period, date, fieldValues];
}

/// Выбор хода для `show_if` (`BlockQuestionRules.visibleQuestions`
/// в `case_data`): отмеченные варианты; «Не знаю» анкеты ([AnswerChoice.isUnknown])
/// зависимые не открывает — без значений.
extension AnswerChoicesShowIf on Map<String, AnswerChoice> {
  Map<String, Set<String>> get selectedValues => {
    for (final MapEntry(:key, :value) in entries)
      key: value.isUnknown ? const <String>{} : value.values,
  };
}

/// Период раскрытия как введён: «С года» и «По год» — сырой текст,
/// недописанный год тоже хранится черновиком; «По сегодня» — [toToday],
/// «По год» при нём пустое (D67). В `YearPeriod` его превращает
/// `AnswerChoiceValidator` при отправке. Черновик до AG-0028 ключа
/// `toToday` не знает — читается выключенным.
@JsonSerializable()
class AnswerPeriodDraft extends Equatable {
  const AnswerPeriodDraft({this.from = '', this.to = '', this.toToday = false});

  factory AnswerPeriodDraft.fromJson(Map<String, dynamic> json) =>
      _$AnswerPeriodDraftFromJson(json);

  final String from;
  final String to;
  final bool toToday;

  /// Ничего не введено и «По сегодня» выключено — периода нет (D67).
  bool get isEmpty => from.isEmpty && to.isEmpty && !toToday;

  Map<String, dynamic> toJson() => _$AnswerPeriodDraftToJson(this);

  @override
  List<Object?> get props => [from, to, toToday];
}
