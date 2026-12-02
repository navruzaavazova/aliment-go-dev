import 'package:json_annotation/json_annotation.dart';

/// От чего отсчитывается срок (`Deadline.from`): вручение подачи, отказ по ней,
/// получение исполнительного листа ОСП, последнего ответа пристава или дата
/// из ответов спецблока.
enum DeadlineFrom {
  @JsonValue('delivery')
  delivery,

  /// Получение отказа — `response_at` подачи: дата получения ответа (копии)
  /// взыскателем, а не дата документа (D89).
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

  /// Наложение ареста — `facts.blocks.arrest_sale.arrest_imposed.date`
  /// (q12_7, срок жалобы по ст. 85 ФЗ-229, D89); дату передаёт вызывающий.
  @JsonValue('arrest_imposed')
  arrestImposed,

  /// Оценка — `facts.blocks.arrest_sale.appraisal_done.date` (q12_8, сроки
  /// оспаривания оценки и жалобы по ч. 6 ст. 87 ФЗ-229, D89).
  @JsonValue('appraisal_done')
  appraisalDone,

  /// Получение нового определения по КоАП —
  /// `facts.blocks.koap_5_35_1.ruling_received.date` (q15_3, «Получил
  /// определение» в конце Пути Б, D89).
  @JsonValue('ruling_received')
  rulingReceived,

  /// Значение, которого нет в контракте этой версии: разбор не падает (D15).
  unknown,
}
