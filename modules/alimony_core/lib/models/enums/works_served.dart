import 'package:json_annotation/json_annotation.dart';

part 'works_served.g.dart';

/// Отработал ли должник обязательные работы
/// (`Facts.liability.administrative.works_served`), шаг S4.6 — при 5.35.1
/// КоАП «да» — и q17_2 блока «Контроль адм. наказания»: «Отработал /
/// Не отработал / Не знаю» (К-36 б). `partial` и `not_assigned` убраны
/// (AG-0048, D84): старое значение с сервера читается как [unknown].
@JsonEnum(alwaysCreate: true)
enum WorksServed {
  @JsonValue('yes')
  yes,
  @JsonValue('no')
  no,

  /// Доменное «не знаю» — и запасное значение для неизвестного контракту (D15).
  @JsonValue('unknown')
  unknown;

  /// Значение контракта. `unknown` здесь — доменное значение, оно уходит
  /// на сервер как есть.
  String? get wireValue => _$WorksServedEnumMap[this];
}
