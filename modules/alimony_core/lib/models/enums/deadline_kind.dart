import 'package:json_annotation/json_annotation.dart';

/// В чём считается срок (`Deadline.kind`): рабочие дни, сутки или месяцы
/// (architecture §6).
enum DeadlineKind {
  @JsonValue('working_days')
  workingDays,
  @JsonValue('calendar_days')
  calendarDays,

  /// «1 месяц» (ст. 85 ФЗ-229, «Арест»): то же число через N месяцев, нет
  /// такого числа — последний день месяца, нерабочий — следующий рабочий
  /// (ст. 16 ФЗ-229, ⏳ Q103; D89).
  @JsonValue('months')
  months,

  /// Значение, которого нет в контракте этой версии: разбор не падает (D15).
  unknown,
}
