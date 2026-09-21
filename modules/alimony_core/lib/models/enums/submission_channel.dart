import 'package:json_annotation/json_annotation.dart';

part 'submission_channel.g.dart';

/// Как подавали документ (`Facts.submissions[].channel`), S4.5.
@JsonEnum(alwaysCreate: true)
enum SubmissionChannel {
  @JsonValue('in_person')
  inPerson,
  @JsonValue('post')
  post,

  /// Значение, которого нет в контракте этой версии: разбор не падает (D15).
  unknown;

  /// Значение контракта или `null`, если его в контракте нет.
  ///
  /// Карта — сгенерированная, руками значения не дублируются: разойтись
  /// с `@JsonValue` им негде.
  String? get wireValue => this == SubmissionChannel.unknown
      ? null
      : _$SubmissionChannelEnumMap[this];
}
