import 'package:json_annotation/json_annotation.dart';

part 'stop_reason.g.dart';

/// Почему модель остановила разбор (`StopResult.reason_code`) — тексты S8-stop (⏳ Q38).
@JsonEnum(alwaysCreate: true)
enum StopReason {
  @JsonValue('abroad')
  abroad,
  @JsonValue('out_of_scope')
  outOfScope,
  @JsonValue('appeal_cassation')
  appealCassation,

  /// Значение, которого нет в контракте этой версии: разбор не падает (D15).
  unknown;

  /// Значение провода → enum; незнакомое — [unknown]. Стоп приходит внутри
  /// сырого `Turn.result`, его разбирает маппер хода, а не json_serializable.
  static StopReason fromWire(String value) {
    for (final entry in _$StopReasonEnumMap.entries) {
      if (entry.value == value) return entry.key;
    }

    return unknown;
  }
}
