import 'package:json_annotation/json_annotation.dart';

part 'enforcement_status.g.dart';

/// Статус исполнительного производства (`Facts.enforcement.status`), S4.4.
@JsonEnum(alwaysCreate: true)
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
  unknown;

  /// Значение контракта. `unknown` здесь — доменное значение, оно уходит
  /// на сервер как есть.
  ///
  /// Карта — сгенерированная, руками значения не дублируются: разойтись
  /// с `@JsonValue` им негде.
  String? get wireValue => _$EnforcementStatusEnumMap[this];
}
