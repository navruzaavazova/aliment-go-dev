import 'package:json_annotation/json_annotation.dart';

part 'writ_lost.g.dart';

/// «Терялся ли исполнительный лист?» (`Facts.enforcement.writ_lost`),
/// S4.4 при «окончено» (AG-0034, D73).
@JsonEnum(alwaysCreate: true)
enum WritLost {
  /// Потеряли приставы.
  @JsonValue('bailiffs')
  bailiffs,

  /// Потерял взыскатель.
  @JsonValue('creditor')
  creditor,

  @JsonValue('no')
  no,

  /// Значение, которого нет в контракте этой версии: разбор не падает (D15).
  unknown;

  /// Значение контракта или `null`, если его в контракте нет.
  String? get wireValue =>
      this == WritLost.unknown ? null : _$WritLostEnumMap[this];
}
