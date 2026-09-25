import 'package:json_annotation/json_annotation.dart';

/// В чём считается срок (`Deadline.kind`): рабочие дни или сутки (architecture §6).
enum DeadlineKind {
  @JsonValue('working_days')
  workingDays,
  @JsonValue('calendar_days')
  calendarDays,

  /// Значение, которого нет в контракте этой версии: разбор не падает (D15).
  unknown,
}
