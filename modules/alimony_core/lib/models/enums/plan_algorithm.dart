import 'package:json_annotation/json_annotation.dart';

/// Алгоритм плана (`Plan.algorithm`) — подпись в шапке S8 (⏳ Q39).
///
/// [noAction] — «Действий не требуется»: план без шагов, это не `stop` (D74).
enum PlanAlgorithm {
  @JsonValue('base')
  base,
  @JsonValue('not_opened')
  notOpened,
  @JsonValue('closed_with_debt')
  closedWithDebt,
  @JsonValue('hidden_income')
  hiddenIncome,
  @JsonValue('search')
  search,
  @JsonValue('reopen')
  reopen,
  @JsonValue('no_action')
  noAction,

  /// Значение, которого нет в контракте этой версии: разбор не падает (D15).
  unknown,
}
