import 'package:json_annotation/json_annotation.dart';

/// Состояние плана дела (`CaseSummary.plan_status` контракта) — им живёт хаб S3.
enum PlanStatus {
  /// Черновик без плана.
  @JsonValue('none')
  none,

  /// План есть и актуален.
  @JsonValue('actual')
  actual,

  /// Факты правились после хода — план устарел, новый только новым ходом (D14).
  @JsonValue('stale')
  stale,

  /// Значение, которого нет в контракте этой версии: разбор не падает (D15).
  unknown,
}
