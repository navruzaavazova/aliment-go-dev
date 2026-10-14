import 'package:json_annotation/json_annotation.dart';

part 'has_property.g.dart';

/// Есть ли у должника имущество (`Facts.debtor_profile.has_property`),
/// шаг S4.6. Характеристики имущества здесь не спрашиваются — они нужны
/// документу, а не анкете (D64).
@JsonEnum(alwaysCreate: true)
enum HasProperty {
  /// Движимое.
  @JsonValue('movable')
  movable,

  /// Недвижимое.
  @JsonValue('real')
  real,

  /// И то, и другое.
  @JsonValue('both')
  both,
  @JsonValue('no')
  no,

  /// Доменное «не знаю» — и запасное значение для неизвестного контракту (D15).
  @JsonValue('unknown')
  unknown;

  /// Значение контракта. `unknown` здесь — доменное значение, оно уходит
  /// на сервер как есть.
  String? get wireValue => _$HasPropertyEnumMap[this];
}
