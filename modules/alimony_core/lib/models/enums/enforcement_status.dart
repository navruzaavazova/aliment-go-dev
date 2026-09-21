import 'package:json_annotation/json_annotation.dart';

/// Статус исполнительного производства (`Facts.enforcement.status`), S4.4.
enum EnforcementStatus {
  @JsonValue('not_opened')
  notOpened,
  @JsonValue('active')
  active,
  @JsonValue('closed')
  closed,

  /// Доменное «неизвестно» из контракта — и одновременно запасное значение
  /// для того, чего в контракте нет. Совпадение намеренное: обе ситуации
  /// значат «статус производства неизвестен», разводить их незачем.
  @JsonValue('unknown')
  unknown,
}
