import 'package:json_annotation/json_annotation.dart';

/// Статус дела (`CaseSummary.status` контракта).
///
/// Словарь взят из контракта (architecture §7.1). У дизайнера он другой
/// (`draft / awaiting_reply / plan_stale / stop`) — какой верный, ⏳ Q23;
/// до ответа фича не изобретает третий.
enum CaseStatus {
  @JsonValue('draft')
  draft,
  @JsonValue('active')
  active,
  @JsonValue('archived')
  archived,

  /// Значение, которого нет в контракте этой версии: разбор не падает (D15).
  unknown;

  /// Дело завершено — только чтение (AG-0031). Незнакомый статус —
  /// как `active`: экран не закрывается от правки из-за нового слова
  /// в контракте.
  bool get isArchived => this == CaseStatus.archived;
}
