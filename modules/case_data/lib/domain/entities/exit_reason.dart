import 'package:json_annotation/json_annotation.dart';

/// Что пришло в ответ на подачу — `NextAction.exit_reason` контракта (D69).
///
/// По нему карточка дела и «Сейчас» выбирают пилюлю и текст выхода:
/// отказ, определение или отписка (справка и уведомление — как отписка,
/// D67).
enum ExitReason {
  /// Отказ — в том числе по 157 УК без срока жалобы.
  @JsonValue('refusal')
  refusal,

  /// Мотивированное определение (`refusal_kind: motivated`): жалоба в суд,
  /// срок в сутках.
  @JsonValue('ruling')
  ruling,

  /// Отписка.
  @JsonValue('formal_reply')
  formalReply,

  @JsonValue('certificate')
  certificate,

  @JsonValue('notice')
  notice,

  /// Значение, которого нет в контракте этой версии: показывается как
  /// отказ (D69), разбор не падает (D15).
  unknown,
}
