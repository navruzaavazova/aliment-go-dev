import 'package:json_annotation/json_annotation.dart';

/// От чего отсчитывается срок (`Deadline.from`): вручение подачи или отказ по ней.
enum DeadlineFrom {
  @JsonValue('delivery')
  delivery,
  @JsonValue('refusal')
  refusal,

  /// Значение, которого нет в контракте этой версии: разбор не падает (D15).
  unknown,
}
