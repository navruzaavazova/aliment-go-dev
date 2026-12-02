import 'package:json_annotation/json_annotation.dart';

/// От чего отсчитывается срок (`Deadline.from`): вручение подачи, отказ по ней,
/// получение исполнительного листа ОСП или последнего ответа пристава.
enum DeadlineFrom {
  @JsonValue('delivery')
  delivery,
  @JsonValue('refusal')
  refusal,

  /// Получение листа ОСП — `facts.enforcement.writ_received_at` при
  /// `writ_sent: true`, срок возбуждения производства (AG-0034, D73).
  @JsonValue('writ_received')
  writReceived,

  /// Получение последнего ответа пристава — `facts.blocks.admin_claim
  /// .last_reply.date` (q22_3, К-12), срок административного иска
  /// (AG-0047, D83). Ветку `blocks` ядро не разбирает: дату передаёт
  /// вызывающий (`DeadlineResolver.resolve`, `lastReplyAt`).
  @JsonValue('last_reply')
  lastReply,

  /// Значение, которого нет в контракте этой версии: разбор не падает (D15).
  unknown,
}
