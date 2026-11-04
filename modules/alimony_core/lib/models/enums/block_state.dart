import 'package:json_annotation/json_annotation.dart';

/// Состояние спецблока в плане (`Plan.blocks[].state`, D74). Блока нет
/// в `Plan.blocks` — он «не начат»: такого значения в контракте нет.
enum BlockState {
  /// У блока есть шаги в плане (`PlanStep.blockId`).
  @JsonValue('in_plan')
  inPlan,

  /// Блок закрыт по ответам — причина в `PlanBlock.reasonCode`.
  @JsonValue('closed')
  closed,

  /// Значение, которого нет в контракте этой версии: блок показывается
  /// «не начат» (D15).
  unknown,
}
