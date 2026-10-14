import 'package:json_annotation/json_annotation.dart';

part 'works_served.g.dart';

/// Отработал ли должник обязательные работы
/// (`Facts.liability.administrative.works_served`), шаг S4.6 — при 5.35.1
/// КоАП «да».
@JsonEnum(alwaysCreate: true)
enum WorksServed {
  @JsonValue('yes')
  yes,
  @JsonValue('no')
  no,

  /// Частично.
  @JsonValue('partial')
  partial,

  /// Обязательные работы не назначали.
  @JsonValue('not_assigned')
  notAssigned,

  /// Доменное «не знаю» — и запасное значение для неизвестного контракту (D15).
  @JsonValue('unknown')
  unknown;

  /// Значение контракта. `unknown` здесь — доменное значение, оно уходит
  /// на сервер как есть.
  String? get wireValue => _$WorksServedEnumMap[this];
}
