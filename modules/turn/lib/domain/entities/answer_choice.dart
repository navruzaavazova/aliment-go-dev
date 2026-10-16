import 'package:equatable/equatable.dart';
import 'package:json_annotation/json_annotation.dart';

part 'answer_choice.g.dart';

/// Выбор на карточке вопроса S7: отмеченные варианты, введённые поля,
/// период раскрытия или «Не знаю».
///
/// Не ответ хода: во что превращается «Не знаю» — `unknown` или `null`, —
/// решается при отправке по банку вопросов (AG-0014, D66).
///
/// [fieldValues] — ПДн (работодатель, D66): в JSON черновика их нет,
/// их хранит `SecureStorage` отдельно (`AnswersDraftRepositoryImpl`).
// Имена ключей — как в черновике D53 (`isUnknown`): старый черновик читается
// без миграции.
@JsonSerializable(explicitToJson: true)
class AnswerChoice extends Equatable {
  /// Для генератора: разбор черновика. Черновик до D66 — без [period].
  const AnswerChoice({
    required this.values,
    required this.isUnknown,
    this.period,
    this.fieldValues = const {},
  });

  /// Отмеченные варианты: у `single` — один, у `multi` — сколько угодно.
  const AnswerChoice.values(this.values, {this.period})
    : isUnknown = false,
      fieldValues = const {};

  /// Поля карточки `fields` — как введены, по `key` банка.
  const AnswerChoice.fields(this.fieldValues)
    : values = const {},
      isUnknown = false,
      period = null;

  /// «Не знаю».
  const AnswerChoice.unknown()
    : values = const {},
      isUnknown = true,
      period = null,
      fieldValues = const {};

  factory AnswerChoice.fromJson(Map<String, dynamic> json) =>
      _$AnswerChoiceFromJson(json);

  /// `value` отмеченных вариантов.
  final Set<String> values;

  final bool isUnknown;

  /// Период раскрытия под вариантом `follow_up.on_value` (D66).
  final AnswerPeriodDraft? period;

  /// Поля карточки `fields` по `key`. ПДн — мимо JSON.
  @JsonKey(includeFromJson: false, includeToJson: false)
  final Map<String, String> fieldValues;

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
    fieldValues: fieldValues,
  );

  Map<String, dynamic> toJson() => _$AnswerChoiceToJson(this);

  @override
  List<Object?> get props => [values, isUnknown, period, fieldValues];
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
