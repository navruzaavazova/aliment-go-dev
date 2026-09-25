import 'package:json_annotation/json_annotation.dart';

/// Группа шага на S8 (`PlanStep.phase`, D54): «СЕЙЧАС», «ПОТОМ», «ЕСЛИ».
///
/// Ставит модель по правилам клиента (⏳ Q37); `if` ⇔ у шага есть условие.
enum PlanPhase {
  @JsonValue('now')
  now,
  @JsonValue('later')
  later,
  @JsonValue('if')
  conditional,

  /// Значение, которого нет в контракте этой версии: разбор не падает (D15).
  unknown,
}
