import 'package:json_annotation/json_annotation.dart';

/// Почему модель остановила разбор (`StopResult.reason_code`) — тексты S8-stop (⏳ Q38).
enum StopReason {
  @JsonValue('abroad')
  abroad,
  @JsonValue('out_of_scope')
  outOfScope,
  @JsonValue('appeal_cassation')
  appealCassation,

  /// Значение, которого нет в контракте этой версии: разбор не падает (D15).
  unknown,
}
