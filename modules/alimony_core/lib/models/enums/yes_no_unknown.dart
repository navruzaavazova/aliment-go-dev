import 'package:json_annotation/json_annotation.dart';

part 'yes_no_unknown.g.dart';

/// Тройка «да · нет · не знаю» (`YesNoUnknown` контракта).
///
/// От `null` отличается: `null` — поле вообще без ответа, `unknown` — человек
/// ответил «не знаю» кнопкой (S4.4, постановление о расчёте).
@JsonEnum(alwaysCreate: true)
enum YesNoUnknown {
  @JsonValue('yes')
  yes,
  @JsonValue('no')
  no,

  /// Доменное «не знаю» — и запасное значение для неизвестного контракту (D15).
  @JsonValue('unknown')
  unknown;

  /// Значение контракта. `unknown` здесь — доменное значение, оно уходит
  /// на сервер как есть.
  ///
  /// Карта — сгенерированная, руками значения не дублируются: разойтись
  /// с `@JsonValue` им негде.
  String? get wireValue => _$YesNoUnknownEnumMap[this];
}
