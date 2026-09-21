import 'package:json_annotation/json_annotation.dart';

part 'submission_response.g.dart';

/// Что пришло в ответ на подачу (`Facts.submissions[].response`), S4.5.
@JsonEnum(alwaysCreate: true)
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
  unknown;

  /// Значение контракта или `null`, если его в контракте нет.
  ///
  /// Карта — сгенерированная, руками значения не дублируются: разойтись
  /// с `@JsonValue` им негде.
  String? get wireValue => this == SubmissionResponse.unknown
      ? null
      : _$SubmissionResponseEnumMap[this];
}
