import 'package:json_annotation/json_annotation.dart';

/// Вид шага плана (`PlanStep.kind`): `wait` — ждём ответа, у него бейдж «ОТВЕТ ДО».
enum StepKind {
  @JsonValue('action')
  action,
  @JsonValue('document')
  document,
  @JsonValue('wait')
  wait,
  @JsonValue('check')
  check,

  /// Значение, которого нет в контракте этой версии: разбор не падает (D15).
  unknown,
}
