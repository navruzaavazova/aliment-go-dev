import 'package:json_annotation/json_annotation.dart';

/// От чего отсчитывается срок (`Deadline.from`): вручение подачи, отказ по ней
/// или получение исполнительного листа ОСП.
enum DeadlineFrom {
  @JsonValue('delivery')
  delivery,
  @JsonValue('refusal')
  refusal,

  /// Получение листа ОСП — `facts.enforcement.writ_received_at`, срок
  /// возбуждения производства (AG-0034, D73).
  @JsonValue('writ_received')
  writReceived,

  /// Значение, которого нет в контракте этой версии: разбор не падает (D15).
  unknown,
}
