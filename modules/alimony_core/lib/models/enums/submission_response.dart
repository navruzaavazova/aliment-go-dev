import 'package:json_annotation/json_annotation.dart';

/// Что пришло в ответ на подачу (`Facts.submissions[].response`), S4.5.
enum SubmissionResponse {
  @JsonValue('none')
  none,
  @JsonValue('reply')
  reply,
  @JsonValue('refusal')
  refusal,
  @JsonValue('formal_reply')
  formalReply,
  @JsonValue('fulfilled')
  fulfilled,

  /// Значение, которого нет в контракте этой версии: разбор не падает (D15).
  unknown,
}
